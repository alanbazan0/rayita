<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;

/**
 * Base de los correos de Rayita: todos comparten la misma plantilla (resources/views/emails/layout)
 * y salen en HTML y en texto plano, en el idioma activo de la petición.
 */
abstract class BrandedMail extends Mailable
{
    /** Nombre de la vista (sin el prefijo "emails."), p. ej. "welcome". */
    abstract protected function template(): string;

    /** Variables de la vista. @return array<string, mixed> */
    abstract protected function data(): array;

    public function content(): Content
    {
        return new Content(
            view: 'emails.'.$this->template(),
            text: 'emails.text.'.$this->template(),
            with: [...$this->data(), 'email' => $this->to[0]['address'] ?? null],
        );
    }
}
