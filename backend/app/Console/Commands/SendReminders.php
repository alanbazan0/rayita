<?php

namespace App\Console\Commands;

use App\Services\ReminderDispatcher;
use Illuminate\Console\Command;

class SendReminders extends Command
{
    protected $signature = 'reminders:send';

    protected $description = 'Envía los avisos (push y correo) de las cuentas regresivas que ya tocan';

    public function handle(ReminderDispatcher $dispatcher): int
    {
        $sent = $dispatcher->run();
        $this->info("Avisos enviados: {$sent['push']} push, {$sent['email']} correo.");

        return self::SUCCESS;
    }
}
