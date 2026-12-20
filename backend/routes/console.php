<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Avisos de las cuentas regresivas: se revisa cada minuto (requiere el cron de schedule:run).
Schedule::command('reminders:send')->everyMinute()->withoutOverlapping(5);
