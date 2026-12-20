<?php

namespace Tests\Feature;

use App\Models\Habit;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CountdownTest extends TestCase
{
    use RefreshDatabase;

    private function payload(array $extra = []): array
    {
        return ['name' => 'Cancelar Netflix', 'kind' => 'countdown', 'target_date' => '2026-12-22', 'today' => '2026-12-12', ...$extra];
    }

    public function test_crear_cuenta_regresiva_con_valores_por_defecto(): void
    {
        Sanctum::actingAs($user = User::factory()->create());

        $this->postJson('/api/habits', $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.kind', 'countdown')
            ->assertJsonPath('data.target_date', '2026-12-22')
            ->assertJsonPath('data.remind_days', [1, 0])
            ->assertJsonPath('data.remind_time', '09:00')
            ->assertJsonPath('data.remind_email', false)
            ->assertJsonPath('data.completed_at', null);

        $this->assertDatabaseHas('habits', ['user_id' => $user->id, 'kind' => 'countdown', 'name' => 'Cancelar Netflix']);
    }

    public function test_avisos_personalizados_se_ordenan_y_sin_repetidos(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/habits', $this->payload(['remind_days' => [1, 7, 0, 3], 'remind_time' => '18:30', 'remind_email' => true]))
            ->assertCreated()
            ->assertJsonPath('data.remind_days', [7, 3, 1, 0])
            ->assertJsonPath('data.remind_time', '18:30')
            ->assertJsonPath('data.remind_email', true);
    }

    public function test_la_fecha_objetivo_es_obligatoria(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/habits', ['name' => 'X', 'kind' => 'countdown'])
            ->assertUnprocessable()->assertJsonValidationErrors('target_date');
    }

    public function test_la_fecha_no_puede_ser_pasada(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/habits', $this->payload(['target_date' => '2026-12-11']))
            ->assertUnprocessable()->assertJsonValidationErrors('target_date');
        // Hoy sí vale.
        $this->postJson('/api/habits', $this->payload(['target_date' => '2026-12-12']))->assertCreated();
    }

    #[DataProvider('invalidos')]
    public function test_validaciones_de_avisos(array $extra, string $campo): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/habits', $this->payload($extra))->assertUnprocessable()->assertJsonValidationErrors($campo);
    }

    /** @return array<string, array{0: array<string, mixed>, 1: string}> */
    public static function invalidos(): array
    {
        return [
            'días negativos' => [['remind_days' => [-1]], 'remind_days.0'],
            'más de 365' => [['remind_days' => [366]], 'remind_days.0'],
            'repetidos' => [['remind_days' => [3, 3]], 'remind_days.1'],
            'más de 10' => [['remind_days' => range(0, 10)], 'remind_days'],
            'hora inválida' => [['remind_time' => '25:00'], 'remind_time'],
            'zona inválida' => [['timezone' => 'Marte/Olympus'], 'timezone'],
            'con meta' => [['goal_days' => 5], 'kind'],
            'con días activos' => [['active_days' => [1, 2]], 'kind'],
        ];
    }

    public function test_guarda_zona_horaria_e_idioma_del_usuario(): void
    {
        Sanctum::actingAs($user = User::factory()->create());

        $this->postJson('/api/habits', $this->payload(['timezone' => 'America/Mexico_City', 'locale' => 'en']))->assertCreated();

        $this->assertSame('America/Mexico_City', $user->fresh()->timezone);
        $this->assertSame('en', $user->fresh()->locale);
        $this->assertDatabaseMissing('habits', ['name' => 'Cancelar Netflix', 'kind' => 'habit']);
    }

    public function test_marcar_como_hecha_y_reabrir(): void
    {
        Sanctum::actingAs($user = User::factory()->create());
        $habit = Habit::factory()->countdown()->for($user)->create();

        $this->putJson("/api/habits/{$habit->id}", ['done' => true])
            ->assertOk()->assertJsonPath('data.completed_at', fn ($v) => $v !== null);
        $this->putJson("/api/habits/{$habit->id}", ['done' => false])
            ->assertOk()->assertJsonPath('data.completed_at', null);
    }

    public function test_posponer_cambia_la_fecha_y_se_permite_editar_una_vencida_sin_tocar_la_fecha(): void
    {
        Sanctum::actingAs($user = User::factory()->create());
        $habit = Habit::factory()->countdown('2026-12-10')->for($user)->create();

        // Renombrar una cuenta vencida reenviando su misma fecha no falla.
        $this->putJson("/api/habits/{$habit->id}", ['name' => 'Otro', 'target_date' => '2026-12-10', 'today' => '2026-12-12'])->assertOk();
        // Posponer a una fecha futura sí.
        $this->putJson("/api/habits/{$habit->id}", ['target_date' => '2027-01-09', 'today' => '2026-12-12'])
            ->assertOk()->assertJsonPath('data.target_date', '2027-01-09');
        // Pero no a una fecha pasada distinta.
        $this->putJson("/api/habits/{$habit->id}", ['target_date' => '2026-12-01', 'today' => '2026-12-12'])->assertUnprocessable();
    }

    public function test_no_se_puede_cambiar_el_tipo(): void
    {
        Sanctum::actingAs($user = User::factory()->create());
        $habit = Habit::factory()->countdown()->for($user)->create();

        $this->putJson("/api/habits/{$habit->id}", ['kind' => 'habit'])->assertUnprocessable()->assertJsonValidationErrors('kind');
    }

    public function test_una_cuenta_regresiva_no_se_marca_por_dia_ni_tiene_rachas(): void
    {
        Sanctum::actingAs($user = User::factory()->create());
        $habit = Habit::factory()->countdown()->for($user)->create();

        $this->putJson("/api/habits/{$habit->id}/logs/2026-12-12", ['status' => 'done'])->assertUnprocessable();
        $this->getJson("/api/habits/{$habit->id}/stats")->assertUnprocessable();
    }

    public function test_un_habito_normal_no_cambia(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/habits', ['name' => 'Leer'])
            ->assertCreated()
            ->assertJsonPath('data.kind', 'habit')
            ->assertJsonPath('data.target_date', null)
            ->assertJsonMissingPath('data.remind_days');
    }

    public function test_una_cuenta_regresiva_ajena_responde_404(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $ajena = Habit::factory()->countdown()->create();

        $this->putJson("/api/habits/{$ajena->id}", ['done' => true])->assertNotFound();
    }
}
