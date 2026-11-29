<?php

namespace App\Services;

use App\Mail\PasswordChangedMail;
use App\Mail\PasswordResetCodeMail;
use App\Models\User;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Restablecer la contraseña con un código de 6 dígitos enviado por correo (igual que la verificación):
 * vence en 15 minutos, admite 5 intentos y se puede pedir uno nuevo cada 60 segundos.
 *
 * Quien pide el código nunca sabe si el correo existe: la respuesta es la misma.
 */
class PasswordResetService
{
    public const TTL_MINUTES = 15;

    public const MAX_ATTEMPTS = 5;

    public const RESEND_SECONDS = 60;

    public const OK = 'ok';

    public const INVALID = 'invalid';

    public const EXPIRED = 'expired';

    public const LOCKED = 'locked';

    /** Busca la cuenta sin distinguir mayúsculas ni espacios. */
    public function find(string $email): ?User
    {
        return User::query()->whereRaw('LOWER(email) = ?', [mb_strtolower(trim($email))])->first();
    }

    /**
     * Genera y envía un código si la cuenta existe y no se pidió otro hace menos de un minuto.
     * No devuelve nada a propósito: así no se puede averiguar qué correos están registrados.
     */
    public function request(string $email): void
    {
        $user = $this->find($email);
        if ($user === null || $this->secondsUntilResend($user) > 0) {
            return;
        }

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $user->forceFill([
            'password_reset_code' => Hash::make($code),
            'password_reset_expires_at' => now()->addMinutes(self::TTL_MINUTES),
            'password_reset_attempts' => 0,
            'password_reset_sent_at' => now(),
        ])->save();

        try {
            Mail::to($user->email)->send(new PasswordResetCodeMail($code, $user->name, self::TTL_MINUTES));
        } catch (\Throwable $e) {
            Log::error('No se pudo enviar el código para restablecer la contraseña: '.$e->getMessage());
        }
    }

    public function secondsUntilResend(User $user): int
    {
        $sentAt = $user->password_reset_sent_at;
        if ($sentAt === null) {
            return 0;
        }

        return max(0, (int) ceil(self::RESEND_SECONDS - $sentAt->diffInSeconds(now(), true)));
    }

    /**
     * Cambia la contraseña si el código es correcto. Con éxito: cierra todas las sesiones, deja la
     * cuenta verificada (el código llegó a su correo) y avisa por correo.
     *
     * @return array{0: self::OK|self::INVALID|self::EXPIRED|self::LOCKED, 1: ?User}
     */
    public function reset(string $email, string $code, string $password): array
    {
        $user = $this->find($email);

        // Cuenta inexistente o sin código pedido: mismo resultado que un código incorrecto.
        if ($user === null || $user->password_reset_code === null || $user->password_reset_expires_at === null) {
            return [self::INVALID, null];
        }

        if ($user->password_reset_expires_at->isPast()) {
            return [self::EXPIRED, null];
        }

        if ($user->password_reset_attempts >= self::MAX_ATTEMPTS) {
            return [self::LOCKED, null];
        }

        if (! Hash::check($code, $user->password_reset_code)) {
            $user->forceFill(['password_reset_attempts' => $user->password_reset_attempts + 1])->save();

            return [$user->password_reset_attempts >= self::MAX_ATTEMPTS ? self::LOCKED : self::INVALID, null];
        }

        $wasVerified = $user->hasVerifiedEmail();

        $user->forceFill([
            'password' => $password,
            'email_verified_at' => $user->email_verified_at ?? now(),
            'password_reset_code' => null,
            'password_reset_expires_at' => null,
            'password_reset_attempts' => 0,
            'password_reset_sent_at' => null,
            // Un código de verificación pendiente ya no hace falta.
            'email_verification_code' => null,
            'email_verification_expires_at' => null,
            'email_verification_attempts' => 0,
        ])->save();

        // Si alguien más tenía la sesión abierta, deja de tenerla.
        $user->tokens()->delete();

        try {
            Mail::to($user->email)->send(new PasswordChangedMail(
                $user->name,
                now()->isoFormat('LL, HH:mm').' UTC',
            ));
        } catch (\Throwable $e) {
            Log::error('No se pudo enviar el aviso de contraseña cambiada: '.$e->getMessage());
        }

        if (! $wasVerified) {
            WelcomeMailer::send($user);
        }

        return [self::OK, $user];
    }
}
