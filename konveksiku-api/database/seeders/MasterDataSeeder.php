<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Data awal diambil dari PriceBook, PayBook, ShopSettings, dan daftar stok di store.dart.
 * Aman dijalankan berulang kali (memakai upsert).
 *
 * Jalankan: php artisan db:seed --class=MasterDataSeeder
 */
class MasterDataSeeder extends Seeder
{
    public function run(): void
    {
        $now = now();

        // ---------- Harga kain per meter ----------
        $fabrics = [
            'Polyester' => 25000, 'Katun' => 30000, 'Drill' => 28000, 'CVC' => 32000, 'Toyobo' => 30000,
            'Fleece' => 45000, 'Denim' => 55000, 'Baby terry' => 38000, 'Lacoste' => 42000, 'Rayon' => 30000,
            'Satin' => 35000, 'Cotton combed' => 45000, 'Linen' => 60000, 'Flanel' => 38000, 'Kanvas' => 35000,
            'Canvas' => 40000, 'Beludru' => 55000, 'Oxford' => 40000, 'Twill' => 38000, 'Spandek' => 30000,
            'Voal' => 30000, 'Paris' => 38000, 'Sifon' => 32000, 'Jersey' => 34000, 'Wolfis' => 30000,
            'Ceruty' => 40000, 'Crinkle' => 33000, 'Premium silk' => 65000, 'Bubble pop' => 38000, 'Rafael' => 30000,
            'Taslan' => 28000, 'Jaring' => 22000, 'Corduroy' => 52000, 'Nilon' => 30000, 'Wol' => 50000,
            'Bambu' => 40000, 'Terry (handuk)' => 40000, 'Akrilik' => 35000, 'Katun + spandex' => 36000,
            'Microfiber' => 30000, 'Rajut' => 35000, 'Jacquard' => 60000, 'Sutra imitasi' => 48000,
            'Tetoron' => 27000, 'Marcopolo' => 30000, 'Dobby' => 38000, 'Hyget' => 34000, 'Scuba' => 40000,
            'Katun poplin' => 32000, 'Katun jepang' => 55000, 'Batik cap' => 45000, 'Batik printing' => 40000,
            'Cotton carded' => 38000, 'Bahan kaos 30s' => 42000, 'Poplin' => 30000, 'Kain tenun' => 70000,
            'Jeans' => 55000, 'Kain parasut' => 30000,
        ];
        $rows = [];
        foreach ($fabrics as $name => $price) {
            $rows[] = ['name' => $name, 'price_per_m' => $price, 'created_at' => $now, 'updated_at' => $now];
        }
        DB::table('fabrics')->upsert($rows, ['name'], ['price_per_m', 'updated_at']);

        // ---------- Produk: ongkos jahit + kebutuhan meter bawaan ----------
        $products = [
            'Seragam' => [40000, 2.0], 'Kemeja' => [45000, 1.5], 'Kaos' => [30000, 1.2],
            'Jaket' => [70000, 2.5], 'Rompi' => [35000, 1.2], 'Batik' => [50000, 2.0],
            'Topi' => [20000, 0.4], 'Dasi' => [15000, 0.5], 'Hijab' => [15000, 1.2],
            'Kaos Kaki' => [8000, 0.3], 'Tas' => [30000, 0.8],
        ];
        $rows = [];
        foreach ($products as $name => [$sew, $meters]) {
            $rows[] = ['name' => $name, 'sew_fee' => $sew, 'default_meters' => $meters, 'created_at' => $now, 'updated_at' => $now];
        }
        DB::table('products')->upsert($rows, ['name'], ['sew_fee', 'default_meters', 'updated_at']);

        // ---------- Kebutuhan kain per ukuran ----------
        $sizeMeters = [
            'Seragam'   => ['Anak' => 1.5, 'S' => 1.8, 'M' => 2.0, 'L' => 2.2, 'XL' => 2.4, 'XXL' => 2.6],
            'Kemeja'    => ['Anak' => 1.2, 'S' => 1.4, 'M' => 1.6, 'L' => 1.8, 'XL' => 2.0, 'XXL' => 2.2],
            'Kaos'      => ['Anak' => 0.8, 'S' => 1.0, 'M' => 1.1, 'L' => 1.2, 'XL' => 1.3, 'XXL' => 1.4],
            'Jaket'     => ['Anak' => 1.8, 'S' => 2.2, 'M' => 2.4, 'L' => 2.6, 'XL' => 2.8, 'XXL' => 3.0],
            'Rompi'     => ['Anak' => 0.8, 'S' => 1.0, 'M' => 1.1, 'L' => 1.2, 'XL' => 1.3, 'XXL' => 1.4],
            'Batik'     => ['Anak' => 1.5, 'S' => 1.8, 'M' => 2.0, 'L' => 2.2, 'XL' => 2.4, 'XXL' => 2.6],
            'Hijab'     => ['Anak' => 1.0, 'Standar' => 1.2, 'Besar' => 1.4],
            'Dasi'      => ['Dewasa' => 0.5, 'Remaja' => 0.4, 'Anak' => 0.3],
            'Topi'      => ['Dewasa' => 0.4, 'Anak' => 0.3],
            'Kaos Kaki' => ['Anak' => 0.2, 'S' => 0.25, 'M' => 0.3, 'L' => 0.35],
        ];
        $rows = [];
        foreach ($sizeMeters as $product => $sizes) {
            foreach ($sizes as $size => $meters) {
                $rows[] = ['product' => $product, 'size' => $size, 'meters' => $meters, 'created_at' => $now, 'updated_at' => $now];
            }
        }
        DB::table('size_meters')->upsert($rows, ['product', 'size'], ['meters', 'updated_at']);

        // ---------- Harga bordir per ukuran ----------
        $bordir = ['2 cm' => 3000, '3 cm' => 4000, '4 cm' => 4500, '5 cm' => 5000, '6 cm' => 6000, '8 cm' => 8000, '10 cm' => 12000];
        $rows = [];
        foreach ($bordir as $size => $price) {
            $rows[] = ['size' => $size, 'price' => $price, 'created_at' => $now, 'updated_at' => $now];
        }
        DB::table('bordir_prices')->upsert($rows, ['size'], ['price', 'updated_at']);

        // ---------- Pengaturan (JSON) ----------
        $settings = [
            // Harga bordir untuk ukuran di luar daftar (0 = admin yang mengonfirmasi)
            'bordir_other' => 0,
            // Harga kain bila bahan tidak ada di daftar
            'default_fabric_price' => 30000,
            'shop' => [
                'name' => 'Modeste Ameda',
                'address' => 'Jl. Yos Sudarso No. 79A, Marengan Daya, Sumenep',
                'same_every_day' => true,
                'open_min' => 420,    // 07.00
                'close_min' => 1020,  // 17.00
                'days' => array_fill(0, 7, ['open' => true, 'open_min' => 420, 'close_min' => 1020]),
                'temp_closed' => false,
            ],
            'payment' => [
                'holder' => 'Nazwa Aurellia Ababiluna Putri',
                'banks' => ['BRI' => '3643 0104 1485 539', 'BCA' => '0987 6543 21', 'Mandiri' => '1122 3344 55'],
                'banks_on' => ['BRI', 'BCA', 'Mandiri'],
                'wallets' => [
                    'GoPay' => '082338958254', 'OVO' => '082338958254', 'DANA' => '082338958254',
                    'ShopeePay' => '082338958254', 'LinkAja' => '082338958254',
                ],
                'wallets_on' => ['GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja'],
                'qris_on' => true,
                'qris_path' => null,
            ],
        ];
        $rows = [];
        foreach ($settings as $key => $value) {
            $rows[] = ['key' => $key, 'value' => json_encode($value), 'created_at' => $now, 'updated_at' => $now];
        }
        DB::table('settings')->upsert($rows, ['key'], ['value', 'updated_at']);

        // ---------- Stok awal (hanya jika tabel masih kosong) ----------
        if (DB::table('stock_items')->count() === 0) {
            $stock = [
                ['Drill hitam', 'Kain', 'm', 12, 30],
                ['Polyester biru dongker', 'Kain', 'm', 38, 30],
                ['Voal maroon', 'Kain', 'm', 0, 20],
                ['Satin biru dongker', 'Kain', 'm', 25, 20],
                ['Benang hitam', 'Benang bordir', 'cone', 6, 5],
                ['Benang kuning', 'Benang bordir', 'cone', 2, 4],
                ['Benang emas', 'Benang bordir', 'cone', 1, 3],
                ['Strap logam topi', 'Aksesori', 'pcs', 150, 100],
                ['Label etiket', 'Aksesori', 'pcs', 400, 200],
            ];
            foreach ($stock as [$name, $cat, $unit, $qty, $min]) {
                $id = DB::table('stock_items')->insertGetId([
                    'name' => $name, 'cat' => $cat, 'unit' => $unit, 'qty' => $qty, 'min' => $min,
                    'notify' => true, 'created_at' => $now, 'updated_at' => $now,
                ]);
                if ($qty > 0) {
                    DB::table('stock_moves')->insert([
                        'stock_item_id' => $id, 'kind' => 'Stok masuk', 'delta' => $qty, 'after' => $qty,
                        'reason' => 'Stok awal', 'created_at' => $now, 'updated_at' => $now,
                    ]);
                }
            }
        }
    }
}
