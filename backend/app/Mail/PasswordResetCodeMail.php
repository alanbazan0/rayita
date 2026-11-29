<?php

namespace App\Mail;

use Illuminate\Mail\Mailables\Envelope;

/** Correo con el código de 6 dígitos para restablecer la contraseña. */
class PasswordResetCodeMail extends BrandedMail
{
    public function __construct(
        public readonly string $code,
        public readonly string $userName,
        public readonly int $minutes,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('Restablece tu contraseña de Rayita'));
    }

    protected function template(): string
    {
        return 'password-reset';
    }

    protected function data(): array
    {
        return ['code' => $this->code, 'userName' => $this->userName, 'minutes' => $this->minutes];
    }
}
