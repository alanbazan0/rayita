<?php

namespace App\Services\Push;

/** Envía una notificación push a un dispositivo. La implementación real usa Firebase Cloud Messaging. */
interface PushSender
{
    /**
     * @param  array<string, string>  $data  Datos para que la app abra la pantalla correcta.
     */
    public function send(string $token, string $title, string $body, array $data = []): PushResult;
}
