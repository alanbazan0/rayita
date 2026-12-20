<?php

namespace Tests\Feature;

use App\Mail\BrandedMail;
use App\Mail\CountdownReminderMail;
use App\Mail\PasswordChangedMail;
use App\Mail\PasswordResetCodeMail;
use App\Mail\VerificationCodeMail;
use App\Mail\WelcomeMail;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/** Los cuatro correos comparten plantilla: mismo encabezado, tarjeta y pie, en HTML y en texto. */
class EmailTemplatesTest extends TestCase
{
    /** @return array<string, array{0: BrandedMail}> */
    public static function mails(): array
    {
        return [
            'verificación' => [new VerificationCodeMail('482915', 'Ana', 15)],
            'restablecer' => [new PasswordResetCodeMail('730264', 'Ana', 15)],
            'contraseña cambiada' => [new PasswordChangedMail('Ana', '29 de noviembre de 2026, 14:35 UTC')],
            'bienvenida' => [new WelcomeMail('Ana')],
            'cuenta regresiva' => [new CountdownReminderMail('Ana', 'Cancelar Netflix: faltan 3 días', 'Vence el 22 de diciembre de 2026.')],
        ];
    }

    private function html(BrandedMail $mail, string $locale = 'es'): string
    {
        app()->setLocale($locale);

        return $mail->to('ana@example.com')->render();
    }

    #[DataProvider('mails')]
    public function test_todos_comparten_encabezado_marca_y_pie(BrandedMail $mail): void
    {
        $html = $this->html($mail);

        $this->assertStringContainsString('<!DOCTYPE html>', $html);
        $this->assertStringContainsString('lang="es"', $html);
        // Encabezado con el índigo de la app, el logo y el nombre.
        $this->assertStringContainsString('bgcolor="#5C5EDD"', $html);
        $this->assertStringContainsString('https://rayita.alanbazan.com.mx/email/logo.png', $html);
        $this->assertStringContainsString('>Rayita</td>', $html);
        // Tarjeta blanca y pie con ayuda, destinatario y privacidad.
        $this->assertStringContainsString('background:#FFFFFF', $html);
        $this->assertStringContainsString('support@alanbazan.com.mx', $html);
        $this->assertStringContainsString('Este correo se envió a ana@example.com.', $html);
        $this->assertStringContainsString('https://rayita.alanbazan.com.mx/privacidad', $html);
        $this->assertStringContainsString('Hábitos día a día', $html);
        // Saludo por nombre y texto de vista previa para la bandeja de entrada.
        $this->assertStringContainsString('Hola Ana,', $html);
        $this->assertStringContainsString('display:none;max-height:0', $html);
    }

    #[DataProvider('mails')]
    public function test_todos_usan_la_misma_tipografia_y_colores(BrandedMail $mail): void
    {
        $html = $this->html($mail);

        foreach (["'Nunito'", '#17262A', '#6B7A8F', '#F2F3F8'] as $token) {
            $this->assertStringContainsString($token, $html);
        }
    }

    #[DataProvider('mails')]
    public function test_todos_tienen_version_de_texto_plano_con_el_mismo_contenido(BrandedMail $mail): void
    {
        app()->setLocale('es');
        $content = $mail->to('ana@example.com')->content();
        $text = view($content->text, $content->with)->render();

        $this->assertStringContainsString('Hola Ana,', $text);
        $this->assertStringContainsString('support@alanbazan.com.mx', $text);
        $this->assertStringContainsString('Este correo se envió a ana@example.com.', $text);
        $this->assertStringNotContainsString('<', $text, 'sin HTML');
    }

    public function test_el_codigo_aparece_en_el_html_y_en_el_texto(): void
    {
        app()->setLocale('es');
        foreach ([new VerificationCodeMail('482915', 'Ana', 15), new PasswordResetCodeMail('482915', 'Ana', 15)] as $mail) {
            $html = $mail->to('ana@example.com')->render();
            $content = $mail->content();
            $text = view($content->text, $content->with)->render();

            $this->assertStringContainsString('482915', $html);
            $this->assertStringContainsString('482915', $text);
            $this->assertStringContainsString('15 minutos', $html);
            $this->assertStringContainsString('Nunca compartas este código con nadie.', $html);
            // La vista previa de la bandeja muestra el código sin abrir el correo.
            $this->assertStringContainsString('Tu código es 482915', $html);
        }
    }

