<?php

namespace Tests\Feature;

use App\Models\Habit;
use App\Models\Purchase;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** La versión web (cabecera X-Client: web) es solo para quienes quitaron los anuncios. */
class WebAccessTest extends TestCase
{
    use RefreshDatabase;

    private const WEB = ['X-Client' => 'web', 'Accept-Language' => 'es'];

    private function paidUser(): User
    {
        $user = User::factory()->create();
        Purchase::create(['user_id' => $user->id, 'product_id' => 'remove_ads', 'purchase_token' => 'token-abc']);

        return $user;
    }

    public function test_web_sin_compra_no_puede_usar_los_habitos(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits', self::WEB)
            ->assertForbidden()
            ->assertJsonPath('code', 'web_requires_purchase');
        $this->postJson('/api/habits', ['name' => 'Leer'], self::WEB)->assertForbidden();
        $this->getJson('/api/logs?from=2026-12-01&to=2026-12-31', self::WEB)->assertForbidden();
    }

    public function test_web_sin_compra_no_puede_ver_estadisticas_ni_marcar(): void
    {
        $user = User::factory()->create();
        $habit = Habit::factory()->create(['user_id' => $user->id]);
        Sanctum::actingAs($user);

        $this->getJson("/api/habits/{$habit->id}/stats", self::WEB)->assertForbidden();
        $this->putJson("/api/habits/{$habit->id}/logs/2026-12-07", [], self::WEB)->assertForbidden();
        $this->deleteJson("/api/habits/{$habit->id}/logs/2026-12-07", [], self::WEB)->assertForbidden();
    }

    public function test_web_con_compra_si_puede(): void
    {
        Sanctum::actingAs($this->paidUser());

        $this->getJson('/api/habits', self::WEB)->assertOk();
        $this->postJson('/api/habits', ['name' => 'Leer'], self::WEB)->assertCreated();
    }

    public function test_android_sin_compra_no_se_ve_afectado(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits')->assertOk();
        $this->postJson('/api/habits', ['name' => 'Leer'])->assertCreated();
    }

    public function test_la_cabecera_no_distingue_mayusculas(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits', ['X-Client' => 'WEB'])->assertForbidden();
    }

    public function test_otro_valor_de_la_cabecera_no_cuenta_como_web(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits', ['X-Client' => 'android'])->assertOk();
    }

    public function test_la_web_sin_compra_puede_ver_su_cuenta_para_mostrar_el_aviso(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/me', self::WEB)
            ->assertOk()
            ->assertJsonPath('user.ads_removed', false);
    }

    public function test_el_bloqueo_se_puede_apagar_por_configuracion(): void
    {
        config(['app.web_requires_purchase' => false]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits', self::WEB)->assertOk();
    }

    public function test_el_mensaje_sale_en_ingles_si_se_pide(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/habits', ['X-Client' => 'web', 'Accept-Language' => 'en'])
            ->assertForbidden()
            ->assertJsonPath('message', 'The web version is for people who removed the ads. Buy it in the Android app.');
    }

    public function test_sin_sesion_sigue_siendo_401(): void
    {
        $this->getJson('/api/habits', self::WEB)->assertUnauthorized();
    }

    public function test_la_web_no_crea_cuentas_con_correo(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Ana', 'email' => 'ana@example.com',
            'password' => 'secreto-123', 'password_confirmation' => 'secreto-123',
        ], self::WEB)
            ->assertForbidden()
            ->assertJsonPath('code', 'web_signup_disabled');

        $this->assertSame(0, User::count());
    }

    public function test_la_web_no_crea_cuentas_nuevas_con_google_pero_deja_entrar_a_las_existentes(): void
    {
        config(['registration.invite_code' => null]);
        $this->mock(\App\Services\GoogleIdTokenVerifier::class, function ($mock) {
            $mock->shouldReceive('verify')->andReturn(['sub' => 'g-1', 'email' => 'nueva@example.com', 'name' => 'Nueva', 'picture' => null]);
            $mock->shouldReceive('audiences')->andReturn(['web.apps.googleusercontent.com']);
        });

        $this->postJson('/api/google', ['id_token' => 't'], self::WEB)
            ->assertForbidden()
            ->assertJsonPath('code', 'web_signup_disabled');
        $this->assertSame(0, User::count());

        User::factory()->create(['email' => 'nueva@example.com']);
        $this->postJson('/api/google', ['id_token' => 't'], self::WEB)->assertOk()->assertJsonStructure(['token']);
    }

    public function test_android_si_puede_crear_cuentas(): void
    {
        config(['registration.invite_code' => null]);

        $this->postJson('/api/register', [
            'name' => 'Ana', 'email' => 'ana@example.com',
            'password' => 'secreto-123', 'password_confirmation' => 'secreto-123',
        ])->assertCreated();
    }

    public function test_si_se_abre_la_web_a_todos_tambien_se_pueden_crear_cuentas(): void
    {
        config(['app.web_requires_purchase' => false, 'registration.invite_code' => null]);

        $this->postJson('/api/register', [
            'name' => 'Ana', 'email' => 'ana@example.com',
            'password' => 'secreto-123', 'password_confirmation' => 'secreto-123',
        ], self::WEB)->assertCreated();
    }
}
