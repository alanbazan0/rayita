<?php

namespace App\Http\Controllers;

use App\Models\LandingEvent;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

/** Estadísticas para el panel /admin (ver EnsureAdminKey). Solo lectura. */
class AdminStatsController extends Controller
{
    private const DAYS = 30;

    public function show(): JsonResponse
    {
        $from = now()->subDays(self::DAYS - 1)->startOfDay();
        $since7 = now()->subDays(6)->startOfDay();
        $product = config('services.google_play.remove_ads_product');

        $verified = User::whereNotNull('email_verified_at')->count();
        $paid = DB::table('purchases')->where('product_id', $product)->distinct()->count('user_id');

        return response()->json([
            'generated_at' => now()->toIso8601String(),
            'users' => [
                'total' => User::count(),
                'verified' => $verified,
                'google' => User::whereNotNull('google_id')->count(),
                'new_7d' => User::where('created_at', '>=', $since7)->count(),
                'new_30d' => User::where('created_at', '>=', $from)->count(),
                'active_7d' => $this->activeUsers($since7),
                'active_30d' => $this->activeUsers($from),
                'ads_removed' => $paid,
                'purchase_rate' => $verified > 0 ? round($paid / $verified * 100, 1) : 0,
                'daily_signups' => $this->daily(DB::table('users')->where('created_at', '>=', $from), $from),
            ],
            'activity' => [
                'habits' => DB::table('habits')->count(),
                'logs' => DB::table('habit_logs')->count(),
                'daily_logs' => $this->daily(DB::table('habit_logs')->where('created_at', '>=', $from), $from),
            ],
            'landing' => $this->landing($from, $since7),
        ]);
    }

    /** Usuarios distintos que marcaron algún hábito desde la fecha dada. */
    private function activeUsers($since): int
    {
        return DB::table('habit_logs')
            ->join('habits', 'habits.id', '=', 'habit_logs.habit_id')
            ->where('habit_logs.created_at', '>=', $since)
            ->distinct()
            ->count('habits.user_id');
    }

    /** @return array<string, mixed> */
    private function landing($from, $since7): array
    {
        $humans = fn () => LandingEvent::where('is_bot', false);
        $count = fn (string $event, $since = null) => $humans()->where('event', $event)
            ->when($since, fn ($q) => $q->where('created_at', '>=', $since))->count();

        $visits30 = $count('visit', $from);
        $clicks30 = $count('click', $from);

        $series = fn (string $event) => $this->daily(
            DB::table('landing_events')->where('is_bot', false)->where('event', $event)->where('created_at', '>=', $from),
            $from,
        );

        $sources = DB::table('landing_events')
            ->where('is_bot', false)->where('created_at', '>=', $from)
            ->selectRaw("COALESCE(utm_source, referrer_host, 'directo') as source, COALESCE(utm_medium, '-') as medium, COALESCE(utm_campaign, '-') as campaign, SUM(CASE WHEN event = 'visit' THEN 1 ELSE 0 END) as visits, SUM(CASE WHEN event = 'click' THEN 1 ELSE 0 END) as clicks")
            ->groupBy('source', 'medium', 'campaign')
            ->orderByDesc('visits')
            ->limit(10)
            ->get()
            ->map(fn ($r) => [
                'source' => $r->source,
                'medium' => $r->medium,
                'campaign' => $r->campaign,
                'visits' => (int) $r->visits,
                'clicks' => (int) $r->clicks,
                'click_rate' => $r->visits > 0 ? round($r->clicks / $r->visits * 100, 1) : 0,
            ])
            ->all();

        return [
            'visits_total' => $count('visit'),
            'visits_7d' => $count('visit', $since7),
            'visits_30d' => $visits30,
            'unique_30d' => $humans()->where('event', 'visit')->where('created_at', '>=', $from)->distinct()->count('visitor_hash'),
            'clicks_total' => $count('click'),
            'clicks_7d' => $count('click', $since7),
            'clicks_30d' => $clicks30,
            'click_rate' => $visits30 > 0 ? round($clicks30 / $visits30 * 100, 1) : 0,
            'bots_30d' => LandingEvent::where('is_bot', true)->where('created_at', '>=', $from)->count(),
            'daily_visits' => $series('visit'),
            'daily_clicks' => $series('click'),
            'sources' => $sources,
        ];
    }

    /**
     * Cuenta filas por día de los últimos 30 días, con ceros en los días vacíos.
     *
     * @return list<array{date: string, n: int}>
     */
    private function daily($query, $from): array
    {
        $rows = $query->selectRaw('DATE(created_at) as d, COUNT(*) as n')
            ->groupBy('d')->pluck('n', 'd');

        $out = [];
        for ($i = 0; $i < self::DAYS; $i++) {
            $date = $from->copy()->addDays($i)->toDateString();
            $out[] = ['date' => $date, 'n' => (int) ($rows[$date] ?? 0)];
        }

        return $out;
    }
}
