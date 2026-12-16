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
## 👩‍💻 Pembuat

Dibuat oleh [@nazwaaurellia](https://github.com/nazwaaurellia).

Ada saran atau menemukan bug? Silakan buka [Issue](../../issues).

