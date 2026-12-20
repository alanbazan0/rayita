<?php

namespace App\Http\Requests;

use App\Models\Habit;
use App\Services\StreakCalculator;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class HabitRequest extends FormRequest
{
    public function rules(): array
    {
        // En PUT/PATCH los campos son opcionales; en POST el nombre es obligatorio.
        $required = $this->isMethod('POST') ? 'required' : 'sometimes';

        return [
            'name' => [$required, 'string', 'max:100'],
            'color' => ['nullable', 'string', 'regex:/^#[0-9A-Fa-f]{6}$/'],
            'icon' => ['nullable', 'string', 'max:50'],
            'active_days' => ['nullable', 'array', 'min:1'],
            'active_days.*' => ['integer', 'between:1,7', 'distinct'],
            // Día local del cliente (AAAA-MM-DD); evita errores por la zona horaria del servidor.
            'today' => ['sometimes', 'date_format:Y-m-d'],
            'goal_days' => ['nullable', 'integer', 'min:1', 'max:3650'],
            'goal_start' => ['nullable', 'date_format:Y-m-d'],
            'goal_end' => ['nullable', 'date_format:Y-m-d'],
            'goal_on_fail' => ['nullable', 'in:reset,accumulate'],
            // Cuenta regresiva: fecha objetivo, avisos (días antes), hora local y correo opcional.
            'kind' => ['sometimes', 'in:habit,countdown'],
            'target_date' => [$this->isCountdown() && $this->isMethod('POST') ? 'required' : 'sometimes', 'nullable', 'date_format:Y-m-d'],
            'remind_days' => ['sometimes', 'array', 'max:10'],
            'remind_days.*' => ['integer', 'between:0,365', 'distinct'],
            'remind_time' => ['sometimes', 'regex:/^([01]\d|2[0-3]):[0-5]\d$/'],
            'remind_email' => ['sometimes', 'boolean'],
            'done' => ['sometimes', 'boolean'],
            // Datos del dispositivo: no son del hábito, se guardan en el usuario.
            'timezone' => ['sometimes', 'timezone:all'],
            'locale' => ['sometimes', 'in:es,en'],
        ];
    }

    /** Si la petición es de una cuenta regresiva (la enviada o la del hábito que se edita). */
    public function isCountdown(): bool
    {
        if ($this->has('kind')) {
            return $this->input('kind') === Habit::KIND_COUNTDOWN;
        }

        $habit = $this->route('habit');

        return $habit instanceof Habit && $habit->isCountdown();
    }

    public function after(): array
    {
        return [function (Validator $validator) {
            $this->validateCountdown($validator);
            if ($this->isCountdown()) {
                return;
            }

            $start = $this->input('goal_start');
            $end = $this->input('goal_end');
            if (! $end || $validator->errors()->hasAny(['goal_start', 'goal_end', 'active_days', 'active_days.*'])) {
                return;
            }
            $start ??= $this->today();

            if ($end < $start) {
                $validator->errors()->add('goal_end', __('La fecha final debe ser igual o posterior a la inicial.'));
            } elseif (CarbonImmutable::parse($start)->diffInDays(CarbonImmutable::parse($end)) >= 3650) {
                $validator->errors()->add('goal_end', __('La meta no puede superar 3650 días.'));
            } elseif ($this->countActiveDays($start, $end) === 0) {
                $validator->errors()->add('goal_end', __('El rango no incluye ningún día activo del hábito.'));
            }
        }];
    }

    private function validateCountdown(Validator $validator): void
    {
        $habit = $this->route('habit');

        if ($habit instanceof Habit && $this->has('kind') && $this->input('kind') !== ($habit->kind ?? Habit::KIND_HABIT)) {
            $validator->errors()->add('kind', __('No se puede cambiar el tipo de un hábito ya creado.'));
        }

        if (! $this->isCountdown() || $validator->errors()->hasAny(['target_date', 'remind_days', 'remind_days.*'])) {
            return;
        }

        if ($this->hasAny(['goal_days', 'goal_start', 'goal_end', 'goal_on_fail', 'active_days'])) {
            $validator->errors()->add('kind', __('Una cuenta regresiva no usa metas ni días activos.'));
        }

        $target = $this->input('target_date');
        $unchanged = $habit instanceof Habit && $target === $habit->target_date?->toDateString();
        if ($target !== null && ! $unchanged && $target < $this->today()) {
            $validator->errors()->add('target_date', __('La fecha objetivo debe ser hoy o posterior.'));
        }
    }

    /** Días activos efectivos: los enviados, o los del hábito que se edita. @return list<int> */
    private function effectiveActiveDays(): array
    {
        if ($this->has('active_days')) {
            $days = array_values(array_unique(array_map('intval', (array) $this->input('active_days'))));

            return $days === [] ? StreakCalculator::ALL_DAYS : $days;
        }

        $habit = $this->route('habit');

        return $habit instanceof Habit ? $habit->activeDays() : StreakCalculator::ALL_DAYS;
    }

    /** Hoy según el cliente (o el servidor si no lo manda). */
    private function today(): string
    {
        return (string) ($this->input('today') ?: now()->toDateString());
    }

    /** Primer día de la racha actual del hábito que se edita, o hoy si no hay racha. */
    private function streakStartOrToday(mixed $habit): string
    {
        $today = $this->today();
        if (! $habit instanceof Habit) {
            return $today;
        }

        $dates = $habit->logs()->done()->get()->map(fn ($log) => $log->date->toDateString());
        $activeDays = $this->effectiveActiveDays();

        return app(StreakCalculator::class)
            ->currentStreakStart($dates, CarbonImmutable::parse($today), $activeDays) ?? $today;
    }

    /** Cuántos días activos hay entre dos fechas (inclusive). */
    private function countActiveDays(string $start, string $end): int
    {
        $active = $this->effectiveActiveDays();
        $count = 0;
        for ($d = CarbonImmutable::parse($start); $d->toDateString() <= $end; $d = $d->addDay()) {
            if (in_array($d->dayOfWeekIso, $active, true)) {
                $count++;
            }
        }

        return $count;
    }

    /**
     * Datos del hábito normalizados: con fecha final los días de la meta se
     * calculan del rango (solo días activos); sin días ni fecha final la meta
     * se elimina; con los 7 días activos se guarda null.
     *
     * @return array<string, mixed>
     */
    public function habitData(): array
    {
        $data = $this->validated();
        // 'today' solo sirve para calcular fechas; 'timezone'/'locale' son del usuario, 'done' es una acción.
        unset($data['today'], $data['timezone'], $data['locale']);

        if ($this->isCountdown()) {
            return $this->countdownData($data);
        }
        unset($data['done']);

        if (array_key_exists('active_days', $data)) {
            $days = array_values(array_unique(array_map('intval', $data['active_days'] ?? [])));
            sort($days);
            $data['active_days'] = ($days === [] || count($days) === 7) ? null : $days;
        }

        $goalKeys = ['goal_days', 'goal_start', 'goal_end', 'goal_on_fail'];
        $habit = $this->route('habit');
        $existingEnd = $habit instanceof Habit ? $habit->goal_end?->toDateString() : null;

        if (! $this->hasAny($goalKeys)) {
            // Cambiar los días activos recalcula la meta por fechas ya guardada.
            if ($existingEnd !== null && array_key_exists('active_days', $data)) {
                $data['goal_days'] = $this->countActiveDays($habit->goal_start->toDateString(), $existingEnd);
            }

            return $data;
        }

        $start = $data['goal_start'] ?? null;
        $end = $data['goal_end'] ?? null;
        $days = $data['goal_days'] ?? null;

        if ($end === null && $days === null) {
            return [...$data, 'goal_days' => null, 'goal_start' => null, 'goal_end' => null, 'goal_on_fail' => null];
        }

        // Sin inicio explícito: una meta por días empieza donde empieza la racha actual (para que
        // los días ya cumplidos cuenten); si no hay racha, o es un rango de fechas, empieza hoy.
        $start ??= $end === null ? $this->streakStartOrToday($habit) : $this->today();
        if ($end !== null) {
            $days = $this->countActiveDays($start, $end);
        }

        return [
            ...$data,
            'goal_days' => (int) $days,
            'goal_start' => $start,
            'goal_end' => $end,
            'goal_on_fail' => $data['goal_on_fail'] ?? 'reset',
        ];
    }

    /**
     * Datos de una cuenta regresiva: sin metas ni días activos; con avisos por defecto
     * (un día antes y el mismo día, a las 9:00) y 'done' convertido en completed_at.
     *
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    private function countdownData(array $data): array
    {
        $creating = $this->isMethod('POST');
        $out = array_intersect_key($data, array_flip(['name', 'color', 'icon', 'kind', 'target_date', 'remind_days', 'remind_time', 'remind_email']));

        if (array_key_exists('remind_days', $out)) {
            $days = array_values(array_unique(array_map('intval', $out['remind_days'] ?? [])));
            rsort($days);
            $out['remind_days'] = $days;
        }

        if ($creating) {
            $out += ['kind' => Habit::KIND_COUNTDOWN, 'remind_days' => [1, 0], 'remind_time' => '09:00', 'remind_email' => false];
        }

        if (array_key_exists('done', $data)) {
            $out['completed_at'] = $data['done'] ? now() : null;
        }

        return $out;
    }

    public function messages(): array
    {
        return [
            'name.required' => __('El nombre del hábito es obligatorio.'),
            'name.max' => __('El nombre no puede superar 100 caracteres.'),
            'color.regex' => __('El color debe tener formato hexadecimal, por ejemplo #4F46E5.'),
            'goal_days.integer' => __('La meta debe ser un número de días.'),
            'goal_days.min' => __('La meta debe ser de al menos 1 día.'),
            'goal_days.max' => __('La meta no puede superar 3650 días.'),
            'goal_start.date_format' => __('La fecha inicial debe tener formato AAAA-MM-DD.'),
            'goal_end.date_format' => __('La fecha final debe tener formato AAAA-MM-DD.'),
            'goal_on_fail.in' => __('Si fallas un día, la meta puede reiniciar o acumular.'),
            'active_days.array' => __('Los días activos deben ser una lista.'),
            'active_days.min' => __('Elige al menos un día de la semana.'),
            'active_days.*.between' => __('Los días activos deben ir del 1 (lunes) al 7 (domingo).'),
            'active_days.*.integer' => __('Los días activos deben ir del 1 (lunes) al 7 (domingo).'),
            'active_days.*.distinct' => __('Los días activos no pueden repetirse.'),
            'icon.max' => __('El ícono no puede superar 50 caracteres.'),
            'target_date.required' => __('La fecha objetivo es obligatoria.'),
            'target_date.date_format' => __('La fecha objetivo debe tener formato AAAA-MM-DD.'),
            'remind_days.max' => __('Puedes programar hasta 10 avisos.'),
            'remind_days.*.between' => __('Los avisos deben ir de 0 a 365 días antes.'),
            'remind_days.*.integer' => __('Los avisos deben ir de 0 a 365 días antes.'),
            'remind_days.*.distinct' => __('Los avisos no pueden repetirse.'),
            'remind_time.regex' => __('La hora del aviso debe tener formato HH:MM.'),
            'timezone.timezone' => __('La zona horaria no es válida.'),
        ];
    }
}
