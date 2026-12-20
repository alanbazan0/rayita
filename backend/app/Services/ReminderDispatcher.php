<?php

namespace App\Services;

use App\Mail\CountdownReminderMail;
use App\Models\Habit;
use App\Models\ReminderLog;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushResult;
use App\Services\Push\PushSender;
use Carbon\CarbonImmutable;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Envía los avisos de las cuentas regresivas. Se ejecuta cada minuto (reminders:send):
 * un aviso toca a la hora local del usuario, "días antes" de la fecha objetivo, y se manda
 * una sola vez por canal gracias a reminder_logs (se reclama antes de enviar).
 */
class ReminderDispatcher
{
    /** Si el servidor estuvo caído, un aviso se sigue enviando hasta estas horas después. */
    public const GRACE_HOURS = 12;

    public function __construct(private readonly PushSender $push) {}

    /** @return array{push: int, email: int} avisos enviados */
    public function run(?CarbonImmutable $now = null): array
    {
        $now ??= CarbonImmutable::now('UTC');
        $sent = ['push' => 0, 'email' => 0];

        Habit::query()->pendingCountdowns()
            ->whereDate('target_date', '>=', $now->subDays(2)->toDateString())
            ->with('user.deviceTokens')
            ->chunkById(200, function ($habits) use ($now, &$sent) {
                foreach ($habits as $habit) {
                    foreach ($this->dueDays($habit, $now) as $days) {
                        $sent['push'] += $this->sendPush($habit, $days);
                        $sent['email'] += $this->sendEmail($habit, $days);
                    }
                }
            });

        return $sent;
    }

    /** @return list<int> días antes cuyo momento de aviso ya llegó y sigue dentro de la ventana */
    public function dueDays(Habit $habit, CarbonImmutable $now): array
    {
        $zone = $this->zone($habit);
        $time = $habit->remind_time ?: '09:00';
        $date = $habit->target_date->toDateString();
        $due = [];

        foreach ($habit->remind_days ?? [] as $days) {
            $at = CarbonImmutable::parse("$date $time", $zone)->subDays((int) $days)->utc();
            if ($now >= $at && $now < $at->addHours(self::GRACE_HOURS)) {
                $due[] = (int) $days;
            }
        }

        return $due;
    }

    private function sendPush(Habit $habit, int $days): int
    {
        $tokens = $habit->user->deviceTokens;
        if ($tokens->isEmpty() || $this->push instanceof NullPushSender || ! $this->claim($habit, $days, 'push')) {
            return 0;
        }

        [$title, $body] = $this->message($habit, $days);
        $delivered = 0;
        $failed = false;
        foreach ($tokens as $device) {
            $result = $this->push->send($device->token, $title, $body, [
                'type' => 'countdown',
                'habit_id' => $habit->id,
            ]);
            if ($result === PushResult::Sent) {
                $delivered++;
            } elseif ($result === PushResult::InvalidToken) {
                $device->delete();
            } else {
                $failed = true;
            }
        }

        // Si ningún teléfono lo recibió por un fallo, se libera para reintentar en el siguiente minuto.
        if ($delivered === 0 && $failed) {
            $this->release($habit, $days, 'push');
        }

        return $delivered > 0 ? 1 : 0;
    }

    private function sendEmail(Habit $habit, int $days): int
    {
        $user = $habit->user;
        if (! $habit->remind_email || ! $user->hasVerifiedEmail() || ! $this->claim($habit, $days, 'email')) {
            return 0;
        }

        [$title, $body] = $this->message($habit, $days);
        try {
            Mail::to($user->email)->locale($this->locale($habit))->send(new CountdownReminderMail($user->name, $title, $body));
        } catch (\Throwable $e) {
            Log::error('No se pudo enviar el aviso por correo: '.$e->getMessage());
            $this->release($habit, $days, 'email');

            return 0;
        }

        return 1;
    }

    /** Título y texto del aviso en el idioma del usuario. @return array{0: string, 1: string} */
    public function message(Habit $habit, int $days): array
    {
        $locale = $this->locale($habit);
        $name = $habit->name;
        $date = $habit->target_date->locale($locale)->translatedFormat($locale === 'en' ? 'F j, Y' : 'j \\d\\e F \\d\\e Y');

        $title = match (true) {
            $days === 0 => __(':name: ¡es hoy!', ['name' => $name], $locale),
            $days === 1 => __(':name: falta 1 día', ['name' => $name], $locale),
            default => __(':name: faltan :count días', ['name' => $name, 'count' => $days], $locale),
        };
        $body = $days === 0
            ? __('Hoy es la fecha límite.', [], $locale)
            : __('Vence el :date.', ['date' => $date], $locale);

        return [$title, $body];
    }

    /** Reserva el aviso; false si otro proceso ya lo envió (o lo está enviando). */
    private function claim(Habit $habit, int $days, string $channel): bool
    {
        try {
            ReminderLog::create([
                'habit_id' => $habit->id,
                'target_date' => $habit->target_date->toDateString(),
                'days_before' => $days,
                'channel' => $channel,
                'sent_at' => now(),
            ]);
        } catch (QueryException) {
            return false;
        }

        return true;
    }

    private function release(Habit $habit, int $days, string $channel): void
    {
        ReminderLog::where([
            'habit_id' => $habit->id,
            'target_date' => $habit->target_date->toDateString(),
            'days_before' => $days,
            'channel' => $channel,
        ])->delete();
    }

    private function zone(Habit $habit): string
    {
        $tz = $habit->user->timezone;

        return $tz && in_array($tz, \DateTimeZone::listIdentifiers(), true) ? $tz : 'UTC';
    }

    private function locale(Habit $habit): string
    {
        return in_array($habit->user->locale, ['es', 'en'], true) ? $habit->user->locale : 'es';
    }
}
