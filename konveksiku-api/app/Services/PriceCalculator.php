<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;

/**
 * Menghitung harga pesanan di server, meniru OrderDraft di aplikasi Flutter.
 * Aplikasi hanya mengirim pilihan; angkanya selalu dihitung di sini.
 */
class PriceCalculator
{
    /** Jenis pesanan: bordir, topi, dasi, hijab, kaoskaki, atau jahit. */
    public static function kindOf(string $service, string $product): string
    {
        if ($service !== 'Jahit Baju') {
            return 'bordir';
        }

        $map = ['Topi' => 'topi', 'Dasi' => 'dasi', 'Hijab' => 'hijab', 'Kaos Kaki' => 'kaoskaki'];

        return $map[$product] ?? 'jahit';
    }

    private static function setting(string $key, $default)
    {
        $row = DB::table('settings')->where('key', $key)->first();

        return $row ? json_decode($row->value, true) : $default;
    }

    public static function fabricPrice(string $fabric): int
    {
        $price = DB::table('fabrics')->where('name', $fabric)->value('price_per_m');

        return $price !== null ? (int) $price : (int) self::setting('default_fabric_price', 30000);
    }

    public static function metersFor(string $product, string $size): float
    {
        $m = DB::table('size_meters')->where('product', $product)->where('size', $size)->value('meters');
        if ($m !== null) {
            return (float) $m;
        }

        $d = DB::table('products')->where('name', $product)->value('default_meters');

        return $d !== null ? (float) $d : 1.5;
    }

    /** Daftar ukuran yang dipesan (jumlah > 0) dari semua warna terpilih. */
    public static function sizesUsed(array $colors, array $sizes): array
    {
        $used = [];
        foreach ($colors as $c) {
            foreach (($sizes[$c] ?? []) as $size => $q) {
                if ((int) $q > 0) {
                    $used[(string) $size] = true;
                }
            }
        }

        return array_map('strval', array_keys($used));
    }

    /**
     * Masukan: service, product, fabric, bsize, bordir (bool), own_material (bool),
     * item_qty, colors[], positions[], sizes[warna][ukuran] = jumlah.
     */
    public static function calculate(array $in): array
    {
        $service = $in['service'];
        $product = $in['product'];
        $jahit = $service === 'Jahit Baju';
        $kind = self::kindOf($service, $product);
        $colors = array_values($in['colors'] ?? []);
        $positions = array_values($in['positions'] ?? []);
        $sizes = $in['sizes'] ?? [];
        $withBordir = ! $jahit || ! empty($in['bordir']);
        $ownMaterial = ! empty($in['own_material']);

        // Jumlah barang
        if ($kind === 'bordir') {
            $qty = max(0, (int) ($in['item_qty'] ?? 0));
        } else {
            $qty = 0;
            foreach ($colors as $c) {
                foreach (($sizes[$c] ?? []) as $q) {
                    $qty += max(0, (int) $q);
                }
            }
        }

        // Rincian kain per ukuran (digabung dari semua warna)
        $bahanRows = [];
        if ($jahit && ! $ownMaterial) {
            $perSize = [];
            foreach ($colors as $c) {
                foreach (($sizes[$c] ?? []) as $size => $q) {
                    $q = (int) $q;
                    if ($q > 0) {
                        $perSize[(string) $size] = ($perSize[(string) $size] ?? 0) + $q;
                    }
                }
            }

            $fabric = (string) ($in['fabric'] ?? '');
            $perM = self::fabricPrice($fabric);

            foreach ($perSize as $size => $q) {
                $meters = self::metersFor($product, (string) $size);
                $unit = (int) round($meters * $perM);
                $bahanRows[] = [
                    'size'        => (string) $size,
                    'fabric'      => $fabric,
                    'qty'         => $q,
                    'meters'      => $meters,
                    'price_per_m' => $perM,
                    'unit'        => $unit,
                    'amount'      => $unit * $q,
                ];
            }
        }

        $bahanTotal = 0;
        foreach ($bahanRows as $row) {
            $bahanTotal += $row['amount'];
        }

        // Ongkos jahit per pcs
        $jahitUnit = 0;
        if ($jahit) {
            $fee = DB::table('products')->where('name', $product)->value('sew_fee');
            $jahitUnit = $fee !== null ? (int) $fee : 30000;
        }

        // Bordir per pcs = harga ukuran x jumlah posisi
        $bordirUnit = 0;
        if ($withBordir) {
            $bsize = (string) ($in['bsize'] ?? '');
            $price = DB::table('bordir_prices')->where('size', $bsize)->value('price');
            $perPos = $price !== null ? (int) $price : (int) self::setting('bordir_other', 0);
            $bordirUnit = $perPos * max(1, count($positions));
        }

        $total = $bahanTotal + ($jahitUnit + $bordirUnit) * $qty;

        return [
            'kind'        => $kind,
            'qty'         => $qty,
            'with_bordir' => $withBordir,
            'bahan_rows'  => $bahanRows,
            'bahan_total' => $bahanTotal,
            'bahan_unit'  => $qty === 0 ? 0 : (int) round($bahanTotal / $qty),
            'jahit_unit'  => $jahitUnit,
            'bordir_unit' => $bordirUnit,
            'unit'        => $qty === 0 ? 0 : (int) round($total / $qty),
            'total'       => $total,
            'dp'          => intdiv($total, 2),
        ];
    }
}
