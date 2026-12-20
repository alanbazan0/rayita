<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reminder_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('habit_id')->constrained()->cascadeOnDelete();
            // La fecha va en la llave: si se pospone la cuenta regresiva, los avisos se vuelven a armar.
            $table->date('target_date');
            $table->unsignedSmallInteger('days_before');
            $table->string('channel', 8); // push | email
            $table->timestamp('sent_at');

            $table->unique(['habit_id', 'target_date', 'days_before', 'channel']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reminder_logs');
    }
};
