<?php

namespace Tests\Feature;

use App\Mail\PasswordChangedMail;
use App\Mail\PasswordResetCodeMail;
use App\Mail\WelcomeMail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
        $this->withHeader('Accept-Language', 'es');
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function user(array $attrs = []): User
    {
        return User::factory()->create(['email' => 'ana@example.com', 'name' => 'Ana', 'password' => 'vieja12345', ...$attrs]);
    }

    private function forgot(string $email = 'ana@example.com'): TestResponse
    {
        return $this->postJson('/api/password/forgot', ['email' => $email]);
    }

    /** Código del último correo de restablecer enviado. */
    private function code(): string
    {
        return Mail::sent(PasswordResetCodeMail::class)->last()->code;
    }

    private function reset(string $code, array $extra = []): TestResponse
    {
        return $this->postJson('/api/password/reset', [
            'email' => 'ana@example.com',
            'code' => $code,
            'password' => 'nueva12345',
            'password_confirmation' => 'nueva12345',
            ...$extra,
        ]);
    }

    public function test_pedir_el_codigo_envia_un_correo_a_la_cuenta(): void
    {
        $this->user();

        $this->forgot()
            ->assertOk()
            ->assertJsonPath('message', 'Si el correo está registrado, te enviamos un código.')
            ->assertJsonPath('retry_after', 60);

        Mail::assertSent(PasswordResetCodeMail::class, 1);
        Mail::assertSent(PasswordResetCodeMail::class, fn ($m) => $m->hasTo('ana@example.com') && strlen($m->code) === 6);
    }

    public function test_el_codigo_se_guarda_con_hash_y_nunca_en_claro(): void
    {
        $user = $this->user();
        $this->forgot();

        $stored = $user->fresh()->password_reset_code;
        $this->assertNotSame($this->code(), $stored);
        $this->assertTrue(Hash::check($this->code(), $stored));
    }

    public function test_un_correo_que_no_existe_recibe_la_misma_respuesta_y_no_se_envia_nada(): void
    {
        $this->user();

        $known = $this->forgot('ana@example.com');
        Mail::fake();
        $unknown = $this->forgot('nadie@example.com');

        $unknown->assertOk();
        $this->assertSame($known->json('message'), $unknown->json('message'));
        $this->assertSame($known->json('retry_after'), $unknown->json('retry_after'));
        Mail::assertNothingSent();
    }

    public function test_no_distingue_mayusculas_ni_espacios_del_correo(): void
    {
        $this->user();

        $this->forgot('  ANA@Example.com ')->assertOk();

        Mail::assertSent(PasswordResetCodeMail::class, 1);
    }

    public function test_valida_el_correo(): void
    {
        $this->postJson('/api/password/forgot', [])->assertStatus(422)->assertJsonValidationErrors('email');
        $this->postJson('/api/password/forgot', ['email' => 'no-es-correo'])->assertStatus(422)->assertJsonValidationErrors('email');
    }

    public function test_no_envia_otro_codigo_antes_de_un_minuto_pero_responde_igual(): void
    {
        $this->user();
        $this->forgot()->assertOk();
        $first = $this->code();

        $this->forgot()->assertOk();

        Mail::assertSent(PasswordResetCodeMail::class, 1);
        $this->assertSame($first, $this->code());
    }

    public function test_pasado_el_minuto_se_envia_un_codigo_nuevo_que_invalida_el_anterior(): void
    {
        $this->user();
        $this->forgot();
        $old = $this->code();

        Carbon::setTestNow(now()->addSeconds(61));
        $this->forgot();

        Mail::assertSent(PasswordResetCodeMail::class, 2);
        $new = $this->code();
        $this->assertNotSame($old, $new);
        $this->reset($old)->assertStatus(422)->assertJsonPath('code', 'code_invalid');
        $this->reset($new)->assertOk();
    }

    public function test_si_falla_el_correo_la_respuesta_sigue_igual(): void
    {
        $this->user();
        Mail::shouldReceive('to')->andThrow(new \RuntimeException('smtp caído'));

        $this->forgot()->assertOk()->assertJsonPath('message', 'Si el correo está registrado, te enviamos un código.');
    }

    public function test_cambia_la_contrasena_y_deja_la_sesion_iniciada(): void
    {
        $user = $this->user();
        $this->forgot();

        $res = $this->reset($this->code())
            ->assertOk()
            ->assertJsonPath('user.email', 'ana@example.com')
            ->assertJsonStructure(['user', 'token']);

        // La contraseña nueva entra, la vieja ya no.
        $this->postJson('/api/login', ['email' => 'ana@example.com', 'password' => 'nueva12345'])->assertOk();
        $this->postJson('/api/login', ['email' => 'ana@example.com', 'password' => 'vieja12345'])->assertStatus(422);

        // El token devuelto sirve.
        $this->withHeader('Authorization', 'Bearer '.$res->json('token'))->getJson('/api/me')->assertOk();

        // El código queda gastado.
        $fresh = $user->fresh();
        $this->assertNull($fresh->password_reset_code);
        $this->assertNull($fresh->password_reset_expires_at);
    }

    public function test_cierra_las_sesiones_abiertas_antes_del_cambio(): void
    {
        $user = $this->user();
        $oldToken = $user->createToken('app')->plainTextToken;
        $this->forgot();

        $this->reset($this->code())->assertOk();

        $this->assertSame(1, $user->tokens()->count(), 'solo queda la sesión nueva');
        $this->app['auth']->forgetGuards();
        $this->withHeader('Authorization', 'Bearer '.$oldToken)->getJson('/api/me')->assertUnauthorized();
    }

    public function test_avisa_por_correo_que_la_contrasena_cambio(): void
    {
        $this->user();
        $this->forgot();

        $this->reset($this->code())->assertOk();

        Mail::assertSent(PasswordChangedMail::class, 1);
        Mail::assertSent(PasswordChangedMail::class, fn ($m) => $m->hasTo('ana@example.com') && $m->userName === 'Ana');
    }

    public function test_el_codigo_es_de_un_solo_uso(): void
    {
        $this->user();
        $this->forgot();
        $code = $this->code();

        $this->reset($code)->assertOk();
        $this->reset($code)->assertStatus(422)->assertJsonPath('code', 'code_invalid');
    }

    public function test_un_codigo_incorrecto_se_rechaza_y_se_bloquea_tras_cinco_intentos(): void
    {
        $user = $this->user();
        $this->forgot();
        $right = $this->code();
        $wrong = $right === '000000' ? '111111' : '000000';

        foreach (range(1, 4) as $i) {
            $this->reset($wrong)->assertStatus(422)->assertJsonPath('code', 'code_invalid');
        }
        $this->reset($wrong)->assertStatus(422)->assertJsonPath('code', 'code_locked');

        // Bloqueado: ni el código correcto sirve hasta pedir uno nuevo.
        $this->reset($right)->assertStatus(422)->assertJsonPath('code', 'code_locked');
        $this->assertTrue(Hash::check('vieja12345', $user->fresh()->password), 'la contraseña no cambió');

        Carbon::setTestNow(now()->addSeconds(61));
        $this->forgot();
        $this->reset($this->code())->assertOk();
    }

    public function test_un_codigo_vencido_pide_uno_nuevo(): void
    {
        $this->user();
        $this->forgot();
        $code = $this->code();

        Carbon::setTestNow(now()->addMinutes(16));

        $this->reset($code)->assertStatus(422)->assertJsonPath('code', 'code_expired');
    }

    public function test_un_correo_inexistente_o_sin_codigo_pedido_responde_como_codigo_incorrecto(): void
    {
        $this->user();

        $unknown = $this->reset('123456', ['email' => 'nadie@example.com']);
        $noCode = $this->reset('123456');

        $unknown->assertStatus(422)->assertJsonPath('code', 'code_invalid');
        $noCode->assertStatus(422)->assertJsonPath('code', 'code_invalid');
        $this->assertSame($unknown->json(), $noCode->json(), 'no revela qué correos existen');
    }

    public function test_valida_los_campos_del_cambio(): void
    {
        $this->user();
        $this->forgot();
        $code = $this->code();

        $this->reset($code, ['password' => 'corta', 'password_confirmation' => 'corta'])
            ->assertStatus(422)->assertJsonValidationErrors('password');
        $this->reset($code, ['password_confirmation' => 'otra-distinta'])
            ->assertStatus(422)->assertJsonValidationErrors('password');
        $this->reset('12ab56')->assertStatus(422)->assertJsonValidationErrors('code');
        $this->reset('12345')->assertStatus(422)->assertJsonValidationErrors('code');
        $this->postJson('/api/password/reset', [])->assertStatus(422)
            ->assertJsonValidationErrors(['email', 'code', 'password']);

        $this->reset($code)->assertOk();
    }

    public function test_una_cuenta_sin_verificar_queda_verificada_y_recibe_la_bienvenida(): void
    {
        $user = $this->user(['email_verified_at' => null]);
        $this->forgot();

        $this->reset($this->code())->assertOk();

        $this->assertTrue($user->fresh()->hasVerifiedEmail());
        Mail::assertSent(WelcomeMail::class, 1);
    }

    public function test_una_cuenta_ya_verificada_no_recibe_otra_bienvenida(): void
    {
        $this->user();
        $this->forgot();

        $this->reset($this->code())->assertOk();

        Mail::assertNotSent(WelcomeMail::class);
    }

    public function test_una_cuenta_creada_con_google_puede_fijar_una_contrasena(): void
    {
        $user = $this->user(['google_id' => 'g-123', 'password' => str()->random(48)]);
        $this->forgot();

        $this->reset($this->code())->assertOk();

        $this->postJson('/api/login', ['email' => 'ana@example.com', 'password' => 'nueva12345'])->assertOk();
        $this->assertSame('g-123', $user->fresh()->google_id, 'sigue ligada a Google');
    }

    public function test_los_mensajes_y_el_correo_salen_en_el_idioma_de_la_peticion(): void
    {
        $this->user();

        $this->withHeader('Accept-Language', 'en')->forgot()
            ->assertOk()
            ->assertJsonPath('message', 'If the email is registered, we sent you a code.');

        Mail::assertSent(PasswordResetCodeMail::class, function ($m) {
            return $m->envelope()->subject === 'Reset your Rayita password';
        });
        $this->withHeader('Accept-Language', 'en')->reset('000000')
            ->assertStatus(422)->assertJsonPath('message', 'The code is incorrect.');
    }

    public function test_pedir_codigos_tiene_limite_por_minuto(): void
    {
        foreach (range(1, 5) as $i) {
            $this->forgot("persona{$i}@example.com")->assertOk();
        }

        $this->forgot('persona6@example.com')->assertStatus(429);
    }

    public function test_no_hay_codigo_ni_hash_en_las_respuestas_del_usuario(): void
    {
        $this->user();
        $this->forgot();

        $res = $this->reset($this->code())->assertOk();

        $res->assertJsonMissingPath('user.password_reset_code')
            ->assertJsonMissingPath('user.password_reset_expires_at')
            ->assertJsonMissingPath('user.password');
    }
}
