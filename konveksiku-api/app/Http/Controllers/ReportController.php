<?php

namespace App\Http\Controllers;

use App\Services\PriceCalculator;
use App\Services\ReportService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Dashboard dan laporan pemasukan.
 * Pemasukan = jumlah yang sudah dibayar (DP + pelunasan terverifikasi) untuk pesanan
 * yang DIBUAT dalam rentang tanggal, sama seperti perhitungan di aplikasi.
 */
class ReportController extends Controller
{
    private const KIND_LABELS = [
        'jahit'    => 'Jahit baju',
        'bordir'   => 'Bordir',
        'topi'     => 'Topi',
        'dasi'     => 'Dasi',
        'hijab'    => 'Hijab',
        'kaoskaki' => 'Kaos kaki',
    ];

    private const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    private const DAYS = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    private function setting(string $key, $default = null)
    {
        $row = DB::table('settings')->where('key', $key)->first();

        return $row ? json_decode($row->value, true) : $default;
    }

    // ---------- Rentang tanggal ----------

    private function span(string $period, Carbon $today, ?string $from, ?string $to): array
    {
        if ($period === 'week') {
            $start = $today->copy()->startOfWeek(Carbon::MONDAY);

            return [$start, $start->copy()->addDays(6)];
        }
        if ($period === 'year') {
            return [$today->copy()->startOfYear(), $today->copy()->endOfYear()->startOfDay()];
        }
        if ($period === 'custom') {
            return [Carbon::parse($from)->startOfDay(), Carbon::parse($to)->startOfDay()];
        }

        return [$today->copy()->startOfMonth(), $today->copy()->endOfMonth()->startOfDay()];
    }

    private function previous(string $period, Carbon $start, Carbon $end): array
    {
        if ($period === 'week') {
            return [$start->copy()->subDays(7), $end->copy()->subDays(7)];
        }
        if ($period === 'year') {
            $ps = $start->copy()->subYear();

            return [$ps, $ps->copy()->endOfYear()->startOfDay()];
        }
        if ($period === 'custom') {
            $len = (int) $start->diffInDays($end) + 1;
            $pEnd = $start->copy()->subDay();

            return [$pEnd->copy()->subDays($len - 1), $pEnd];
        }

        $ps = $start->copy()->subMonthNoOverflow()->startOfMonth();

        return [$ps, $ps->copy()->endOfMonth()->startOfDay()];
    }

    // ---------- Kelompok (hari / minggu / bulan) ----------

    private function labels(string $period, Carbon $start, Carbon $end): array
    {
        if ($period === 'week') {
            return self::DAYS;
        }
        if ($period === 'year') {
            return self::MONTHS;
        }

        $n = $period === 'custom'
            ? intdiv((int) $start->diffInDays($end), 7) + 1
            : intdiv($end->day - 1, 7) + 1;

        $out = [];
        for ($i = 1; $i <= $n; $i++) {
            $out[] = 'Mgg ' . $i;
        }

        return $out;
    }

    private function bucketIndex(string $period, Carbon $start, Carbon $created, int $n): int
    {
        $day = $created->copy()->startOfDay();

        $i = match ($period) {
            'week'   => (int) $start->diffInDays($day),
            'year'   => $created->month - 1,
            'custom' => intdiv((int) $start->diffInDays($day), 7),
            default  => intdiv($created->day - 1, 7),
        };

        return max(0, min($n - 1, $i));
    }

    /** [total, bagian DP, bagian pelunasan] dari pembayaran yang sudah masuk. */
    private function split(Collection $rows): array
    {
        $total = 0;
        $dp = 0;
        $payoff = 0;
        foreach ($rows as $o) {
            $total += $o->paid;
            $dp += min($o->paid, $o->dp);
            $payoff += max($o->paid - $o->dp, 0);
        }

        return [$total, $dp, $payoff];
    }

    // ---------- GET /api/admin/reports ----------

