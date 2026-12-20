<?php

namespace App\Http\Resources;

use App\Models\Habit;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Habit */
class HabitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'color' => $this->color,
            'icon' => $this->icon,
            'active_days' => $this->activeDays(),
            'goal_days' => $this->goal_days,
            'goal_start' => $this->goal_start?->toDateString(),
            'goal_end' => $this->goal_end?->toDateString(),
            'goal_on_fail' => $this->goal_days ? ($this->goal_on_fail ?? 'reset') : null,
            'kind' => $this->kind ?? 'habit',
            'target_date' => $this->target_date?->toDateString(),
            'remind_days' => $this->when($this->isCountdown(), fn () => $this->remind_days ?? []),
            'remind_time' => $this->when($this->isCountdown(), fn () => $this->remind_time ?? '09:00'),
            'remind_email' => $this->when($this->isCountdown(), fn () => (bool) $this->remind_email),
            'completed_at' => $this->completed_at,
            'created_at' => $this->created_at,
        ];
    }
}
