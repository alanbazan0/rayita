<?php

namespace Tests\Feature;

use App\Models\DeviceToken;
use App\Models\User;
use App\Services\Push\FcmPushSender;
use App\Services\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DeviceTest extends TestCase
{
    use RefreshDatabase;

    public function test_requiere_autenticacion(): void
    {
        $this->putJson('/api/device', ['token' => 'abc', 'timezone' => 'UTC'])->assertUnauthorized();
    }

    public function test_registra_el_dispositivo_y_guarda_zona_e_idioma(): void
    {
        Sanctum::actingAs($user = User::factory()->create());

        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'America/Mexico_City', 'locale' => 'en'])->assertOk();

        $this->assertDatabaseHas('device_tokens', ['user_id' => $user->id, 'token' => 'tok-1', 'platform' => 'android']);
        $this->assertSame('America/Mexico_City', $user->fresh()->timezone);
        $this->assertSame('en', $user->fresh()->locale);
    }

    public function test_informa_que_no_hay_push_si_el_servidor_no_tiene_credenciales(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])
            ->assertOk()
            ->assertJsonPath('push', false);
    }

    public function test_informa_que_hay_push_si_el_servidor_puede_enviarlo(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $this->app->instance(PushSender::class, new FcmPushSender([]));

        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])
            ->assertOk()
            ->assertJsonPath('push', true);
    }

    public function test_registrar_dos_veces_no_duplica(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])->assertOk();
        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])->assertOk();

        $this->assertSame(1, DeviceToken::count());
    }

    public function test_el_token_pasa_al_ultimo_usuario_que_inicia_sesion(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();

        Sanctum::actingAs($a);
        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])->assertOk();
        Sanctum::actingAs($b);
        $this->putJson('/api/device', ['token' => 'tok-1', 'timezone' => 'UTC'])->assertOk();

        $this->assertSame($b->id, DeviceToken::firstWhere('token', 'tok-1')->user_id);
    }

    public function test_validaciones(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->putJson('/api/device', ['timezone' => 'UTC'])->assertUnprocessable()->assertJsonValidationErrors('token');
        $this->putJson('/api/device', ['token' => 'x'])->assertUnprocessable()->assertJsonValidationErrors('timezone');
        $this->putJson('/api/device', ['token' => 'x', 'timezone' => 'Nope/Nope'])->assertUnprocessable()->assertJsonValidationErrors('timezone');
    }

    public function test_quitar_el_dispositivo_solo_borra_el_propio(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        DeviceToken::create(['user_id' => $a->id, 'token' => 'mio']);
        DeviceToken::create(['user_id' => $b->id, 'token' => 'ajeno']);

        Sanctum::actingAs($a);
        $this->deleteJson('/api/device', ['token' => 'mio'])->assertNoContent();
        $this->deleteJson('/api/device', ['token' => 'ajeno'])->assertNoContent();

        $this->assertDatabaseMissing('device_tokens', ['token' => 'mio']);
        $this->assertDatabaseHas('device_tokens', ['token' => 'ajeno']);
    }

    public function test_eliminar_la_cuenta_borra_sus_dispositivos(): void
    {
        $user = User::factory()->create();
        DeviceToken::create(['user_id' => $user->id, 'token' => 'tok']);

        $user->delete();

        $this->assertSame(0, DeviceToken::count());
    }
}
