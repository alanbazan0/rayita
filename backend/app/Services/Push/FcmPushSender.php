<?php

namespace App\Services\Push;

use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Firebase Cloud Messaging (API HTTP v1). Se autentica con la cuenta de servicio:
 * firma un JWT, lo cambia por un token de acceso (dura una hora) y lo guarda en caché.
 */
class FcmPushSender implements PushSender
{
    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    /** @param  array{project_id: string, client_email: string, private_key: string}  $account */
    public function __construct(private readonly array $account) {}

    public static function fromBase64(?string $b64): ?self
    {
        if (! $b64) {
            return null;
        }
        $json = json_decode((string) base64_decode($b64, true), true);
        if (! is_array($json) || empty($json['project_id']) || empty($json['client_email']) || empty($json['private_key'])) {
            return null;
        }

        return new self($json);
    }

    public function send(string $token, string $title, string $body, array $data = []): PushResult
    {
        try {
            $response = Http::withToken($this->accessToken())
                ->timeout(15)
                ->post("https://fcm.googleapis.com/v1/projects/{$this->account['project_id']}/messages:send", [
                    'message' => [
                        'token' => $token,
                        'notification' => ['title' => $title, 'body' => $body],
                        'data' => array_map('strval', $data),
                        'android' => ['priority' => 'HIGH', 'notification' => ['channel_id' => 'countdowns']],
                    ],
                ]);
        } catch (\Throwable $e) {
            Log::error('FCM: no se pudo enviar el push: '.$e->getMessage());

            return PushResult::Failed;
        }

        if ($response->successful()) {
            return PushResult::Sent;
        }

        $status = $response->json('error.status');
        if (in_array($status, ['NOT_FOUND', 'UNREGISTERED', 'INVALID_ARGUMENT'], true)) {
            return PushResult::InvalidToken;
        }

        Log::error('FCM: respuesta inesperada', ['status' => $response->status(), 'error' => $status]);

        return PushResult::Failed;
    }

    private function accessToken(): string
    {
        return Cache::remember('fcm.access_token', now()->addMinutes(50), function (): string {
            $now = time();
            $jwt = JWT::encode([
                'iss' => $this->account['client_email'],
                'scope' => self::SCOPE,
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $now,
                'exp' => $now + 3600,
            ], $this->account['private_key'], 'RS256');

            return (string) Http::asForm()->timeout(15)->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ])->throw()->json('access_token');
        });
    }
}
