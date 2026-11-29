<?php

namespace App\Mail;

use Illuminate\Mail\Mailables\Envelope;

/** Bienvenida: se envía una sola vez, cuando el correo de la cuenta queda verificado. */
class WelcomeMail extends BrandedMail
{
    public function __construct(public readonly string $userName) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('¡Bienvenido a Rayita!'));
    }

    protected function template(): string
    {
        return 'welcome';
    }

    protected function data(): array
    {
        return ['userName' => $this->userName];
    }
}
