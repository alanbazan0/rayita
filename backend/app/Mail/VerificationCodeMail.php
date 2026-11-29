<?php

namespace App\Mail;

use Illuminate\Mail\Mailables\Envelope;

/** Correo con el código de 6 dígitos para verificar la cuenta. */
class VerificationCodeMail extends BrandedMail
{
    public function __construct(
        public readonly string $code,
        public readonly string $userName,
        public readonly int $minutes,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('Tu código de verificación de Rayita'));
    }

    protected function template(): string
    {
        return 'verification';
    }

    protected function data(): array
    {
        return ['code' => $this->code, 'userName' => $this->userName, 'minutes' => $this->minutes];
    }
}
