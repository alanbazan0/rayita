<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Log;

/** Se usa cuando Firebase no está configurado: no envía nada y deja constancia en el log. */
class NullPushSender implements PushSender
{
    public function send(string $token, string $title, string $body, array $data = []): PushResult
    {
        Log::warning('Push no enviado: Firebase no está configurado (FCM_SERVICE_ACCOUNT_B64).');

        return PushResult::Failed;
    }
}
