<?php

namespace App\Http\Controllers;

use App\Models\DeviceToken;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Registro del dispositivo para recibir avisos push de las cuentas regresivas. */
class DeviceController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'token' => ['required', 'string', 'max:255'],
            'platform' => ['sometimes', 'in:android,ios'],
            'timezone' => ['required', 'timezone:all'],
            'locale' => ['sometimes', 'in:es,en'],
        ], [
            'token.required' => __('El token del dispositivo es obligatorio.'),
            'timezone.required' => __('La zona horaria es obligatoria.'),
            'timezone.timezone' => __('La zona horaria no es válida.'),
        ]);

        $user = $request->user();

        // Un token pertenece a un solo usuario: si alguien más inicia sesión en este teléfono, pasa a él.
        DeviceToken::updateOrCreate(
            ['token' => $data['token']],
            ['user_id' => $user->id, 'platform' => $data['platform'] ?? 'android', 'last_seen_at' => now()],
        );

        $user->forceFill(array_filter([
            'timezone' => $data['timezone'],
            'locale' => $data['locale'] ?? null,
        ]))->save();

        return response()->json(['message' => __('Dispositivo registrado.')]);
    }

    /** Se llama al cerrar sesión para que ese teléfono deje de recibir avisos de la cuenta. */
    public function destroy(Request $request): JsonResponse
    {
        $data = $request->validate(['token' => ['required', 'string', 'max:255']]);

        $request->user()->deviceTokens()->where('token', $data['token'])->delete();

        return response()->json(null, 204);
    }
}
