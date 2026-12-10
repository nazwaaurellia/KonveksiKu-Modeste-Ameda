<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Pelanggan melihat notifikasi miliknya. Admin melihat notifikasi admin (user_id kosong).
 */
class NotificationController extends Controller
{
    /** Notifikasi milik pengguna yang sedang login. */
    private function mine(Request $r)
    {
        $q = DB::table('app_notifications');

        return $r->user()->role === 'admin'
            ? $q->whereNull('user_id')
            : $q->where('user_id', $r->user()->id);
    }

    private function unread(Request $r): int
    {
        return $this->mine($r)->whereNull('read_at')->count();
    }

    /** GET /api/notifications : { unread, items } (100 terbaru). */
    public function index(Request $r)
    {
        $items = DB::table('app_notifications')
            ->leftJoin('orders', 'orders.id', '=', 'app_notifications.order_id')
            ->when(
                $r->user()->role === 'admin',
                fn ($q) => $q->whereNull('app_notifications.user_id'),
                fn ($q) => $q->where('app_notifications.user_id', $r->user()->id)
            )
            ->orderByDesc('app_notifications.id')
            ->limit(100)
            ->get([
                'app_notifications.id', 'app_notifications.kind', 'app_notifications.title',
                'app_notifications.body', 'app_notifications.order_id', 'app_notifications.read_at',
                'app_notifications.created_at', 'orders.code as order_code',
            ])
            ->map(fn ($n) => [
                'id'         => (int) $n->id,
                'kind'       => $n->kind,
                'title'      => $n->title,
                'body'       => $n->body,
                'order_id'   => $n->order_id ? (int) $n->order_id : null,
                'order_code' => $n->order_code,
                'read'       => $n->read_at !== null,
                'at'         => Carbon::parse($n->created_at)->toIso8601String(),
            ])
            ->values();

        return [
            'unread' => $this->unread($r),
            'items'  => $items,
        ];
    }

    /** POST /api/notifications/{id}/read : tandai satu notifikasi sudah dibaca. */
    public function read(Request $r, int $id)
    {
        abort_unless($this->mine($r)->where('id', $id)->exists(), 404, 'Notifikasi tidak ditemukan');

        $this->mine($r)->where('id', $id)->whereNull('read_at')->update(['read_at' => now(), 'updated_at' => now()]);

        return ['unread' => $this->unread($r)];
    }

    /** POST /api/notifications/read-all : tandai semua sudah dibaca. */
    public function readAll(Request $r)
    {
        $this->mine($r)->whereNull('read_at')->update(['read_at' => now(), 'updated_at' => now()]);

        return ['unread' => 0];
    }
}
