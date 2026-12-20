<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class HabitFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'name' => fake()->words(2, true),
            'color' => fake()->hexColor(),
            'icon' => null,
        ];
    }

    /** Cuenta regresiva hacia una fecha, con avisos 3 y 0 días antes a las 9:00. */
    public function countdown(string $targetDate = '2026-12-22', array $remindDays = [3, 0]): static
    {
        return $this->state(fn () => [
            'kind' => 'countdown',
            'target_date' => $targetDate,
            'remind_days' => $remindDays,
            'remind_time' => '09:00',
            'remind_email' => false,
        ]);
    }
}
