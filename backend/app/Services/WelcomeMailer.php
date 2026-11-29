<?php

namespace App\Services;

use App\Mail\WelcomeMail;
use App\Models\User;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Envía la bienvenida. Un fallo del correo nunca debe romper el registro, la verificación ni el
 * inicio de sesión: se registra y se sigue.
 */
class WelcomeMailer
{
    public static function send(User $user): void
    {
        try {
            Mail::to($user->email)->send(new WelcomeMail($user->name));
        } catch (\Throwable $e) {
            Log::error('No se pudo enviar el correo de bienvenida: '.$e->getMessage());
        }
    }
}
