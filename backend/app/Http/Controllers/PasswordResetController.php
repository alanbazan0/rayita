<?php

namespace App\Http\Controllers;

use App\Services\PasswordResetService as Reset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rules\Password;

class PasswordResetController extends Controller
{
    public function __construct(private readonly Reset $reset) {}

    /** Pide el código. Siempre responde igual, exista o no el correo. */
    public function forgot(Request $request): JsonResponse
    {
        $data = $request->validate(
            ['email' => ['required', 'email', 'max:255']],
            [
                'email.required' => __('El correo es obligatorio.'),
                'email.email' => __('El correo no tiene un formato válido.'),
            ],
        );

        $this->reset->request($data['email']);

        return response()->json([
            'message' => __('Si el correo está registrado, te enviamos un código.'),
            'retry_after' => Reset::RESEND_SECONDS,
        ]);
    }

    /** Cambia la contraseña con el código y deja la sesión iniciada. */
    public function reset(Request $request): JsonResponse
    {
        $data = $request->validate(
            [
                'email' => ['required', 'email', 'max:255'],
                'code' => ['required', 'digits:6'],
                'password' => ['required', 'string', 'confirmed', Password::min(8)],
            ],
            [
                'email.required' => __('El correo es obligatorio.'),
                'email.email' => __('El correo no tiene un formato válido.'),
                'code.required' => __('El código es obligatorio.'),
                'code.digits' => __('El código debe tener 6 dígitos.'),
                'password.required' => __('La contraseña es obligatoria.'),
                'password.confirmed' => __('Las contraseñas no coinciden.'),
                'password.min' => __('La contraseña debe tener al menos 8 caracteres.'),
            ],
        );

        [$result, $user] = $this->reset->reset($data['email'], $data['code'], $data['password']);

        return match ($result) {
            Reset::OK => response()->json([
                'user' => $user->fresh(),
                'token' => $user->createToken('app')->plainTextToken,
            ]),
            Reset::EXPIRED => response()->json([
                'message' => __('El código venció. Pide uno nuevo.'),
                'code' => 'code_expired',
            ], 422),
            Reset::LOCKED => response()->json([
                'message' => __('Demasiados intentos. Pide un código nuevo.'),
                'code' => 'code_locked',
            ], 422),
            default => response()->json([
                'message' => __('El código es incorrecto.'),
                'code' => 'code_invalid',
            ], 422),
        };
    }
}
