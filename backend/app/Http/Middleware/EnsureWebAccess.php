<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * La versión web de Rayita es un extra para quien quitó los anuncios.
 *
 * La app web identifica sus peticiones con la cabecera `X-Client: web`; si la
 * cuenta no tiene la compra de "Quitar anuncios", se le niega la API de hábitos.
 * Las apps de Android no mandan la cabecera y no se ven afectadas.
 * Se puede apagar con WEB_REQUIRES_PURCHASE=false.
 *
 * Nota: la cabecera la manda el cliente, así que esto no frena a quien llame a
 * la API a mano sin ella; es un control de producto, no de seguridad.
 */
class EnsureWebAccess
{
    /** La petición viene de la app web y la web está restringida a quienes pagaron. */
    public static function isRestrictedWeb(Request $request): bool
    {
        return strtolower((string) $request->header('X-Client')) === 'web'
            && config('app.web_requires_purchase');
    }

    /** Las cuentas nuevas no se crean desde la web (no tendrían la compra): solo desde la app. */
    public static function signupBlockedResponse(): Response
    {
        return response()->json([
            'message' => __('Las cuentas nuevas se crean en la app de Android.'),
            'code' => 'web_signup_disabled',
        ], 403);
    }

    public function handle(Request $request, Closure $next): Response
    {
        if (self::isRestrictedWeb($request) && ! $request->user()?->ads_removed) {
            return response()->json([
                'message' => __('La versión web es para quienes quitaron los anuncios. Cómpralo en la app de Android.'),
                'code' => 'web_requires_purchase',
            ], 403);
        }

        return $next($request);
    }
}
