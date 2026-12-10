<?php

namespace App\Support;

use App\Models\Order;
use Illuminate\Support\Facades\DB;

/**
 * Menulis notifikasi ke tabel app_notifications.
 * kind: ready, photo, chat, stage, dp, warn
 */
class Notify
{
    private static function orderId(Order|int|null $o): ?int
    {
        return $o instanceof Order ? $o->id : $o;
    }

    /** Notifikasi untuk pemilik pesanan (pelanggan). */
    public static function customer(Order $o, string $kind, string $title, string $body): void
    {
        // Pesanan yang dibuat admin di toko tidak punya akun pelanggan.
        // Tanpa pengecekan ini, user_id kosong akan jadi notifikasi milik admin.
        if (! $o->user_id) {
            return;
        }

        self::toUser((int) $o->user_id, $kind, $title, $body, $o);
    }

    /** Notifikasi untuk pengguna tertentu, dengan atau tanpa pesanan terkait. */
    public static function toUser(int $userId, string $kind, string $title, string $body, Order|int|null $o = null): void
    {
        DB::table('app_notifications')->insert([
            'user_id'    => $userId,
            'order_id'   => self::orderId($o),
            'kind'       => $kind,
            'title'      => $title,
            'body'       => $body,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    /** Notifikasi untuk admin (user_id kosong = semua admin). */
    public static function admin(Order|int|null $o, string $kind, string $title, string $body): void
    {
        DB::table('app_notifications')->insert([
            'user_id'    => null,
            'order_id'   => self::orderId($o),
            'kind'       => $kind,
            'title'      => $title,
            'body'       => $body,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }
}
