<?php

namespace App\Http\Controllers;

use App\Services\ReportService;

class AdminCustomerController extends Controller
{
    /**
     * GET /api/admin/customers : pelanggan yang punya pesanan, yang terakhir memesan di atas.
     * Pelanggan tanpa akun (dibuat admin di toko) dikelompokkan menurut nama.
     */
    public function customers()
    {
        return ReportService::rows()
            ->groupBy(fn ($o) => $o->user_id ? 'u' . $o->user_id : 'n:' . mb_strtolower((string) $o->customer))
            ->map(function ($g) {
                $f = $g->first();

                return [
                    'id'            => $f->user_id ? (int) $f->user_id : null,
                    'name'          => $f->customer,
                    'phone'         => $f->phone,
                    'walk_in'       => ! $f->user_id,
                    'orders'        => $g->count(),
                    'total'         => (int) $g->sum('total'),
                    'paid'          => (int) $g->sum('paid'),
                    'last_order_at' => $f->created->toIso8601String(),
                ];
            })
            ->values();
    }

    /** GET /api/admin/receivables : pesanan yang sudah bayar sebagian tapi belum lunas. */
    public function receivables()
    {
        $debts = ReportService::rows()->filter(fn ($o) => $o->paid > 0 && $o->remaining > 0);

        return [
            'total' => (int) $debts->sum('remaining'),
            'count' => $debts->count(),
            'items' => $debts->map(fn ($o) => ReportService::ref($o))->values(),
        ];
    }
}
