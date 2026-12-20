<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['habit_id', 'target_date', 'days_before', 'channel', 'sent_at'])]
class ReminderLog extends Model
{
    public $timestamps = false;

    protected function casts(): array
    {
        return ['target_date' => 'date:Y-m-d', 'days_before' => 'integer', 'sent_at' => 'datetime'];
    }
}
