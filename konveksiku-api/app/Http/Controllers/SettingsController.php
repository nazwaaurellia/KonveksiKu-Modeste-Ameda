<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Services\StockService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class SettingsController extends Controller
{
    /** Baca satu pengaturan (JSON) dari tabel settings. */
    private function get(string $key, $default = null)
    {
        $row = DB::table('settings')->where('key', $key)->first();

        return $row ? json_decode($row->value, true) : $default;
    }

    /** Simpan satu pengaturan (JSON) ke tabel settings. */
    private function put(string $key, $value): void
    {
        DB::table('settings')->updateOrInsert(
            ['key' => $key],
            ['value' => json_encode($value), 'updated_at' => now()]
        );
    }

    /** GET /api/settings : semua harga + info toko + metode pembayaran. */
    public function show()
    {
        $products = [];
        foreach (DB::table('products')->orderBy('name')->get() as $p) {
            $products[$p->name] = [
                'sew_fee'        => (int) $p->sew_fee,
                'default_meters' => (float) $p->default_meters,
            ];
        }

        $sizeMeters = [];
        foreach (DB::table('size_meters')->get() as $r) {
            $sizeMeters[$r->product][$r->size] = (float) $r->meters;
        }

        return response()->json([
            'fabrics'              => DB::table('fabrics')->orderBy('name')->pluck('price_per_m', 'name'),
            'default_fabric_price' => $this->get('default_fabric_price', 30000),
            'products'             => $products,
            'size_meters'          => $sizeMeters,
            'bordir'               => DB::table('bordir_prices')->orderBy('price')->pluck('price', 'size'),
            'bordir_other'         => $this->get('bordir_other', 0),
            'shop'                 => $this->get('shop'),
            'payment'              => $this->publicPayment($this->get('payment')),
        ]);
    }

    /** PUT /api/admin/settings/shop : ubah info toko dan jam buka. */
    public function updateShop(Request $r)
    {
        $data = $r->validate([
            'name'                 => 'required|string|max:100',
            'address'              => 'required|string|max:255',
            'same_every_day'       => 'required|boolean',
            'open_min'             => 'required|integer|min:0|max:1440',
            'close_min'            => 'required|integer|min:0|max:1440',
            'days'                 => 'required|array|size:7',
            'days.*.open'          => 'required|boolean',
            'days.*.open_min'      => 'required|integer|min:0|max:1440',
            'days.*.close_min'     => 'required|integer|min:0|max:1440',
            'temp_closed'          => 'required|boolean',
        ]);

        $this->put('shop', $data);

        return response()->json($data);
    }

    /** PUT /api/admin/settings/payment : ubah rekening, e-wallet, QRIS. */
    public function updatePayment(Request $r)
    {
        $data = $r->validate([
            'holder'       => 'required|string|max:100',
            'banks'        => 'required|array',
            'banks.*'      => 'required|string|max:50',
            'banks_on'     => 'present|array',
            'banks_on.*'   => 'string|max:50',
            'wallets'      => 'required|array',
            'wallets.*'    => 'required|string|max:50',
            'wallets_on'   => 'present|array',
            'wallets_on.*' => 'string|max:50',
            'qris_on'      => 'required|boolean',
        ]);

        // Gambar QRIS diunggah lewat endpoint lain nanti; jangan hilangkan yang sudah ada.
        $old = $this->get('payment', []);
        $data['qris_path'] = $old['qris_path'] ?? null;

        $this->put('payment', $data);

        return response()->json($this->publicPayment($data));
    }

    /** PUT /api/admin/fabrics : ubah harga satu kain, atau tambah kain baru. */
    public function updateFabric(Request $r)
    {
        $data = $r->validate([
            'name'        => 'required|string|max:100',
            'price_per_m' => 'required|integer|min:0',
        ]);

        DB::table('fabrics')->updateOrInsert(
            ['name' => $data['name']],
            ['price_per_m' => $data['price_per_m'], 'updated_at' => now()]
        );

        return response()->json($data);
    }

    /** PUT /api/admin/bordir : ubah harga bordir satu ukuran, atau tambah ukuran baru. */
    public function updateBordir(Request $r)
    {
        $data = $r->validate([
            'size'  => 'required|string|max:20',
            'price' => 'required|integer|min:0',
        ]);

        DB::table('bordir_prices')->updateOrInsert(
            ['size' => $data['size']],
            ['price' => $data['price'], 'updated_at' => now()]
        );

        return response()->json($data);
    }

    /** Sembunyikan alamat berkas internal QRIS, ganti dengan alamat API. */
    private function publicPayment(?array $p): ?array
    {
        if ($p === null) {
            return null;
        }

        $path = $p['qris_path'] ?? null;
        unset($p['qris_path']);

        $p['qris_url'] = ($path && Storage::exists($path))
            ? url('/api/qris') . '?v=' . Storage::lastModified($path)
            : null;

        return $p;
    }

    /** PUT /api/admin/prices : simpan harga sekaligus (jahit, kain, bordir). Hanya menambah/mengubah. */
    public function updatePrices(Request $r)
    {
        $data = $r->validate([
            'sew_fee'              => 'nullable|array',
            'sew_fee.*'            => 'integer|min:0',
            'fabrics'              => 'nullable|array',
            'fabrics.*'            => 'integer|min:0',
            'bordir'               => 'nullable|array',
            'bordir.*'             => 'integer|min:0',
            'bordir_other'         => 'nullable|integer|min:0',
            'default_fabric_price' => 'nullable|integer|min:0',
        ]);

        DB::transaction(function () use ($data) {
            $now = now();

            foreach (($data['sew_fee'] ?? []) as $name => $fee) {
                $name = (string) $name;
                if (DB::table('products')->where('name', $name)->exists()) {
                    DB::table('products')->where('name', $name)->update(['sew_fee' => $fee, 'updated_at' => $now]);
                } else {
                    DB::table('products')->insert([
                        'name' => $name, 'sew_fee' => $fee, 'default_meters' => 1.5,
                        'created_at' => $now, 'updated_at' => $now,
                    ]);
                }
            }

            $rows = [];
            foreach (($data['fabrics'] ?? []) as $name => $price) {
                $rows[] = ['name' => (string) $name, 'price_per_m' => $price, 'created_at' => $now, 'updated_at' => $now];
            }
            if ($rows) {
                DB::table('fabrics')->upsert($rows, ['name'], ['price_per_m', 'updated_at']);
            }

            $rows = [];
            foreach (($data['bordir'] ?? []) as $size => $price) {
                $rows[] = ['size' => (string) $size, 'price' => $price, 'created_at' => $now, 'updated_at' => $now];
            }
            if ($rows) {
                DB::table('bordir_prices')->upsert($rows, ['size'], ['price', 'updated_at']);
            }

            if (array_key_exists('bordir_other', $data) && $data['bordir_other'] !== null) {
                $this->put('bordir_other', (int) $data['bordir_other']);
            }
            if (array_key_exists('default_fabric_price', $data) && $data['default_fabric_price'] !== null) {
                $this->put('default_fabric_price', (int) $data['default_fabric_price']);
            }

            // Setiap kain punya baris stok (meniru ensureFabricStock di aplikasi)
            StockService::ensureFabricStock();
        });

        return $this->show();
    }

    /**
     * PUT /api/admin/size-meters : kebutuhan kain per ukuran. Untuk tiap produk yang dikirim,
     * daftar ukurannya DIGANTI (ukuran yang tidak ikut dikirim dihapus).
     * Contoh: {"sizes": {"Topi": {"Dewasa": 0.4, "Anak": 0.3}}}
     */
    public function updateSizeMeters(Request $r)
    {
        $data = $r->validate([
            'sizes'     => 'required|array|min:1',
            'sizes.*'   => 'array|min:1',
            'sizes.*.*' => 'numeric|min:0.1|max:99',
        ]);

        DB::transaction(function () use ($data) {
            $now = now();

            foreach ($data['sizes'] as $product => $sizes) {
                $product = (string) $product;
                $keep = [];
                $rows = [];

                foreach ($sizes as $size => $m) {
                    $size = (string) $size;
                    $keep[] = $size;
                    $rows[] = [
                        'product' => $product, 'size' => $size, 'meters' => round((float) $m, 2),
                        'created_at' => $now, 'updated_at' => $now,
                    ];
                }

                DB::table('size_meters')->upsert($rows, ['product', 'size'], ['meters', 'updated_at']);
                DB::table('size_meters')->where('product', $product)->whereNotIn('size', $keep)->delete();
            }
        });

        return $this->show();
    }

    /** POST /api/admin/settings/shop/open {open: true|false} : buka atau tutup sementara toko. */
    public function shopOpen(Request $r)
    {
        $r->validate(['open' => 'required|boolean']);

        $shop = $this->get('shop');
        abort_unless($shop, 404, 'Pengaturan toko belum ada');

        $shop['temp_closed'] = ! $r->boolean('open');
        $this->put('shop', $shop);

        return response()->json($shop);
    }

    /** POST /api/admin/settings/payment/qris : unggah gambar QRIS (kolom: file). */
    public function uploadQris(Request $r)
    {
        $r->validate(['file' => 'required|image|mimes:png,jpg,jpeg,webp|max:5120']);

        $p = $this->get('payment', []);
        $f = $r->file('file');
        $path = $f->storeAs('qris', 'qris-' . time() . '.' . $f->extension());

        if (! empty($p['qris_path']) && $p['qris_path'] !== $path) {
            Storage::delete($p['qris_path']);
        }

        $p['qris_path'] = $path;
        $this->put('payment', $p);

        return response()->json($this->publicPayment($p));
    }

    /** DELETE /api/admin/settings/payment/qris : hapus gambar QRIS (kembali ke gambar bawaan). */
    public function deleteQris()
    {
        $p = $this->get('payment', []);

        if (! empty($p['qris_path'])) {
            Storage::delete($p['qris_path']);
        }

        $p['qris_path'] = null;
        $this->put('payment', $p);

        return response()->json($this->publicPayment($p));
    }

    /** GET /api/qris : gambar QRIS (untuk pelanggan dan admin yang login). */
    public function qris()
    {
        $p = $this->get('payment', []);
        $path = $p['qris_path'] ?? null;

        abort_unless($path && Storage::exists($path), 404, 'Gambar QRIS belum diunggah');

        return Storage::response($path);
    }
}
