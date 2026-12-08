<?php

namespace App\Http\Controllers;

use App\Exceptions\GoogleLoginException;
use App\Http\Requests\DeleteAccountRequest;
use App\Http\Requests\GoogleLoginRequest;
use App\Http\Requests\LoginRequest;
use App\Http\Middleware\EnsureWebAccess;
use App\Http\Requests\RegisterRequest;
use App\Models\User;
use App\Services\EmailVerificationService;
use App\Services\GoogleIdTokenVerifier;
use App\Services\InviteCode;
use App\Services\WelcomeMailer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private readonly EmailVerificationService $verification) {}

    public function register(RegisterRequest $request): JsonResponse
    {
        if (EnsureWebAccess::isRestrictedWeb($request)) {
            return EnsureWebAccess::signupBlockedResponse();
        }

        $user = User::create($request->safe()->except(['password_confirmation', 'invite_code']));

        // Si el correo falla, la cuenta queda creada y el usuario puede pedir
        // el código de nuevo desde la app.
        try {
            $this->verification->send($user);
        } catch (\Throwable $e) {
            Log::error('No se pudo enviar el código de verificación: '.$e->getMessage());
        }

        return response()->json([
            'user' => $user,
            'token' => $user->createToken('app')->plainTextToken,
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        if (! Auth::validate($request->only('email', 'password'))) {
            return response()->json(['message' => __('Correo o contraseña incorrectos.')], 422);
        }

        $user = User::where('email', $request->input('email'))->firstOrFail();

        return response()->json([
            'user' => $user,
            'token' => $user->createToken('app')->plainTextToken,
        ]);
    }

    /**
     * Inicia sesión (o crea la cuenta) con un ID token de Google. El correo de Google ya
     * viene verificado, así que no se pide el código por correo. Una cuenta nueva exige el
     * código de invitación si el servidor lo tiene configurado; las existentes, no.
     */
    public function google(GoogleLoginRequest $request, GoogleIdTokenVerifier $verifier): JsonResponse
    {
        try {
            $claims = $verifier->verify($request->validated('id_token'));
        } catch (GoogleLoginException $e) {
            Log::warning('Login con Google rechazado: '.$e->getMessage());

            // Sin configurar es un problema del servidor; un token malo, del cliente.
            if ($verifier->audiences() === []) {
                return response()->json(['message' => __('El inicio de sesión con Google no está disponible.')], 503);
            }
            throw ValidationException::withMessages(['id_token' => [__('No se pudo verificar tu cuenta de Google.')]]);
        }

        $user = User::where('google_id', $claims['sub'])->first()
            ?? User::where('email', $claims['email'])->first();
        $created = false;

        if ($user === null) {
            if (EnsureWebAccess::isRestrictedWeb($request)) {
                return EnsureWebAccess::signupBlockedResponse();
            }

            if (InviteCode::required() && ! InviteCode::accepts($request->input('invite_code'))) {
                throw ValidationException::withMessages([
                    'invite_code' => [$request->filled('invite_code')
                        ? __('El código de invitación no es válido.')
                        : __('El código de invitación es obligatorio.')],
                ]);
            }

            // La contraseña aleatoria nunca se usa: esta cuenta entra con Google.
            $user = new User([
                'name' => $claims['name'] ?: Str::before($claims['email'], '@'),
                'email' => $claims['email'],
                'password' => Str::random(48),
            ]);
            $created = true;
        }

        $wasVerified = $user->email_verified_at !== null;

        $user->forceFill([
            'google_id' => $user->google_id ?: $claims['sub'],
            'email_verified_at' => $user->email_verified_at ?? now(),
            // La foto de Google puede cambiar: se refresca en cada inicio de sesión.
            'avatar_url' => $this->avatarFrom($claims['picture'] ?? null) ?? $user->avatar_url,
        ])->save();

        // Cuenta nueva (o que Google acaba de verificar): bienvenida. Entrar de nuevo no repite el correo.
        if ($created || ! $wasVerified) {
            WelcomeMailer::send($user);
        }

        return response()->json([
            'user' => $user,
            'token' => $user->createToken('app')->plainTextToken,
        ], $created ? 201 : 200);
    }

    /** Solo se acepta una URL https de las fotos de Google; cualquier otra cosa se ignora. */
    private function avatarFrom(?string $url): ?string
    {
        if ($url === null || strlen($url) > 512 || ! str_starts_with($url, 'https://')) {
            return null;
        }
        $host = parse_url($url, PHP_URL_HOST);

        return is_string($host) && str_ends_with($host, '.googleusercontent.com') ? $url : null;
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json(['user' => $request->user()]);
    }

    /**
     * Elimina la cuenta y todo lo suyo (hábitos y marcas caen en cascada) y cierra todas sus
     * sesiones. Exige escribir el correo de la cuenta. Permitido aunque el correo no esté verificado.
     */
    public function destroy(DeleteAccountRequest $request): JsonResponse
    {
        $user = $request->user();

        if (! hash_equals(mb_strtolower($user->email), mb_strtolower(trim($request->validated('email'))))) {
            throw ValidationException::withMessages([
                'email' => [__('El correo no coincide con el de tu cuenta.')],
            ]);
        }

        $id = $user->id;
        DB::transaction(function () use ($user) {
            $user->tokens()->delete();
            $user->delete();
        });

        Log::info('Cuenta eliminada por su titular', ['user_id' => $id]);

        return response()->json(['message' => __('Tu cuenta fue eliminada.')]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => __('Sesión cerrada.')]);
    }
}
