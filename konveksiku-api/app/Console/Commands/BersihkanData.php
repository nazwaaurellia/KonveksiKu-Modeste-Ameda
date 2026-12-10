<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Menghapus data percobaan sebelum aplikasi dipakai sungguhan.
 *
 * Dihapus : akun pelanggan, pesanan (+ pembayaran, berkas, rincian), chat, notifikasi,
 *           riwayat stok, token login, kode verifikasi, cache, dan berkas unggahan.
 * Tetap   : akun admin, harga, pengaturan toko dan pembayaran (termasuk QRIS),
 *           dan daftar stok (jumlahnya dikembalikan ke angka awal).
 */
class BersihkanData extends Command
{
    protected $signature = 'konveksiku:bersihkan {--force : Lewati pertanyaan konfirmasi}';
    protected $description = 'Hapus data percobaan (pelanggan, pesanan, chat, notifikasi, riwayat stok, berkas)';

    /** Stok awal, sama dengan MasterDataSeeder: [nama, kategori, satuan, jumlah, minimum] */
    private const STOK_AWAL = [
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

    public function handle(): int
    {
        $admins = DB::table('users')->where('role', 'admin')->count();
        if ($admins === 0) {
            $this->error('Tidak ada akun admin. Dibatalkan supaya kamu tidak terkunci.');
            return self::FAILURE;
        }

        $this->warn('Ini akan MENGHAPUS permanen:');
        $this->line('  - ' . DB::table('users')->where('role', '!=', 'admin')->count() . ' akun pelanggan');
        $this->line('  - ' . DB::table('orders')->count() . ' pesanan beserta pembayaran dan berkasnya');
        $this->line('  - ' . DB::table('chat_messages')->count() . ' pesan chat');
        $this->line('  - ' . DB::table('app_notifications')->count() . ' notifikasi');
        $this->line('  - ' . DB::table('stock_moves')->count() . ' catatan riwayat stok');
        $this->line('  - semua berkas unggahan (bukti, desain, foto progress, chat, foto profil pelanggan)');
        $this->info('Tetap aman: akun admin, harga, pengaturan toko dan pembayaran, QRIS, daftar stok.');

        if (! $this->option('force') && ! $this->confirm('Lanjutkan?', false)) {
            $this->line('Dibatalkan.');
            return self::SUCCESS;
        }

        // Berkas foto profil admin dipertahankan.
        $keepAvatars = DB::table('users')->where('role', 'admin')->whereNotNull('avatar_path')->pluck('avatar_path')->all();

        DB::statement('SET FOREIGN_KEY_CHECKS=0');
        try {
            foreach (['payments', 'order_files', 'order_items', 'orders', 'chat_messages',
                      'app_notifications', 'stock_moves', 'personal_access_tokens',
                      'password_reset_tokens', 'sessions', 'cache', 'cache_locks'] as $t) {
                DB::table($t)->truncate();   // sekaligus mengembalikan nomor urut: pesanan baru mulai dari BK-0001
            }
            DB::table('users')->where('role', '!=', 'admin')->delete();
        } finally {
            DB::statement('SET FOREIGN_KEY_CHECKS=1');
        }

        $this->resetStok();

        // Berkas unggahan
        foreach (['proofs', 'designs', 'progress', 'chat'] as $dir) {
            Storage::deleteDirectory($dir);
        }
        foreach (Storage::files('avatars') as $f) {
            if (! in_array($f, $keepAvatars, true)) {
                Storage::delete($f);
            }
        }

        // Log lama berisi kode verifikasi percobaan.
        $log = storage_path('logs/laravel.log');
        if (is_file($log)) {
            file_put_contents($log, '');
        }

        $this->info('Selesai. Pesanan berikutnya akan bernomor BK-0001.');
        return self::SUCCESS;
    }

    private function resetStok(): void
    {
        $now = now();
        $seed = array_column(self::STOK_AWAL, 0);

        // Barang buatan sendiri saat percobaan dihapus; baris stok kain otomatis tetap ada.
        DB::table('stock_items')->where('cat', '!=', 'Kain')->whereNotIn('name', $seed)->delete();
        DB::table('stock_items')->where('cat', 'Kain')->whereNotIn('name', $seed)
            ->update(['qty' => 0, 'min' => 0, 'notify' => true, 'updated_at' => $now]);

        foreach (self::STOK_AWAL as [$name, $cat, $unit, $qty, $min]) {
            $row = DB::table('stock_items')->where('name', $name)->first();
            if ($row) {
                DB::table('stock_items')->where('id', $row->id)->update([
                    'cat' => $cat, 'unit' => $unit, 'qty' => $qty, 'min' => $min,
                    'notify' => true, 'updated_at' => $now,
                ]);
                $id = $row->id;
            } else {
                $id = DB::table('stock_items')->insertGetId([
                    'name' => $name, 'cat' => $cat, 'unit' => $unit, 'qty' => $qty, 'min' => $min,
                    'notify' => true, 'created_at' => $now, 'updated_at' => $now,
                ]);
            }
            if ($qty > 0) {
                DB::table('stock_moves')->insert([
                    'stock_item_id' => $id, 'kind' => 'Stok masuk', 'delta' => $qty, 'after' => $qty,
                    'reason' => 'Stok awal', 'created_at' => $now, 'updated_at' => $now,
                ]);
            }
        }
    }
}
