<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('habits', function (Blueprint $table) {
            // 'habit' (se marca cada día) o 'countdown' (cuenta regresiva hacia una fecha).
            $table->string('kind', 12)->default('habit');
            $table->date('target_date')->nullable();
            // Días antes de la fecha en que se avisa (0 = el mismo día) y hora local del aviso (HH:MM).
            $table->json('remind_days')->nullable();
            $table->string('remind_time', 5)->nullable();
            $table->boolean('remind_email')->default(false);
            $table->timestamp('completed_at')->nullable();

            $table->index(['kind', 'completed_at', 'target_date']);
        });
    }

    public function down(): void
    {
        Schema::table('habits', function (Blueprint $table) {
            $table->dropIndex(['kind', 'completed_at', 'target_date']);
            $table->dropColumn(['kind', 'target_date', 'remind_days', 'remind_time', 'remind_email', 'completed_at']);
        });
    }
};
