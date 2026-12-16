<div align="center">

# 🧵 KonveksiKu — Modeste Ameda

**Aplikasi pemesanan konveksi & bordir, dari pesan sampai barang siap diambil.**

</div>

---

## 📖 Tentang Proyek

**KonveksiKu** adalah sistem pemesanan untuk usaha konveksi dan bordir **Modeste Ameda** (Sumenep). Sistem ini terdiri dari dua bagian:

| Bagian | Folder | Teknologi |
| --- | --- | --- |
| **Aplikasi mobile/web** (pelanggan & admin) | `/` (root) | Flutter |
| **Server REST API** | [`konveksiku-api/`](konveksiku-api) | Laravel 13 + Sanctum + MySQL |

Pelanggan bisa memesan jahitan atau bordir lewat HP, melihat estimasi harga otomatis, membayar DP, dan memantau progres pesanannya. Admin (pemilik toko) mengelola pesanan, pembayaran, stok kain, harga, dan laporan pemasukan dalam satu aplikasi yang sama.

> Satu aplikasi, dua peran: tampilan yang muncul menyesuaikan akun yang masuk (**pelanggan** atau **admin**).

---

## ✨ Fitur

### 👤 Untuk Pelanggan

- **Daftar & masuk** memakai email atau nomor HP, dengan opsi *Ingat saya*.
- **Lupa kata sandi** lewat kode verifikasi 6 angka yang dikirim ke email (berlaku 15 menit).
- **Pilih layanan**: Jahit Baju, Bordir, Topi, Dasi, Kaos Kaki, dan Hijab.
- **Form pesanan dua langkah**: pilih bahan, warna, ukuran dan jumlah per ukuran, ukuran bordir, letak bordir, warna benang, serta unggah desain.
- **Estimasi harga otomatis** (kain per meter sesuai ukuran, ongkos jahit, dan bordir per posisi). Harga akhir **selalu dihitung di server**, bukan di aplikasi.
- **Pembayaran DP 50%** lewat transfer bank, QRIS, atau e-wallet, lengkap dengan unggah bukti pembayaran.
- **Lacak pesanan** dengan linimasa tahap, termasuk foto progres dari penjahit/pengebordir.
- **Revisi desain** dan **pelunasan** langsung dari aplikasi.
- **Invoice PDF** yang bisa diunduh.
- **Chat dengan admin** (mendukung kirim berkas/gambar) dan **notifikasi** di dalam aplikasi.
- **Info toko**: alamat, jam buka, status buka/tutup, dan tombol buka di Google Maps.
- **Profil**: ubah data, foto profil, dan kata sandi.

### 🛠️ Untuk Admin

- **Dashboard**: pemasukan bulan ini, tagihan belum masuk, daftar "perlu tindakan" (DP menunggu verifikasi, desain menunggu review, chat belum dibalas, stok menipis), dan saklar toko buka/tutup sementara.
- **Manajemen pesanan**: daftar dan detail pesanan, **verifikasi/tolak** bukti pembayaran, setujui desain atau minta revisi, update tahap produksi, unggah foto progres, tandai lunas, dan tandai sudah diambil.
- **Pesanan langsung (walk-in)**: input pesanan pelanggan yang datang ke toko.
- **Stok gudang**: kain, benang bordir, dan aksesori dengan catatan masuk/keluar/koreksi, batas minimum, peringatan stok menipis, dan pengurangan stok otomatis saat pesanan diproses.
- **Pelanggan & piutang**: daftar pelanggan beserta riwayat pesanan dan tagihan yang belum lunas.
- **Laporan pemasukan** per periode dan **ekspor PDF**.
- **Pengaturan**: harga kain, harga bordir, ongkos jahit, kebutuhan kain per ukuran, metode pembayaran (termasuk unggah **QRIS**), serta nama, alamat, dan jam buka toko (bisa berbeda tiap hari).
- **Chat** dengan semua pelanggan.

---

## 🔄 Alur Pesanan

