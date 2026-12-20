<?php

namespace Tests\Feature;

use App\Mail\CountdownReminderMail;
use App\Models\DeviceToken;
use App\Models\Habit;
use App\Models\ReminderLog;
use App\Models\User;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushResult;
use App\Services\Push\PushSender;
use App\Services\ReminderDispatcher;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class FakePush implements PushSender
{
    /** @var list<array{token: string, title: string, body: string, data: array<string, string>}> */
    public array $sent = [];

    public PushResult $result = PushResult::Sent;

    public function send(string $token, string $title, string $body, array $data = []): PushResult
    {
        $this->sent[] = compact('token', 'title', 'body', 'data');

        return $this->result;
    }
}

class ReminderDispatcherTest extends TestCase
{
    use RefreshDatabase;

    private FakePush $push;

    protected function setUp(): void
    {
        parent::setUp();
        $this->push = new FakePush;
        $this->app->instance(PushSender::class, $this->push);
    }

    /** Usuario en Ciudad de México (UTC-6 en diciembre) con un teléfono registrado. */
    private function user(array $extra = []): User
    {
        $user = User::factory()->create(['timezone' => 'America/Mexico_City', 'locale' => 'es', ...$extra]);
        DeviceToken::create(['user_id' => $user->id, 'token' => 'tok-'.$user->id]);

        return $user;
    }

    private function dispatchAt(string $utc): array
    {
        return app(ReminderDispatcher::class)->run(CarbonImmutable::parse($utc, 'UTC'));
    }

    public function test_avisa_a_la_hora_local_del_usuario(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [3, 0])->for($user)->create(['name' => 'Cancelar Netflix']);

        // 3 días antes (19 dic) a las 9:00 CDMX = 15:00 UTC.
        $this->assertSame(['push' => 0, 'email' => 0], $this->dispatchAt('2026-12-19 14:59:00'));
        $this->assertSame(1, $this->dispatchAt('2026-12-19 15:00:00')['push']);

