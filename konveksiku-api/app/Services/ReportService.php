<?php

namespace App\Services;

use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Data pesanan beserta jumlah yang sudah dibayar (pembayaran terverifikasi),
 * dipakai bersama oleh dashboard, laporan, pelanggan, dan piutang.
 */
class ReportService
{
    /**
     * Pesanan yang DIBUAT dalam rentang tanggal (kosong = semua), terbaru di atas.
     * Tiap baris punya: paid, dp, remaining, created (Carbon), customer, phone.
     */
    public static function rows(?Carbon $from = null, ?Carbon $to = null): Collection
    {
        $q = DB::table('orders')
            ->leftJoin('users', 'users.id', '=', 'orders.user_id')
            ->select(
                'orders.id', 'orders.code', 'orders.user_id', 'orders.title', 'orders.product', 'orders.service',
                'orders.qty', 'orders.total', 'orders.status', 'orders.created_at',
                DB::raw('COALESCE(users.name, orders.customer_name) as customer'),
                'users.phone as phone'
            );

        if ($from) {
            $q->where('orders.created_at', '>=', $from->copy()->startOfDay());
        }
        if ($to) {
            $q->where('orders.created_at', '<=', $to->copy()->endOfDay());
        }

        $rows = $q->orderByDesc('orders.id')->get();

        $paid = DB::table('payments')
            ->where('status', 'verified')
            ->whereIn('order_id', $rows->pluck('id'))
            ->selectRaw('order_id, SUM(amount) as s')
            ->groupBy('order_id')
            ->pluck('s', 'order_id');

        return $rows->map(function ($o) use ($paid) {
            $o->id = (int) $o->id;
            $o->total = (int) $o->total;
            $o->qty = (int) $o->qty;
            $o->paid = (int) $paid->get($o->id, 0);
            $o->dp = intdiv($o->total, 2);
            $o->remaining = $o->total - $o->paid;
            $o->created = Carbon::parse($o->created_at);

            return $o;
        });
    }

    /** Ringkasan satu pesanan untuk daftar di dashboard, piutang, dan lainnya. */
    public static function ref(object $o): array
    {
        return [
            'id'         => $o->id,
            'code'       => $o->code,
            'title'      => $o->title,
            'customer'   => $o->customer,
            'qty'        => $o->qty,
            'total'      => $o->total,
            'paid'       => $o->paid,
            'remaining'  => $o->remaining,
            'created_at' => $o->created->toIso8601String(),
        ];
    }
}
