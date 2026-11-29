<?php

namespace App\Mail;

use Illuminate\Mail\Mailables\Envelope;

/** Aviso de seguridad: la contraseña de la cuenta acaba de cambiar. */
class PasswordChangedMail extends BrandedMail
{
    public function __construct(public readonly string $userName, public readonly string $date) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('Tu contraseña de Rayita cambió'));
    }

    protected function template(): string
    {
        return 'password-changed';
    }

    protected function data(): array
    {
        return ['userName' => $this->userName, 'date' => $this->date];
    }
}
