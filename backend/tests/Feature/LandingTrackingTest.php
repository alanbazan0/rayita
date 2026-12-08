<?php

namespace Tests\Feature;

use App\Models\Habit;
use App\Models\HabitLog;
use App\Models\LandingEvent;
use App\Models\Purchase;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** Visitas y clics de /descargar, y el panel de estadísticas que los lee. */
class LandingTrackingTest extends TestCase
{
    use RefreshDatabase;

    private const HUMAN = ['User-Agent' => 'Mozilla/5.0 (Linux; Android 14) Chrome/120 Mobile Safari/537.36'];

    public function test_registra_una_visita_con_su_origen(): void
    {
        $this->postJson('/api/track', [
            'event' => 'visit',
            'utm_source' => 'facebook',
            'utm_campaign' => 'reel',
            'referrer' => 'https://l.facebook.com/l.php?u=abc',
        ], self::HUMAN)->assertNoContent();

        $event = LandingEvent::firstOrFail();
        $this->assertSame('visit', $event->event);
        $this->assertSame('facebook', $event->utm_source);
        $this->assertSame('l.facebook.com', $event->referrer_host);
        $this->assertFalse($event->is_bot);
        $this->assertSame(64, strlen($event->visitor_hash));
    }

    public function test_no_guarda_la_ip(): void
    {
        $this->postJson('/api/track', ['event' => 'visit'], self::HUMAN)->assertNoContent();

        $this->assertStringNotContainsString('127.0.0.1', json_encode(LandingEvent::firstOrFail()->toArray()));
    }

    public function test_marca_a_los_bots(): void
    {
        $this->postJson('/api/track', ['event' => 'visit'], ['User-Agent' => 'facebookexternalhit/1.1'])->assertNoContent();

        $this->assertTrue(LandingEvent::firstOrFail()->is_bot);
    }

    public function test_rechaza_eventos_invalidos(): void
    {
        $this->postJson('/api/track', ['event' => 'hack'], self::HUMAN)->assertUnprocessable();
        $this->postJson('/api/track', [], self::HUMAN)->assertUnprocessable();
        $this->postJson('/api/track', ['event' => 'visit', 'utm_source' => str_repeat('a', 61)], self::HUMAN)->assertUnprocessable();
        $this->assertSame(0, LandingEvent::count());
    }

    public function test_panel_no_existe_sin_llave_configurada(): void
    {
        config(['app.admin_key' => null]);

        $this->getJson('/api/admin/stats', ['X-Admin-Key' => 'x'])->assertNotFound();
    }

    public function test_panel_rechaza_llave_incorrecta_o_ausente(): void
    {
        config(['app.admin_key' => 'secreta']);

        $this->getJson('/api/admin/stats')->assertForbidden();
        $this->getJson('/api/admin/stats', ['X-Admin-Key' => 'otra'])->assertForbidden();
    }

    public function test_panel_devuelve_las_estadisticas(): void
    {
        config(['app.admin_key' => 'secreta']);

        $ana = User::factory()->create(['google_id' => 'g1']);
        User::factory()->create();
        User::factory()->unverified()->create();
        Purchase::create(['user_id' => $ana->id, 'product_id' => 'remove_ads', 'purchase_token' => 't1']);
        $habit = Habit::factory()->for($ana)->create();
        HabitLog::factory()->for($habit)->create();

        $this->postJson('/api/track', ['event' => 'visit', 'utm_source' => 'facebook', 'utm_medium' => 'paid'], self::HUMAN);
        $this->postJson('/api/track', ['event' => 'visit', 'utm_source' => 'facebook', 'utm_medium' => 'paid'], ['User-Agent' => 'Mozilla/5.0 Firefox/120']);
        $this->postJson('/api/track', ['event' => 'click', 'utm_source' => 'facebook', 'utm_medium' => 'paid'], self::HUMAN);
        $this->postJson('/api/track', ['event' => 'visit'], ['User-Agent' => 'facebookexternalhit/1.1']);

        $r = $this->getJson('/api/admin/stats', ['X-Admin-Key' => 'secreta'])->assertOk();

        $r->assertJsonPath('users.total', 3)
            ->assertJsonPath('users.verified', 2)
            ->assertJsonPath('users.google', 1)
            ->assertJsonPath('users.ads_removed', 1)
            ->assertJsonPath('users.purchase_rate', 50)
            ->assertJsonPath('users.active_7d', 1)
            ->assertJsonPath('activity.habits', 1)
            ->assertJsonPath('activity.logs', 1)
            ->assertJsonPath('landing.visits_30d', 2)
            ->assertJsonPath('landing.clicks_30d', 1)
            ->assertJsonPath('landing.click_rate', 50)
            ->assertJsonPath('landing.bots_30d', 1)
            ->assertJsonPath('landing.sources.0.source', 'facebook')
            ->assertJsonPath('landing.sources.0.medium', 'paid')
            ->assertJsonPath('landing.sources.0.visits', 2)
            ->assertJsonPath('landing.sources.0.clicks', 1)
            ->assertJsonPath('landing.sources.0.click_rate', 50);
        $this->assertCount(30, $r->json('users.daily_signups'));
        $this->assertSame(3, array_sum(array_column($r->json('users.daily_signups'), 'n')));
    }
}
