<?php

namespace App\Services;

use App\Models\Order;
use App\Support\Notify;
use Illuminate\Support\Facades\DB;

/**
 * Semua perubahan stok lewat sini, dan selalu dicatat di stock_moves.
 */
class StockService
{
    private static function log(int $itemId, string $kind, int $delta, int $after, string $reason, ?int $orderId = null, ?string $note = null): void
    {
        DB::table('stock_moves')->insert([
            'stock_item_id' => $itemId,
            'kind'          => $kind,
            'delta'         => $delta,
            'after'         => $after,
            'reason'        => $reason,
            'note'          => $note,
            'order_id'      => $orderId,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);
    }

    /** Peringatan hanya muncul saat stok BARU melewati batas minimum. */
    private static function alert(object $item, int $newQty): void
    {
        $wasLow = (int) $item->qty < (int) $item->min;
        $nowLow = $newQty < (int) $item->min;

        if ($item->notify && $nowLow && ! $wasLow) {
            $empty = $newQty <= 0 && (int) $item->min > 0;
            Notify::admin(
                null,
                'warn',
                $empty ? 'Stok habis' : 'Stok menipis',
                $empty ? $item->name . ' habis.' : $item->name . ' tersisa ' . $newQty . ' ' . $item->unit . '.'
            );
        }
    }

    private static function lock(int $itemId): ?object
    {
        return DB::table('stock_items')->where('id', $itemId)->lockForUpdate()->first();
    }

    /** Stok masuk. */
    public static function stockIn(int $itemId, int $n, string $reason): void
    {
        if ($n <= 0) {
            return;
        }

        DB::transaction(function () use ($itemId, $n, $reason) {
            $item = self::lock($itemId);
            if (! $item) {
                return;
            }

            $new = (int) $item->qty + $n;
            DB::table('stock_items')->where('id', $itemId)->update(['qty' => $new, 'updated_at' => now()]);
            self::log($itemId, 'Stok masuk', $n, $new, $reason);
        });
    }

    /** Stok keluar. Stok tidak pernah jadi minus. Mengembalikan jumlah yang benar-benar keluar. */
    public static function out(int $itemId, int $n, string $reason, ?int $orderId = null, ?string $note = null): int
    {
        if ($n <= 0) {
            return 0;
        }

        return DB::transaction(function () use ($itemId, $n, $reason, $orderId, $note) {
            $item = self::lock($itemId);
            if (! $item) {
                return 0;
            }

            $used = min($n, max(0, (int) $item->qty));
            if ($used <= 0) {
                return 0;
            }

            $new = (int) $item->qty - $used;
            DB::table('stock_items')->where('id', $itemId)->update(['qty' => $new, 'updated_at' => now()]);
            self::log($itemId, 'Stok keluar', -$used, $new, $reason, $orderId, $note);
            self::alert($item, $new);

            return $used;
        });
    }

    /** Koreksi: samakan stok dengan hasil hitung fisik. */
    public static function correct(int $itemId, int $newQty, string $reason): void
    {
        DB::transaction(function () use ($itemId, $newQty, $reason) {
            $item = self::lock($itemId);
            if (! $item) {
                return;
            }

            $delta = $newQty - (int) $item->qty;
            if ($delta === 0) {
                return;
            }

            $new = max(0, $newQty);
            DB::table('stock_items')->where('id', $itemId)->update(['qty' => $new, 'updated_at' => now()]);
            self::log($itemId, 'Koreksi', $delta, $new, $reason);
            self::alert($item, $new);
        });
    }

    /** Pastikan setiap kain di daftar harga punya baris stok (meniru ensureFabricStock di aplikasi). */
    public static function ensureFabricStock(): void
    {
        $have = DB::table('stock_items')->where('cat', 'Kain')->pluck('name')
            ->map(fn ($n) => mb_strtolower($n));

        foreach (DB::table('fabrics')->orderBy('name')->pluck('name') as $f) {
            $lf = mb_strtolower($f);

            $exists = $have->contains(fn ($n) => $n === $lf || str_starts_with($n, $lf . ' '));
            if ($exists) {
                continue;
            }

            DB::table('stock_items')->insert([
                'name' => $f, 'cat' => 'Kain', 'unit' => 'm', 'qty' => 0, 'min' => 0,
                'notify' => true, 'created_at' => now(), 'updated_at' => now(),
            ]);
            $have->push($lf);
        }
    }

    /**
     * Kain: jumlah meter pesanan dibagi rata ke stok kain yang cocok (bahan dan warna).
     * Benang (Bordir saja): 1 cone per 60 pcs. Hanya berjalan sekali per pesanan.
     */
    public static function consume(Order $o): void
    {
        if ($o->stock_used) {
            return;
        }

        $o->update(['stock_used' => true]);

        $why = 'Dipakai pesanan';
        $kind = PriceCalculator::kindOf($o->service, $o->product);

        if ($kind !== 'bordir' && $o->items()->count() > 0) {
            $meters = 0.0;
            foreach ($o->items as $i) {
                $meters += $i->qty * (float) $i->meters;
            }

            $cols = [];
            foreach (explode(',', (string) $o->colors) as $c) {
                $c = mb_strtolower(trim($c));
                if ($c !== '') {
                    $cols[] = $c;
                }
            }

            $fabric = mb_strtolower((string) $o->fabric);

            $items = DB::table('stock_items')->where('cat', 'Kain')->get()->filter(function ($e) use ($fabric, $cols) {
                $name = mb_strtolower($e->name);
                if (! str_contains($name, $fabric)) {
                    return false;
                }
                if (empty($cols)) {
                    return true;
                }
                foreach ($cols as $c) {
                    if (str_contains($name, $c)) {
                        return true;
                    }
                }

                return false;
            })->values();

            if ($items->count() > 0) {
                $per = (int) ceil($meters / $items->count());
                foreach ($items as $i) {
                    self::out((int) $i->id, $per, $why, (int) $o->id);
                }
            }
        }

        if ($kind === 'bordir' && ! empty($o->threads)) {
            $cones = min(999, max(1, (int) ceil($o->qty / 60)));

            foreach (explode(',', (string) $o->threads) as $c) {
                $c = mb_strtolower(trim($c));
                if ($c === '') {
                    continue;
                }

                $rows = DB::table('stock_items')->where('cat', 'Benang bordir')->get()
                    ->filter(fn ($e) => mb_strtolower($e->name) === 'benang ' . $c);

                foreach ($rows as $row) {
                    self::out((int) $row->id, $cones, $why, (int) $o->id);
                }
            }
        }
    }
}
