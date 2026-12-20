<?php

use App\Http\Controllers\AdminStatsController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ConfigController;
use App\Http\Controllers\DeviceController;
use App\Http\Controllers\EmailVerificationController;
use App\Http\Controllers\HabitController;
use App\Http\Controllers\HabitLogController;
use App\Http\Controllers\HabitStatsController;
use App\Http\Controllers\PasswordResetController;
use App\Http\Controllers\PurchaseController;
use App\Http\Controllers\TrackController;
use App\Http\Middleware\EnsureAdminKey;
use App\Http\Middleware\EnsureEmailVerified;
use App\Http\Middleware\EnsureWebAccess;
use Illuminate\Support\Facades\Route;

Route::get('/config', [ConfigController::class, 'show'])->middleware('throttle:60,1');
// Visitas y clics de la página /descargar (anuncios) y panel de estadísticas.
Route::post('/track', [TrackController::class, 'store'])->middleware('throttle:120,1');
Route::get('/admin/stats', [AdminStatsController::class, 'show'])->middleware(['throttle:30,1', EnsureAdminKey::class]);

Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');
Route::post('/google', [AuthController::class, 'google'])->middleware('throttle:10,1');

// Restablecer la contraseña con un código por correo (no requiere sesión).
Route::post('/password/forgot', [PasswordResetController::class, 'forgot'])->middleware('throttle:5,1');
Route::post('/password/reset', [PasswordResetController::class, 'reset'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::delete('/me', [AuthController::class, 'destroy'])->middleware('throttle:5,1');

    // Verificación de correo (permitida aunque el correo aún no esté verificado).
    Route::post('/email/verify', [EmailVerificationController::class, 'verify'])->middleware('throttle:20,1');
    Route::post('/email/resend', [EmailVerificationController::class, 'resend'])->middleware('throttle:6,60');

    // Todo lo demás exige correo verificado.
    Route::middleware(EnsureEmailVerified::class)->group(function () {
        Route::post('/purchases/verify', [PurchaseController::class, 'verify'])->middleware('throttle:10,1');

        // Avisos push de las cuentas regresivas (solo la app móvil los usa).
        Route::put('/device', [DeviceController::class, 'store'])->middleware('throttle:30,1');
        Route::delete('/device', [DeviceController::class, 'destroy'])->middleware('throttle:30,1');

        // La web solo es para quienes quitaron los anuncios (ver EnsureWebAccess).
        Route::middleware(EnsureWebAccess::class)->group(function () {
            Route::apiResource('habits', HabitController::class);
            Route::get('/habits/{habit}/stats', [HabitStatsController::class, 'show']);

            Route::get('/logs', [HabitLogController::class, 'index']);
            Route::put('/habits/{habit}/logs/{date}', [HabitLogController::class, 'upsert'])
                ->where('date', '\d{4}-\d{2}-\d{2}');
            Route::delete('/habits/{habit}/logs/{date}', [HabitLogController::class, 'destroy'])
                ->where('date', '\d{4}-\d{2}-\d{2}');
        });
    });
});