    public function report(Request $r)
    {
        $data = $r->validate([
            'period' => 'nullable|in:week,month,year,custom',
            'from'   => 'required_if:period,custom|nullable|date_format:Y-m-d',
            'to'     => 'required_if:period,custom|nullable|date_format:Y-m-d|after_or_equal:from',
        ]);

        $period = $data['period'] ?? 'month';
        $today = now()->startOfDay();

        [$start, $end] = $this->span($period, $today, $data['from'] ?? null, $data['to'] ?? null);
        [$pStart, $pEnd] = $this->previous($period, $start, $end);

        $rows = ReportService::rows($start, $end);
        $prevRows = ReportService::rows($pStart, $pEnd);

        [$total, $dp, $payoff] = $this->split($rows);
        $prevTotal = (int) $prevRows->sum('paid');

        $labels = $this->labels($period, $start, $end);
        $n = count($labels);
        $sums = array_fill(0, $n, 0);
        foreach ($rows as $o) {
            $sums[$this->bucketIndex($period, $start, $o->created, $n)] += $o->paid;
        }
        $buckets = [];
        foreach ($labels as $i => $label) {
            $buckets[] = ['label' => $label, 'income' => $sums[$i]];
        }

        $byKind = [];
        foreach ($rows as $o) {
            $k = PriceCalculator::kindOf($o->service, $o->product);
            $byKind[$k] ??= ['kind' => $k, 'label' => self::KIND_LABELS[$k] ?? $k, 'orders' => 0, 'income' => 0];
            $byKind[$k]['orders']++;
            $byKind[$k]['income'] += $o->paid;
        }
        $byKind = collect($byKind)->sortByDesc('income')->values();

        return [
            'period'      => $period,
            'start'       => $start->toDateString(),
            'end'         => $end->toDateString(),
            'prev_start'  => $pStart->toDateString(),
            'prev_end'    => $pEnd->toDateString(),
            'total'       => $total,
            'prev_total'  => $prevTotal,
            'change'      => $prevTotal > 0 ? (int) round(($total - $prevTotal) / $prevTotal * 100) : null,
            'dp'          => $dp,
            'payoff'      => $payoff,
            'order_count' => $rows->count(),
            'buckets'     => $buckets,
            'by_kind'     => $byKind,
        ];
    }

    // ---------- GET /api/admin/dashboard ----------

    public function dashboard()
    {
        $today = now()->startOfDay();
        $start = $today->copy()->startOfMonth();
        $end = $today->copy()->endOfMonth()->startOfDay();
        $pStart = $start->copy()->subMonthNoOverflow()->startOfMonth();
        $pEnd = $pStart->copy()->endOfMonth()->startOfDay();

        $month = ReportService::rows($start, $end);
        $income = (int) $month->sum('paid');
        $prevIncome = (int) ReportService::rows($pStart, $pEnd)->sum('paid');

        $n = intdiv($end->day - 1, 7) + 1;
        $weeks = array_fill(0, $n, 0);
        foreach ($month as $o) {
            $weeks[min($n - 1, intdiv($o->created->day - 1, 7))] += $o->paid;
        }

        $all = ReportService::rows();
        $refs = fn (Collection $c) => $c->map(fn ($o) => ReportService::ref($o))->values();

        $payoffIds = DB::table('payments')
            ->where('type', 'pelunasan')->where('status', 'pending')
            ->pluck('order_id')->all();

        $debts = $all->filter(fn ($o) => $o->paid > 0 && $o->remaining > 0);

        // Pelanggan yang pesan terakhirnya belum dibalas admin
        $lastIds = DB::table('chat_messages')
            ->select('customer_id', DB::raw('MAX(id) as last_id'))
            ->groupBy('customer_id')
            ->pluck('last_id');

        $unanswered = DB::table('chat_messages as m')
            ->join('users as u', 'u.id', '=', 'm.customer_id')
            ->whereIn('m.id', $lastIds)
            ->where('m.from_admin', false)
            ->orderByDesc('m.id')
            ->get(['m.customer_id', 'u.name', 'm.text', 'm.file_name', 'm.created_at'])
            ->map(fn ($m) => [
                'customer_id' => (int) $m->customer_id,
                'name'        => $m->name,
                'preview'     => $m->text ?? $m->file_name ?? 'Berkas',
                'at'          => Carbon::parse($m->created_at)->toIso8601String(),
            ])
            ->values();

        $lowStock = DB::table('stock_items')
            ->whereColumn('qty', '<', 'min')
            ->orderBy('name')
            ->get(['id', 'name', 'qty', 'min', 'unit'])
            ->map(fn ($i) => [
                'id' => (int) $i->id, 'name' => $i->name, 'qty' => (int) $i->qty,
                'min' => (int) $i->min, 'unit' => $i->unit,
            ])
            ->values();

        $pendingDp = $all->where('status', 'menunggu_verifikasi');
        $design = $all->where('status', 'menunggu_desain');
        $ready = $all->where('status', 'selesai');
        $payoff = $all->whereIn('id', $payoffIds);

        return [
            'shop_open'  => ! (bool) ($this->setting('shop', [])['temp_closed'] ?? false),
            'income'     => [
                'month'      => $income,
                'prev_month' => $prevIncome,
                'change'     => $prevIncome > 0 ? (int) round(($income - $prevIncome) / $prevIncome * 100) : null,
                'weeks'      => $weeks,
                'unpaid'     => (int) $debts->sum('remaining'),
            ],
            'counts'     => [
                'active'          => $all->where('status', '!=', 'diambil')->count(),
                'pending_dp'      => $pendingDp->count(),
                'payoff_pending'  => $payoff->count(),
                'design'          => $design->count(),
                'ready'           => $ready->count(),
                'unanswered_chat' => $unanswered->count(),
                'low_stock'       => $lowStock->count(),
            ],
            'pending_dp'     => $refs($pendingDp),
            'payoff_pending' => $refs($payoff),
            'design'         => $refs($design),
            'ready'          => $refs($ready),
            'unanswered'     => $unanswered,
            'low_stock'      => $lowStock,
        ];
    }
}