```
Menunggu DP ─▶ Verifikasi DP ─▶ Menunggu Desain ─▶ Produksi ─▶ Selesai ─▶ Diambil
 (pelanggan)    (admin)          (admin setujui)    (admin)     (admin)    (admin)
```

Tahap produksi menyesuaikan jenis pesanan:

| Jenis pesanan | Tahap produksi |
| --- | --- |
| Jahit Baju | Dijahit → Dibordir *(jika memakai bordir)* |
| Bordir saja | Barang diterima di toko → Dibordir |
| Topi, Dasi, Hijab | Diproduksi |
| Kaos Kaki | Dirajut |

---

## 🧰 Teknologi

**Aplikasi (Flutter)**
`http` · `shared_preferences` · `file_picker` · `url_launcher` · `pdf`

**Backend (Laravel)**
Laravel 13 · PHP 8.3+ · Laravel Sanctum (autentikasi token) · MySQL · PHPUnit

Aplikasi tersedia untuk Android, iOS, Web, Windows, Linux, dan macOS (folder platform sudah ada). Pengembangan utama difokuskan pada **Android**. Di layar lebar, tampilan otomatis dibingkai seperti layar HP.

---

## 📁 Struktur Proyek

```
KonveksiKu/
├── lib/                        # Kode aplikasi Flutter
│   ├── main.dart
│   ├── core/                   # API client, state (store), sinkronisasi data, PDF, tema, widget
│   └── screens/
│       ├── auth/               # Welcome, login, daftar, lupa sandi
│       ├── customer/           # Beranda, pesan, lacak, pembayaran, invoice, chat, profil
│       └── admin/              # Dashboard, pesanan, stok, laporan, pengaturan, chat
├── assets/images/              # Foto layanan, logo, QRIS, dan gambar sambutan
├── database/
│   └── konveksiku_api.sql      # Dump MySQL (struktur + data master)
├── konveksiku-api/             # Backend Laravel
│   ├── app/
│   │   ├── Http/Controllers/   # Auth, Order, Payment, Chat, Stock, Report, Settings, dll.
│   │   ├── Models/             # User, Order, OrderItem, OrderFile, Payment
│   │   ├── Services/           # PriceCalculator, StockService, ReportService
│   │   └── Console/Commands/   # konveksiku:admin, konveksiku:bersihkan
│   ├── database/migrations/    # Skema database
│   ├── database/seeders/       # Akun admin + data master
│   └── routes/api.php          # Seluruh endpoint API
├── android/ ios/ web/ windows/ linux/ macos/
└── pubspec.yaml
```

---

## 🚀 Cara Menjalankan

### Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.4.0`)
- PHP `^8.3` dan [Composer](https://getcomposer.org/)
- MySQL 8 (atau MariaDB)

### 1. Jalankan Backend (Laravel)

```bash
cd konveksiku-api

# Pasang dependensi
composer install

# Siapkan environment
cp .env.example .env
php artisan key:generate
```

Buka `.env`, lalu atur koneksi database. Bawaan `.env.example` memakai SQLite, ubah ke MySQL jika ingin sama dengan proyek ini:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=konveksiku_api
DB_USERNAME=root
DB_PASSWORD=

# Opsional: akun admin awal
ADMIN_EMAIL=admin@contoh.com
ADMIN_PASSWORD=ganti-dengan-sandi-kuat
```

Buat database `konveksiku_api`, lalu jalankan migrasi dan isi data awal:

```bash
php artisan migrate
php artisan db:seed                              # membuat akun admin
php artisan db:seed --class=MasterDataSeeder     # harga, produk, bordir, stok awal

php artisan serve --host=0.0.0.0 --port=8000
```

> **Alternatif:** impor langsung berkas [`database/konveksiku_api.sql`](database/konveksiku_api.sql) ke MySQL untuk mendapatkan struktur dan data master sekaligus.

API berjalan di `http://localhost:8000/api`.

**Akun admin bawaan** (jika `ADMIN_EMAIL`/`ADMIN_PASSWORD` tidak diisi): `admin@konveksiku.test` / `admin12345`.
⚠️ Ini hanya untuk pengembangan. Segera ganti dengan:

```bash
php artisan konveksiku:admin
```

**Kode verifikasi lupa sandi.** Secara bawaan `MAIL_MAILER=log`, jadi kode muncul di `konveksiku-api/storage/logs/laravel.log`. Untuk mengirim email sungguhan, isi pengaturan `MAIL_*` di `.env` dengan akun SMTP.

### 2. Jalankan Aplikasi (Flutter)

```bash
# Dari folder root proyek
flutter pub get
flutter run
```

Alamat API dipilih otomatis sesuai platform:

| Platform | Alamat API bawaan |
| --- | --- |
| Emulator Android | `http://10.0.2.2:8000/api` |
| Chrome / Windows / lainnya | `http://localhost:8000/api` |

Untuk **HP asli**, pastikan HP dan laptop berada di jaringan Wi-Fi yang sama, lalu jalankan dengan alamat IP laptop:

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:8000/api
```

Ganti `192.168.1.10` dengan IP laptopmu.

---

## 🔌 Ringkasan Endpoint API

Autentikasi memakai **Bearer token** (Laravel Sanctum). Semua endpoint di bawah `/api`.

| Kelompok | Endpoint utama |
| --- | --- |
| **Publik** | `POST /register` · `POST /login` · `POST /forgot-password` · `POST /verify-reset-code` · `POST /reset-password` |
| **Akun** | `GET/PUT /me` · `PUT /me/password` · `POST /logout` · avatar (`/me/avatar`) |
| **Pesanan** | `GET/POST /orders` · `GET /orders/{id}` · `POST /orders/{id}/payments` · `/revision` · `/payoff` |
| **Chat & notifikasi** | `/chat` · `/notifications` |
| **Pengaturan (baca)** | `GET /settings` · `GET /qris` |
| **Admin** | prefix `/admin/*`: pesanan, verifikasi pembayaran, tahap produksi, foto progres, stok, chat, dashboard, laporan, pelanggan, piutang, dan pengaturan harga/toko/pembayaran |

Daftar lengkap ada di [`konveksiku-api/routes/api.php`](konveksiku-api/routes/api.php). Endpoint admin dilindungi middleware `admin`, dan endpoint lupa sandi dibatasi (`throttle`) agar kode tidak bisa ditebak.

---

## 🗄️ Database

Tabel utama: `users`, `orders`, `order_items`, `order_files`, `payments`, `stock_items`, `stock_moves`, `chat_messages`, `app_notifications`, serta tabel harga: `fabrics`, `products`, `size_meters`, `bordir_prices`, dan `settings`.

---

## 🧪 Pengujian

```bash
# Flutter
flutter test

# Laravel
cd konveksiku-api
php artisan test
```

---

## 🧹 Perintah Artisan Tambahan

| Perintah | Fungsi |
| --- | --- |
| `php artisan konveksiku:admin` | Mengganti nama, email, dan kata sandi akun admin |
| `php artisan konveksiku:bersihkan` | Menghapus data percobaan (pelanggan, pesanan, chat, notifikasi, riwayat stok, berkas) sebelum dipakai sungguhan. Akun admin, harga, pengaturan, dan daftar stok tetap aman. Tambahkan `--force` untuk melewati konfirmasi |

---

## 🔒 Catatan Keamanan

- Jangan pernah meng-commit berkas `.env`. Di repo ini `.env` sudah masuk `.gitignore` pada folder `konveksiku-api`.
- Ganti akun admin bawaan sebelum aplikasi dipakai publik.
- Berkas privat (bukti transfer, desain, foto progres, lampiran chat) hanya bisa diakses lewat endpoint yang butuh token, tidak lewat URL publik.
- Untuk produksi, gunakan **HTTPS** dan atur `APP_ENV=production` serta `APP_DEBUG=false`.

---

## 👩‍💻 Pembuat

Dibuat oleh [@nazwaaurellia](https://github.com/nazwaaurellia).

Ada saran atau menemukan bug? Silakan buka [Issue](../../issues).

