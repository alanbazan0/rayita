<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('landing_events', function (Blueprint $table) {
            $table->id();
            // visit = abrió la página; click = tocó el botón de Google Play.
            $table->string('event', 10);
            $table->string('page', 60)->default('descargar');
            $table->string('utm_source', 60)->nullable();
            $table->string('utm_medium', 60)->nullable();
            $table->string('utm_campaign', 60)->nullable();
            $table->string('referrer_host', 100)->nullable();
            // Hash que cambia cada día: sirve para contar visitantes únicos sin guardar la IP.
            $table->string('visitor_hash', 64);
            $table->boolean('is_bot')->default(false);
            $table->timestamp('created_at')->useCurrent();

            $table->index(['event', 'is_bot', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('landing_events');
    }
};
