<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** Una visita o un clic en la página /descargar (ver TrackController). */
class LandingEvent extends Model
{
    public $timestamps = false;

    protected $guarded = [];

    protected function casts(): array
    {
        return ['is_bot' => 'boolean', 'created_at' => 'datetime'];
    }
}
