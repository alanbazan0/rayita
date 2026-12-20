<?php

namespace App\Services\Push;

enum PushResult: string
{
    /** El proveedor aceptó el mensaje. */
    case Sent = 'sent';
    /** El token ya no existe (app desinstalada): hay que borrarlo. */
    case InvalidToken = 'invalid_token';
    /** Falló por otra razón (red, credenciales): se puede reintentar. */
    case Failed = 'failed';
}
