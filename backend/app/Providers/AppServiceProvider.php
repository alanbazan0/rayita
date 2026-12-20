<?php

namespace App\Providers;

use App\Services\Push\FcmPushSender;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushSender;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        // Push con Firebase si hay credenciales; si no, un remitente que no envía nada.
        $this->app->singleton(PushSender::class, fn () => FcmPushSender::fromBase64(config('services.fcm.service_account_b64'))
            ?? new NullPushSender);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
