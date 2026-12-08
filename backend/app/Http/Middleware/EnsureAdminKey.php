<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Protege el panel de estadísticas con una llave (ADMIN_KEY en el .env) enviada en
 * la cabecera X-Admin-Key. Sin ADMIN_KEY configurada, el panel no existe (404).
 */
class EnsureAdminKey
{
    public function handle(Request $request, Closure $next): Response
    {
        $key = (string) config('app.admin_key');

        if ($key === '') {
            abort(404);
        }

        if (! hash_equals($key, (string) $request->header('X-Admin-Key'))) {
            return response()->json(['message' => __('Llave de administrador incorrecta.')], 403);
        }

        return $next($request);
    }
}
