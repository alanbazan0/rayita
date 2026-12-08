<?php

namespace App\Http\Controllers;

use App\Models\LandingEvent;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * Registra las visitas y los clics de la página /descargar (la que usan los anuncios).
 * No guarda la IP: solo un hash que cambia cada día para contar visitantes únicos.
 */
class TrackController extends Controller
{
    private const BOTS = '/bot|crawl|spider|facebookexternalhit|facebot|meta-external|preview|headless|lighthouse|curl|wget|python|httpclient/i';

    public function store(Request $request): Response
    {
        $data = $request->validate([
            'event' => ['required', 'in:visit,click'],
            'page' => ['nullable', 'string', 'max:60'],
            'utm_source' => ['nullable', 'string', 'max:60'],
            'utm_medium' => ['nullable', 'string', 'max:60'],
            'utm_campaign' => ['nullable', 'string', 'max:60'],
            'referrer' => ['nullable', 'string', 'max:500'],
        ]);

        $agent = (string) $request->userAgent();
        $host = isset($data['referrer']) ? parse_url($data['referrer'], PHP_URL_HOST) : null;

        LandingEvent::create([
            'event' => $data['event'],
            'page' => $data['page'] ?? 'descargar',
            'utm_source' => $data['utm_source'] ?? null,
            'utm_medium' => $data['utm_medium'] ?? null,
            'utm_campaign' => $data['utm_campaign'] ?? null,
            'referrer_host' => is_string($host) ? mb_substr($host, 0, 100) : null,
            'visitor_hash' => hash('sha256', $request->ip().'|'.$agent.'|'.now()->toDateString().'|'.config('app.key')),
            'is_bot' => $agent === '' || preg_match(self::BOTS, $agent) === 1,
        ]);

        return response()->noContent();
    }
}
