<?php

namespace Tests\Feature;

use App\Mail\VerificationCodeMail;
use App\Mail\WelcomeMail;
use App\Models\User;
use App\Services\GoogleIdTokenVerifier;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

/** La bienvenida se envía una sola vez: al quedar verificado el correo, o al crear la cuenta con Google. */
class WelcomeEmailTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
        config(['registration.invite_code' => null]);
        $this->withHeader('Accept-Language', 'es');
    }

    private function register(): string
    {
        return $this->postJson('/api/register', [
            'name' => 'Ana', 'email' => 'ana@example.com',
            'password' => 'secreto123', 'password_confirmation' => 'secreto123',
        ])->assertCreated()->json('token');
    }

    private function verify(string $token): void
    {
        $code = Mail::sent(VerificationCodeMail::class)->last()->code;
        $this->withHeader('Authorization', "Bearer $token")->postJson('/api/email/verify', ['code' => $code])->assertOk();
    }

    private function google(string $email = 'ana@example.com'): void
    {
        $this->mock(GoogleIdTokenVerifier::class, function ($mock) use ($email) {
            $mock->shouldReceive('verify')->andReturn(['sub' => 'g-1', 'email' => $email, 'name' => 'Ana', 'picture' => null]);
            $mock->shouldReceive('audiences')->andReturn(['web.apps.googleusercontent.com']);
        });
        $this->postJson('/api/google', ['id_token' => 'token'])->assertSuccessful();
    }

    public function test_registrarse_envia_el_codigo_pero_todavia_no_la_bienvenida(): void
    {
        $this->register();

        Mail::assertSent(VerificationCodeMail::class, 1);
        Mail::assertNotSent(WelcomeMail::class);
    }

    public function test_al_verificar_el_correo_llega_la_bienvenida(): void
    {
        $token = $this->register();

        $this->verify($token);

        Mail::assertSent(WelcomeMail::class, 1);
        Mail::assertSent(WelcomeMail::class, fn ($m) => $m->hasTo('ana@example.com') && $m->userName === 'Ana');
    }

    public function test_un_codigo_incorrecto_no_dispara_la_bienvenida(): void
    {
        $token = $this->register();

        $this->withHeader('Authorization', "Bearer $token")->postJson('/api/email/verify', ['code' => '000000'])
            ->assertStatus(422);

        Mail::assertNotSent(WelcomeMail::class);
    }

    public function test_verificar_otra_vez_no_repite_la_bienvenida(): void
    {
        $token = $this->register();
        $code = Mail::sent(VerificationCodeMail::class)->last()->code;
        $auth = $this->withHeader('Authorization', "Bearer $token");

        $auth->postJson('/api/email/verify', ['code' => $code])->assertOk();
        $auth->postJson('/api/email/verify', ['code' => $code])->assertOk();

        Mail::assertSent(WelcomeMail::class, 1);
    }

    public function test_una_cuenta_nueva_con_google_recibe_la_bienvenida(): void
    {
        $this->google();

        Mail::assertSent(WelcomeMail::class, 1);
        Mail::assertNotSent(VerificationCodeMail::class);
    }

    public function test_volver_a_entrar_con_google_no_repite_la_bienvenida(): void
    {
        $this->google();
        $this->google();
        $this->google();

        Mail::assertSent(WelcomeMail::class, 1);
    }

    public function test_una_cuenta_de_correo_sin_verificar_que_entra_con_google_la_recibe(): void
    {
        User::factory()->unverified()->create(['email' => 'ana@example.com', 'name' => 'Ana']);

        $this->google();

        Mail::assertSent(WelcomeMail::class, 1);
    }

    public function test_una_cuenta_ya_verificada_que_se_liga_a_google_no_la_recibe_de_nuevo(): void
    {
        User::factory()->create(['email' => 'ana@example.com', 'name' => 'Ana']);

        $this->google();

        Mail::assertNotSent(WelcomeMail::class);
    }

    public function test_la_bienvenida_sale_en_el_idioma_de_la_peticion(): void
    {
        $token = $this->withHeader('Accept-Language', 'en')->postJson('/api/register', [
            'name' => 'Ana', 'email' => 'ana@example.com',
            'password' => 'secreto123', 'password_confirmation' => 'secreto123',
        ])->assertCreated()->json('token');
        $code = Mail::sent(VerificationCodeMail::class)->last()->code;

        $this->withHeader('Accept-Language', 'en')->withHeader('Authorization', "Bearer $token")
            ->postJson('/api/email/verify', ['code' => $code])->assertOk();

        Mail::assertSent(WelcomeMail::class, fn ($m) => $m->envelope()->subject === 'Welcome to Rayita!');
    }

    public function test_si_falla_el_correo_de_bienvenida_la_verificacion_sigue_funcionando(): void
    {
        $token = $this->register();
        $code = Mail::sent(VerificationCodeMail::class)->last()->code;
        Mail::shouldReceive('to')->andThrow(new \RuntimeException('smtp caído'));

        $this->withHeader('Authorization', "Bearer $token")->postJson('/api/email/verify', ['code' => $code])
            ->assertOk()
            ->assertJsonPath('user.email', 'ana@example.com');

        $this->assertTrue(User::firstWhere('email', 'ana@example.com')->hasVerifiedEmail());
    }

    public function test_si_falla_el_correo_con_google_el_inicio_de_sesion_sigue_funcionando(): void
    {
        $this->mock(GoogleIdTokenVerifier::class, function ($mock) {
            $mock->shouldReceive('verify')->andReturn(['sub' => 'g-1', 'email' => 'ana@example.com', 'name' => 'Ana', 'picture' => null]);
            $mock->shouldReceive('audiences')->andReturn(['web.apps.googleusercontent.com']);
        });
        Mail::shouldReceive('to')->andThrow(new \RuntimeException('smtp caído'));

        $this->postJson('/api/google', ['id_token' => 'token'])->assertCreated()->assertJsonStructure(['user', 'token']);
    }
}