    public function test_los_asuntos_estan_en_espanol_e_ingles(): void
    {
        $subjects = fn (string $locale) => collect([
            new VerificationCodeMail('1', 'A', 15),
            new PasswordResetCodeMail('1', 'A', 15),
            new PasswordChangedMail('A', 'x'),
            new WelcomeMail('A'),
        ])->map(function ($mail) use ($locale) {
            app()->setLocale($locale);

            return $mail->envelope()->subject;
        })->all();

        $this->assertSame([
            'Tu código de verificación de Rayita',
            'Restablece tu contraseña de Rayita',
            'Tu contraseña de Rayita cambió',
            '¡Bienvenido a Rayita!',
        ], $subjects('es'));
        $this->assertSame([
            'Your Rayita verification code',
            'Reset your Rayita password',
            'Your Rayita password changed',
            'Welcome to Rayita!',
        ], $subjects('en'));
    }

    #[DataProvider('mails')]
    public function test_en_ingles_no_queda_texto_en_espanol(BrandedMail $mail): void
    {
        $html = $this->html($mail, 'en');

        $this->assertStringContainsString('lang="en"', $html);
        foreach (['Hábitos día a día', 'Escríbenos', 'Este correo se envió', 'Política de privacidad', 'Nunca compartas'] as $spanish) {
            $this->assertStringNotContainsString($spanish, $html);
        }
        $this->assertStringContainsString('Habits, day by day', $html);
        $this->assertStringContainsString('Privacy policy', $html);
    }

    public function test_el_nombre_se_escapa_y_no_inyecta_html(): void
    {
        app()->setLocale('es');
        $evil = '<script>alert(1)</script><img src=x onerror=alert(2)>';

        foreach ([new VerificationCodeMail('123456', $evil, 15), new WelcomeMail($evil), new PasswordChangedMail($evil, 'hoy')] as $mail) {
            $html = $mail->to('ana@example.com')->render();

            $this->assertStringNotContainsString('<script>alert(1)</script>', $html);
            $this->assertStringNotContainsString('<img src=x', $html);
            $this->assertStringContainsString('&lt;script&gt;', $html);
        }
    }

    public function test_la_bienvenida_explica_como_empezar_en_tres_pasos(): void
    {
        app()->setLocale('es');
        $html = (new WelcomeMail('Ana'))->to('ana@example.com')->render();

        $this->assertStringContainsString('¡Bienvenido a Rayita!', $html);
        $this->assertStringContainsString('CÓMO EMPEZAR', $html);
        $this->assertStringContainsString('Crea tu primer hábito', $html);
        $this->assertStringContainsString('Marca el día de hoy con un toque.', $html);
        $this->assertStringContainsString('elige desde qué fecha empezaste', $html);
        // Es solo bienvenida: no lleva código ni nada que pedir.
        $this->assertDoesNotMatchRegularExpression('/\d{6}/', $html);
    }

    public function test_el_aviso_de_contrasena_cambiada_dice_cuando_y_que_hacer_si_no_fue_el_usuario(): void
    {
        app()->setLocale('es');
        $html = (new PasswordChangedMail('Ana', '29 de noviembre de 2026, 14:35 UTC'))->to('ana@example.com')->render();

        $this->assertStringContainsString('29 de noviembre de 2026, 14:35 UTC', $html);
        $this->assertStringContainsString('cerramos las sesiones abiertas', $html);
        $this->assertStringContainsString('Si no fuiste tú, escríbenos de inmediato a support@alanbazan.com.mx.', $html);
    }

    public function test_la_direccion_de_ayuda_y_el_sitio_se_pueden_configurar(): void
    {
        config(['app.support_email' => 'ayuda@ejemplo.com', 'app.web_url' => 'https://otro.ejemplo.com/']);
        app()->setLocale('es');

        $html = (new WelcomeMail('Ana'))->to('ana@example.com')->render();

        $this->assertStringContainsString('ayuda@ejemplo.com', $html);
        $this->assertStringContainsString('https://otro.ejemplo.com/email/logo.png', $html);
        $this->assertStringContainsString('https://otro.ejemplo.com/privacidad', $html);
    }

    public function test_el_logo_de_los_correos_existe_en_la_web(): void
    {
        $logo = base_path('../app/web/email/logo.png');

        $this->assertFileExists($logo);
        [$w, $h] = getimagesize($logo);
        $this->assertSame([160, 96], [$w, $h], 'el doble del tamaño con que se muestra (80 × 48)');
    }
}