        $this->assertCount(1, $this->push->sent);
        $this->assertSame('Cancelar Netflix: faltan 3 días', $this->push->sent[0]['title']);
        $this->assertSame('Vence el 22 de diciembre de 2026.', $this->push->sent[0]['body']);
        $this->assertSame('countdown', $this->push->sent[0]['data']['type']);
    }

    public function test_no_repite_el_aviso(): void
    {
        $this->user();
        Habit::factory()->countdown()->for(User::first())->create();

        $this->dispatchAt('2026-12-19 15:00:00');
        $this->dispatchAt('2026-12-19 15:01:00');
        $this->dispatchAt('2026-12-19 18:00:00');

        $this->assertCount(1, $this->push->sent);
        $this->assertSame(1, ReminderLog::count());
    }

    public function test_el_mismo_dia_dice_es_hoy_y_un_dia_singular(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [1, 0])->for($user)->create(['name' => 'Seguro']);

        $this->dispatchAt('2026-12-21 15:00:00');
        $this->dispatchAt('2026-12-22 15:00:00');

        $this->assertSame('Seguro: falta 1 día', $this->push->sent[0]['title']);
        $this->assertSame('Seguro: ¡es hoy!', $this->push->sent[1]['title']);
        $this->assertSame('Hoy es la fecha límite.', $this->push->sent[1]['body']);
    }

    public function test_respeta_el_idioma_del_usuario(): void
    {
        $user = $this->user(['locale' => 'en']);
        Habit::factory()->countdown('2026-12-22', [3])->for($user)->create(['name' => 'Cancel Netflix']);

        $this->dispatchAt('2026-12-19 15:00:00');

        $this->assertSame('Cancel Netflix: 3 days left', $this->push->sent[0]['title']);
        $this->assertSame('Due on December 22, 2026.', $this->push->sent[0]['body']);
    }

    public function test_usa_la_hora_configurada(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create(['remind_time' => '18:30']);

        $this->assertSame(0, $this->dispatchAt('2026-12-22 15:00:00')['push']);
        // 18:30 CDMX = 00:30 UTC del día siguiente.
        $this->assertSame(1, $this->dispatchAt('2026-12-23 00:30:00')['push']);
    }

    public function test_sin_zona_horaria_usa_utc(): void
    {
        $user = $this->user(['timezone' => null]);
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->assertSame(1, $this->dispatchAt('2026-12-22 09:00:00')['push']);
    }

    public function test_no_avisa_fuera_de_la_ventana_de_gracia(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        // 9:00 CDMX = 15:00 UTC; 13 horas después ya no se manda.
        $this->assertSame(0, $this->dispatchAt('2026-12-23 04:00:00')['push']);
        $this->assertSame(1, $this->dispatchAt('2026-12-22 20:00:00')['push']);
    }

    public function test_no_avisa_si_esta_hecha_o_no_es_cuenta_regresiva(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create(['completed_at' => now()]);
        Habit::factory()->for($user)->create();

        $this->assertSame(0, $this->dispatchAt('2026-12-22 15:00:00')['push']);
        $this->assertSame([], $this->push->sent);
    }

    public function test_al_posponer_los_avisos_se_vuelven_a_armar(): void
    {
        $user = $this->user();
        $habit = Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->dispatchAt('2026-12-22 15:00:00');
        $habit->update(['target_date' => '2027-01-21']);
        $this->dispatchAt('2027-01-21 15:00:00');

        $this->assertCount(2, $this->push->sent);
    }

    public function test_sin_dispositivos_no_marca_el_aviso_como_enviado(): void
    {
        $user = User::factory()->create(['timezone' => 'UTC']);
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->assertSame(0, $this->dispatchAt('2026-12-22 09:00:00')['push']);
        $this->assertSame(0, ReminderLog::count());

        // Si luego registra un teléfono dentro de la ventana, el aviso sale.
        DeviceToken::create(['user_id' => $user->id, 'token' => 'nuevo']);
        $this->assertSame(1, $this->dispatchAt('2026-12-22 09:05:00')['push']);
    }

    public function test_un_token_invalido_se_borra(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();
        $this->push->result = PushResult::InvalidToken;

        $this->dispatchAt('2026-12-22 15:00:00');

        $this->assertSame(0, DeviceToken::count());
    }

    public function test_si_el_envio_falla_se_reintenta_en_el_siguiente_minuto(): void
    {
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->push->result = PushResult::Failed;
        $this->assertSame(0, $this->dispatchAt('2026-12-22 15:00:00')['push']);
        $this->assertSame(0, ReminderLog::count());

        $this->push->result = PushResult::Sent;
        $this->assertSame(1, $this->dispatchAt('2026-12-22 15:01:00')['push']);
    }

    public function test_envia_a_todos_los_telefonos_del_usuario(): void
    {
        $user = $this->user();
        DeviceToken::create(['user_id' => $user->id, 'token' => 'segundo']);
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->assertSame(1, $this->dispatchAt('2026-12-22 15:00:00')['push']);
        $this->assertCount(2, $this->push->sent);
    }

    public function test_correo_solo_si_se_pidio_y_la_cuenta_esta_verificada(): void
    {
        Mail::fake();
        $con = $this->user(['email' => 'con@example.com']);
        $sin = $this->user(['email' => 'sin@example.com']);
        $noVerificado = $this->user(['email' => 'nv@example.com', 'email_verified_at' => null]);
        Habit::factory()->countdown('2026-12-22', [0])->for($con)->create(['remind_email' => true]);
        Habit::factory()->countdown('2026-12-22', [0])->for($sin)->create(['remind_email' => false]);
        Habit::factory()->countdown('2026-12-22', [0])->for($noVerificado)->create(['remind_email' => true]);

        $sent = $this->dispatchAt('2026-12-22 15:00:00');

        $this->assertSame(1, $sent['email']);
        Mail::assertSent(CountdownReminderMail::class, 1);
        Mail::assertSent(CountdownReminderMail::class, fn ($m) => $m->hasTo('con@example.com'));
    }

    public function test_el_comando_se_ejecuta(): void
    {
        $this->artisan('reminders:send')->assertSuccessful();
    }

    public function test_sin_firebase_configurado_no_envia_ni_marca(): void
    {
        $this->app->instance(PushSender::class, new NullPushSender);
        $user = $this->user();
        Habit::factory()->countdown('2026-12-22', [0])->for($user)->create();

        $this->assertSame(0, $this->dispatchAt('2026-12-22 15:00:00')['push']);
        $this->assertSame(0, ReminderLog::count());
    }
}
