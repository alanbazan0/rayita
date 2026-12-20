<?php

namespace App\Mail;

use Illuminate\Mail\Mailables\Envelope;

/** Aviso por correo: se acerca la fecha de una cuenta regresiva. */
class CountdownReminderMail extends BrandedMail
{
    public function __construct(
        public readonly string $userName,
        public readonly string $title,
        public readonly string $body,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: $this->title);
    }

    protected function template(): string
    {
        return 'countdown-reminder';
    }

    protected function data(): array
    {
        return ['userName' => $this->userName, 'title' => $this->title, 'body' => $this->body];
    }
}
