import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Status pesanan. Alurnya: DP -> verifikasi admin -> desain -> bordir -> selesai -> diambil.
enum St { menungguDp, menungguVerifikasi, menungguDesain, dibordir, selesai, diambil }

// Harga (bisa diubah sesuai kebutuhan)
const kBase = {'Kemeja': 85000, 'Kaos': 55000, 'Seragam': 90000, 'Jaket': 150000, 'Topi': 35000, 'Dasi': 30000, 'Kaos Kaki': 15000, 'Hijab': 45000, 'Rompi': 70000, 'Batik': 95000, 'Tas': 60000};
const kBordir = {'5 cm': 5000, '8 cm': 8000, '10 cm': 12000};
/// Harga bordir per posisi untuk semua ukuran di form pelanggan.
const kBordirAll = {'2 cm': 3000, '3 cm': 4000, '4 cm': 4500, '5 cm': 5000, '6 cm': 6000, '8 cm': 8000, '10 cm': 12000};
/// Daftar harga yang dipakai form pelanggan. Admin dapat mengubah isinya
/// (harga kain per meter, kebutuhan meter, ongkos jahit, harga bordir).
class PriceBook {
  final Map<String, int> fabricPerM = {
    'Polyester': 25000, 'Katun': 30000, 'Drill': 28000, 'CVC': 32000, 'Toyobo': 30000, 'Fleece': 45000, 'Denim': 55000,
    'Baby terry': 38000, 'Lacoste': 42000, 'Rayon': 30000, 'Satin': 35000, 'Cotton combed': 45000, 'Linen': 60000,
    'Flanel': 38000, 'Kanvas': 35000, 'Canvas': 40000, 'Beludru': 55000, 'Oxford': 40000, 'Twill': 38000, 'Spandek': 30000,
    'Voal': 30000, 'Paris': 38000, 'Sifon': 32000, 'Jersey': 34000, 'Wolfis': 30000, 'Ceruty': 40000, 'Crinkle': 33000,
    'Premium silk': 65000, 'Bubble pop': 38000, 'Rafael': 30000, 'Taslan': 28000, 'Jaring': 22000, 'Corduroy': 52000,
    'Nilon': 30000, 'Wol': 50000, 'Bambu': 40000, 'Terry (handuk)': 40000, 'Akrilik': 35000, 'Katun + spandex': 36000,
    'Microfiber': 30000, 'Rajut': 35000, 'Jacquard': 60000, 'Sutra imitasi': 48000, 'Tetoron': 27000, 'Marcopolo': 30000,
    'Dobby': 38000, 'Hyget': 34000, 'Scuba': 40000, 'Katun poplin': 32000, 'Katun jepang': 55000, 'Batik cap': 45000,
    'Batik printing': 40000, 'Cotton carded': 38000, 'Bahan kaos 30s': 42000, 'Poplin': 30000, 'Kain tenun': 70000,
    'Jeans': 55000, 'Kain parasut': 30000,
  };
  /// Bahan yang tidak ada di daftar memakai harga perkiraan ini sampai admin menetapkan harganya.
  static const int defaultFabric = 30000;
  /// Kebutuhan kain bawaan (meter) bila ukuran tidak ada di tabel per ukuran.
  final Map<String, double> meters = {
    'Seragam': 2.0, 'Kemeja': 1.5, 'Kaos': 1.2, 'Jaket': 2.5, 'Rompi': 1.2, 'Batik': 2.0,
    'Topi': 0.4, 'Dasi': 0.5, 'Hijab': 1.2, 'Kaos Kaki': 0.3, 'Tas': 0.8,
  };
  final Map<String, int> sewFee = {
    'Seragam': 40000, 'Kemeja': 45000, 'Kaos': 30000, 'Jaket': 70000, 'Rompi': 35000, 'Batik': 50000,
    'Topi': 20000, 'Dasi': 15000, 'Hijab': 15000, 'Kaos Kaki': 8000, 'Tas': 30000,
  };
  /// Kebutuhan kain per ukuran (meter) untuk tiap produk. Diatur admin di "Kebutuhan ukuran".
  final Map<String, Map<String, double>> sizeMeters = {
    'Seragam': {'Anak': 1.5, 'S': 1.8, 'M': 2.0, 'L': 2.2, 'XL': 2.4, 'XXL': 2.6},
    'Kemeja': {'Anak': 1.2, 'S': 1.4, 'M': 1.6, 'L': 1.8, 'XL': 2.0, 'XXL': 2.2},
    'Kaos': {'Anak': 0.8, 'S': 1.0, 'M': 1.1, 'L': 1.2, 'XL': 1.3, 'XXL': 1.4},
    'Jaket': {'Anak': 1.8, 'S': 2.2, 'M': 2.4, 'L': 2.6, 'XL': 2.8, 'XXL': 3.0},
    'Rompi': {'Anak': 0.8, 'S': 1.0, 'M': 1.1, 'L': 1.2, 'XL': 1.3, 'XXL': 1.4},
    'Batik': {'Anak': 1.5, 'S': 1.8, 'M': 2.0, 'L': 2.2, 'XL': 2.4, 'XXL': 2.6},
    'Hijab': {'Anak': 1.0, 'Standar': 1.2, 'Besar': 1.4},
    'Dasi': {'Dewasa': 0.5, 'Remaja': 0.4, 'Anak': 0.3},
    'Topi': {'Dewasa': 0.4, 'Anak': 0.3},
    'Kaos Kaki': {'Anak': 0.2, 'S': 0.25, 'M': 0.3, 'L': 0.35},
  };
  double metersFor(String product, String size) => sizeMeters[product]?[size] ?? meters[product] ?? 1.5;
  final Map<String, int> bordir = {...kBordirAll};
  /// Harga bordir untuk ukuran di luar daftar. Dikosongkan (0): admin yang mengonfirmasi sebelum DP.
  int bordirOther = 0;
  int fabric(String f) => fabricPerM[f] ?? defaultFabric;
}

final kPrices = PriceBook();

/// Pengaturan metode pembayaran (diatur admin, dipakai halaman pembayaran pelanggan).
class PayBook {
  String holder = 'Nazwa Aurellia Ababiluna Putri';
  final Map<String, String> banks = {'BRI': '3643 0104 1485 539', 'BCA': '0987 6543 21', 'Mandiri': '1122 3344 55'};
  final Set<String> bankOn = {'BRI', 'BCA', 'Mandiri'};
  final Map<String, String> wallets = {
    'GoPay': '082338958254', 'OVO': '082338958254', 'DANA': '082338958254', 'ShopeePay': '082338958254', 'LinkAja': '082338958254',
  };
  final Set<String> walletOn = {'GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja'};
  bool qrisOn = true;
  Uint8List? qrisBytes; // gambar QRIS buatan admin (jika diunggah)

  List<String> get activeBanks => banks.keys.where(bankOn.contains).toList();
  List<String> get activeWallets => wallets.keys.where(walletOn.contains).toList();
  List<String> get methods => [
        if (activeBanks.isNotEmpty) 'Transfer bank',
        if (qrisOn) 'QRIS',
        if (activeWallets.isNotEmpty) 'E-wallet',
      ];
  String get mainBankLine => activeBanks.isEmpty ? '' : '${activeBanks.first} ${banks[activeBanks.first]}';
}

final kPay = PayBook();

const kSteps = ['Pesanan diterima', 'DP terverifikasi', 'Desain disetujui', 'Dibordir', 'Selesai', 'Siap diambil'];
const kMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Satu baris kebutuhan kain: ukuran, jumlah pcs, meter per pcs, harga per meter.
class BahanRow {
  final String size, fabric;
  final int qty, perM;
  final double meters;
  const BahanRow(this.size, this.fabric, this.qty, this.meters, this.perM);
  int get unit => (meters * perM).round();
  int get amount => unit * qty;
  String get metersText => meters.toString().replaceAll('.0', '').replaceAll('.', ',');
}

class Order {
  final String id, title, product, service, fabric, colors, size, bsize, note, created;
  String customer;
  final int qty, unit;
  St status;
  int dpPaid, paidWeek;
  bool revisi, hasDesign;
  String operator;
  String detail; // ringkasan detail (posisi bordir, bahan, warna) untuk invoice
  bool withBordir;
  int prodStage; // tahap produksi yang sedang berjalan (0 = pertama)
  // Rincian harga per pcs (tersimpan saat pesanan dibuat; dipakai pelanggan & admin)
  int bahanUnit, jahitUnit, bordirUnit;
  String bahanSub, jahitSub, bordirSub;
  /// Rincian bahan per ukuran (kosong untuk pesanan lama / bahan sendiri).
  List<BahanRow> bahanRows;
  String positions, threads; // letak bordir dan warna benang (teks)
  String payMethod; // metode pembayaran DP, mis. "Transfer bank BRI"
  String? proofName;
  Uint8List? proofBytes; // bukti transfer dari pelanggan
  /// Foto progress per tahap (indeks pada [steps]); bisa di tahap mana saja.
  final Map<int, List<Uint8List>> photosByStage = {};
  List<Uint8List> get photos => [for (final e in photosByStage.entries) ...e.value];
  String sizeText; // ukuran yang dipesan, mis. "M, L, XL"
  // Berkas desain dari pelanggan (desain produk dan desain bordir)
  String? designName, bordirName;
  Uint8List? designBytes, bordirBytes;
  String revisiNote = ''; // alasan admin meminta revisi desain
  String bordirText = ''; // nama / teks yang mau dibordir
  bool goodsReceived = false; // Bordir saja: barang sudah diterima di toko
  bool stockUsed = false; // stok kain/benang sudah dikurangi untuk pesanan ini
  bool payoffPending = false; // pelanggan sudah kirim bukti pelunasan, menunggu admin
  String? payoffName;
  Uint8List? payoffBytes;

  Order({
    required this.id,
    required this.title,
    required this.customer,
    required this.product,
    required this.qty,
    required this.unit,
    required this.status,
    required this.created,
    this.service = 'Jahit Baju',
    this.fabric = 'Drill',
    this.colors = 'Hitam, Merah',
    this.size = 'M, L, XL',
    this.bsize = '8 cm',
    this.note = '',
    this.dpPaid = 0,
    this.paidWeek = 0,
    this.revisi = false,
    this.hasDesign = true,
    this.operator = '-',
    this.detail = '',
    this.withBordir = true,
    this.prodStage = 0,
    this.bahanUnit = 0,
    this.jahitUnit = 0,
    this.bordirUnit = 0,
    this.bahanSub = '',
    this.jahitSub = '',
    this.bordirSub = '',
    this.bahanRows = const [],
    this.positions = '',
    this.threads = '',
    this.payMethod = 'Transfer bank',
    this.sizeText = '',
  });

  int get total => bahanRows.isEmpty ? qty * unit : bahanRows.fold<int>(0, (a, r) => a + r.amount) + (jahitUnit + bordirUnit) * qty;
  int get dp => total ~/ 2;
  int get remaining => total - dpPaid;
  bool get isDone => status == St.selesai || status == St.diambil;

  /// Jenis pesanan: bordir (Bordir saja), topi, dasi, hijab, kaoskaki, atau jahit.
  String get kind => service == 'Bordir Saja'
      ? 'bordir'
      : (const {'Topi': 'topi', 'Dasi': 'dasi', 'Hijab': 'hijab', 'Kaos Kaki': 'kaoskaki'}[product] ?? 'jahit');

  /// Tahap produksi sesuai jenis pesanan. Foto progress mengikuti tahap yang aktif.
  List<String> get prodSteps {
    switch (kind) {
      case 'bordir':
        return ['Dibordir'];
      case 'topi':
      case 'dasi':
      case 'hijab':
        return ['Diproduksi'];
      case 'kaoskaki':
        return ['Dirajut'];
      default:
        return ['Dijahit', if (withBordir) 'Dibordir'];
    }
  }

  List<String> get steps => [
        'Pesanan diterima',
        'DP terverifikasi',
        if (kind == 'bordir') 'Barang diterima',
        'Desain disetujui',
        ...prodSteps,
        'Selesai',
        'Siap diambil',
      ];

  int get stepCount => steps.length;
  int get _stage => prodStage.clamp(0, prodSteps.length - 1);

  /// Jumlah tahap yang sudah selesai.
  int get step {
    switch (status) {
      case St.menungguDp:
      case St.menungguVerifikasi:
        return 1;
      case St.menungguDesain:
        return 2;
      case St.dibordir:
        return (kind == 'bordir' ? 4 : 3) + _stage;
      case St.selesai:
        return stepCount - 1;
      case St.diambil:
        return stepCount;
    }
  }

  double get progress => step / stepCount;

  String get label {
    switch (status) {
      case St.menungguDp:
        return 'Menunggu DP';
      case St.menungguVerifikasi:
        return 'Verifikasi DP';
      case St.menungguDesain:
        return revisi ? 'Perlu revisi' : (kind == 'bordir' ? 'Menunggu barang' : 'Menunggu desain');
      case St.dibordir:
        return prodSteps[_stage];
      case St.selesai:
        return 'Selesai';
      case St.diambil:
        return 'Diambil';
    }
  }

  String get _now {
    switch (status) {
      case St.menungguDp:
        return 'Menunggu pembayaran DP';
      case St.menungguVerifikasi:
        return 'Menunggu verifikasi admin';
      case St.menungguDesain:
        return kind == 'bordir' ? 'Menunggu barang diantar ke toko' : 'Menunggu persetujuan desain';
      case St.dibordir:
        return 'Sedang berjalan';
      case St.selesai:
        return 'Silakan ambil pesanan';
      case St.diambil:
        return '';
    }
  }

  List<List<String>> get timeline => [
        for (var i = 0; i < steps.length; i++) [steps[i], i == step ? _now : (i == 0 ? created : '')],
      ];
}

/// Satu catatan perubahan stok (masuk, keluar, atau koreksi).
class StockMove {
  final DateTime at;
  final String kind, reason;
  final int delta, after;
  const StockMove(this.at, this.kind, this.reason, this.delta, this.after);
}

/// Barang di gudang: kain, benang bordir, atau aksesori. Stok hanya berubah lewat catatan.
class StockItem {
  String name, cat, unit;
  int qty, min;
  bool notify; // ingatkan admin saat menipis
  final List<StockMove> history = [];
  StockItem(this.name, this.cat, this.unit, this.qty, this.min, {this.notify = true});
  /// Belum pernah distok (jumlah 0 dan tanpa batas minimum), mis. bahan yang baru ada di daftar harga.
  bool get untracked => qty <= 0 && min <= 0;
  bool get empty => qty <= 0 && min > 0;
  bool get low => qty < min; // termasuk habis
  String get status => untracked ? 'Belum ada stok' : (empty ? 'Habis' : (low ? 'Menipis' : 'Aman'));
  /// Isi bar: batas minimum berada di tengah bar.
  double get ratio => min <= 0 ? 1 : (qty / (min * 2)).clamp(0.0, 1.0).toDouble();
}

/// Isian form pemesanan pelanggan (belum jadi pesanan sampai dikirim).
class OrderDraft {
  String service = 'Jahit Baju', product = 'Seragam', fabric = 'Polyester', model = '';
  String bsize = '8 cm', note = '', text = '';
  bool bordir = true, hasDesign = false, ownMaterial = false;
  int itemQty = 0; // jumlah barang (khusus Bordir saja), diisi pelanggan
  // Berkas yang diunggah tetap ada saat pelanggan bolak-balik antar langkah.
  String? designName, bordirName;
  Uint8List? designBytes, bordirBytes;
  Set<String> colors = {}; // dipilih pelanggan; tidak ada yang tercentang di awal
  Set<String> positions = {};
  Set<String> threads = {}; // warna benang dipilih pelanggan
  /// Pilihan tunggal lain: finishing, motif, closure, stripes, logoTech, bordirType.
  final Map<String, String> opt = {};
  /// warna -> ukuran -> jumlah
  final Map<String, Map<String, int>> sizes = {};
  final List<String> extraSizes = [];

  bool get jahit => service == 'Jahit Baju';

  /// Jenis form: jahit, topi, dasi, hijab, kaoskaki, atau bordir (Bordir saja).
  String get kind => !jahit
      ? 'bordir'
      : (const {'Topi': 'topi', 'Dasi': 'dasi', 'Hijab': 'hijab', 'Kaos Kaki': 'kaoskaki'}[product] ?? 'jahit');
  String get unitName => kind == 'kaoskaki' ? 'pasang' : 'pcs';

  int colorQty(String c) => (sizes[c]?.values ?? const <int>[]).fold(0, (a, b) => a + b);
  int get qty => kind == 'bordir' ? itemQty : colors.fold(0, (a, c) => a + colorQty(c));

  bool get withBordir => !jahit || bordir;
  int get posCount => positions.isEmpty ? 1 : positions.length;
  double get _meters => kPrices.meters[product] ?? 1.5;
  String get meterText => '±${_meters.toString().replaceAll('.0', '').replaceAll('.', ',')} m per pcs';

  /// Kebutuhan kain per ukuran (jumlah dari semua warna). Kosong jika bahan sendiri / Bordir saja.
  List<BahanRow> get bahanRows {
    if (!jahit || ownMaterial) return const [];
    final perSize = <String, int>{};
    for (final c in colors) {
      (sizes[c] ?? const <String, int>{}).forEach((size, q) {
        if (q > 0) perSize[size] = (perSize[size] ?? 0) + q;
      });
    }
    final perM = kPrices.fabric(fabric);
    return [for (final e in perSize.entries) BahanRow(e.key, fabric, e.value, kPrices.metersFor(product, e.key), perM)];
  }

  int get bahanTotal => bahanRows.fold<int>(0, (a, r) => a + r.amount);
  int get jahitUnit => jahit ? (kPrices.sewFee[product] ?? 30000) : 0;
  int get bordirUnit => withBordir ? (kPrices.bordir[bsize] ?? kPrices.bordirOther) * posCount : 0;
  int get unit => qty == 0 ? 0 : (total / qty).round();
  int get total => bahanTotal + (jahitUnit + bordirUnit) * qty;
  int get dp => total ~/ 2;

  /// Nilai awal sesuai jenis form (dipanggil saat layanan dipilih).
  void initKind() {
    const bs = {'jahit': '8 cm', 'bordir': '8 cm', 'topi': '6 cm', 'hijab': '3 cm', 'kaoskaki': '3 cm', 'dasi': '5 cm'};
    const fb = {'jahit': 'Polyester', 'topi': 'Drill', 'dasi': 'Polyester', 'hijab': 'Voal', 'kaoskaki': 'Katun + spandex'};
    bsize = bs[kind] ?? '8 cm';
    fabric = fb[kind] ?? 'Polyester';
    colors = {};
    threads = {};
    positions = {};
    sizes.clear();
    extraSizes.clear();
    opt.clear();
    model = '';
  }
}

/// Data bersama untuk pelanggan dan admin (disimpan di memori, tanpa backend).
enum NKind { ready, photo, chat, stage, dp, warn }

/// Satu notifikasi untuk pelanggan.
class Notif {
  final String title, body;
  final DateTime at;
  final NKind kind;
  final String? orderId;
  String? customer; // pemilik notifikasi (nama pelanggan)
  bool read;
  Notif(this.title, this.body, this.at, this.kind, {this.orderId, this.read = false, this.customer});
}

/// Satu pesan chat antara pelanggan dan admin.
class ChatMsg {
  final String text;
  final DateTime at;
  final bool fromAdmin;
  final String? fileName;
  final Uint8List? fileBytes;
  bool read; // sudah dibaca oleh penerima
  ChatMsg(this.text, this.at, this.fromAdmin, {this.fileName, this.fileBytes, this.read = false});
  bool get isImage {
    final n = (fileName ?? '').toLowerCase();
    return fileBytes != null && ['.png', '.jpg', '.jpeg', '.webp', '.gif'].any(n.endsWith);
  }
}

List<Notif> _seedNotifs() {
  final n = DateTime.now();
  DateTime at(int daysAgo, int h, int m) => DateTime(n.year, n.month, n.day, h, m).subtract(Duration(days: daysAgo));
  final list = [
    Notif('Pesanan siap diambil', 'Topi Komite (#BK-0131) sudah selesai. Silakan ambil di toko.', at(0, 9, 20), NKind.ready, orderId: 'BK-0131'),
    Notif('Foto progress baru', 'Operator Wawa mengirim 3 foto untuk Seragam PKK.', at(0, 8, 45), NKind.photo, orderId: 'BK-0142'),
    Notif('Balasan dari admin', 'Halo! Bordirnya sedang berjalan, estimasi selesai 18 Nov.', at(0, 8, 40), NKind.chat, orderId: 'BK-0142'),
    Notif('Tahap berganti: Dibordir', 'Seragam PKK (#BK-0142) sekarang dalam tahap Dibordir.', at(1, 15, 10), NKind.stage, orderId: 'BK-0142', read: true),
    Notif('DP terverifikasi', 'Dasi Karyawan (#BK-0147) mulai diproses.', at(7, 10, 0), NKind.dp, orderId: 'BK-0147', read: true),
    Notif('Bukti transfer kurang jelas', 'Dasi Karyawan (#BK-0147): foto bukti buram, silakan kirim ulang.', at(8, 14, 30), NKind.warn, orderId: 'BK-0147', read: true),
    Notif('DP terverifikasi', 'Pembayaran DP Rp 192.000 untuk Seragam PKK sudah diterima.', at(18, 11, 0), NKind.dp, orderId: 'BK-0142', read: true),
  ];
  for (final x in list) {
    x.customer = 'Sari';
  }
  return list;
}

class AppStore extends ChangeNotifier {
  AppStore._() {
    ensureFabricStock();
  }

  /// Setiap bahan di daftar harga punya baris stok (kosong sampai dicatat), supaya semua bahan bisa dicari.
  void ensureFabricStock() {
    for (final f in kPrices.fabricPerM.keys) {
      final ada = stock.any((e) => e.cat == 'Kain' && (e.name.toLowerCase() == f.toLowerCase() || e.name.toLowerCase().startsWith('${f.toLowerCase()} ')));
      if (!ada) stock.add(StockItem(f, 'Kain', 'm', 0, 0));
    }
  }
  static final AppStore I = AppStore._();

  String userName = 'Sari', userEmail = 'sari@email.com', userPhone = '';
  bool isAdmin = false;
  OrderDraft draft = OrderDraft();
  int _next = 151;
  final List<Notif> notifs = _seedNotifs();
  /// Notifikasi untuk admin (DP masuk, chat, stok menipis). Dibuat saat pertama dibuka.
  late final List<Notif> adminNotifs = _seedAdmin();
  int get adminUnread => adminNotifs.where((x) => !x.read).length;

  List<Notif> _seedAdmin() {
    final n = DateTime.now();
    return [
      for (final o in orders.where((o) => o.status == St.menungguVerifikasi))
        Notif('DP masuk', '${o.customer} mengirim bukti DP untuk ${o.title} (#${o.id}). Menunggu verifikasi.', n.subtract(const Duration(minutes: 20)), NKind.dp, orderId: o.id),
      for (final i in stock.where((e) => e.low))
        Notif('Stok menipis', '${i.name} tersisa ${i.qty} ${i.unit}.', n.subtract(const Duration(hours: 2)), NKind.warn),
    ];
  }

  void _adminNote(NKind k, String title, String body, [String? orderId]) {
    adminNotifs.insert(0, Notif(title, body, DateTime.now(), k, orderId: orderId));
  }

  /// Pelanggan mengirim pesan chat: tampilkan sebagai notifikasi admin.
  void customerMessage(Order? o, String text) {
    _adminNote(NKind.chat, 'Pesan baru dari $userName', o == null ? text : '${o.title} (#${o.id}): $text', o?.id);
    notifyListeners();
  }

  /// Dipakai layar pengaturan admin setelah mengubah data bersama.
  void refresh() => notifyListeners();

  /// Notifikasi milik satu pelanggan.
  List<Notif> notifsOf(String name) => notifs.where((x) => x.customer == name).toList();
  int get unreadCount => notifsOf(userName).where((x) => !x.read).length;

  /// Kirim notifikasi ke pemilik pesanan (siapa pun yang sedang masuk, termasuk saat admin yang bertindak).
  void _note(Order o, NKind k, String title, String body) {
    notifs.insert(0, Notif(title, body, DateTime.now(), k, orderId: o.id, customer: o.customer));
  }

  void markRead(Notif n) {
    n.read = true;
    notifyListeners();
  }

  // ---------- Chat pelanggan <-> admin (satu percakapan per pelanggan) ----------
  final Map<String, List<ChatMsg>> chats = {};
  List<ChatMsg> threadOf(String customer) => chats[customer] ?? const [];

  void sendChat(String customer, ChatMsg m) {
    (chats[customer] ??= []).add(m);
    // Balasan admin juga muncul sebagai notifikasi di sisi pelanggan.
    if (m.fromAdmin) {
      notifs.insert(0, Notif('Balasan dari admin', m.text.isNotEmpty ? m.text : (m.fileName ?? 'Berkas'), m.at, NKind.chat, customer: customer));
    }
    notifyListeners();
  }

  /// Pesan yang belum dibaca penerimanya: admin membaca pesan pelanggan, pelanggan membaca pesan admin.
  int unreadChat(String customer, {required bool asAdmin}) =>
      threadOf(customer).where((m) => !m.read && m.fromAdmin != asAdmin).length;

  int get adminChatUnread => chats.keys.fold<int>(0, (a, c) => a + unreadChat(c, asAdmin: true));

  void markChatRead(String customer, {required bool asAdmin}) {
    var changed = false;
    for (final m in threadOf(customer)) {
      if (!m.read && m.fromAdmin != asAdmin) {
        m.read = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void markAllRead() {
    for (final n in notifs) {
      n.read = true;
    }
    notifyListeners();
  }
  final Map<String, String> _users = {};

  final List<Order> orders = [
    Order(id: 'BK-0150', title: 'Hijab Sekolah', customer: 'Rina', product: 'Hijab', qty: 60, unit: 55000, status: St.menungguVerifikasi, created: '27 Nov',
        fabric: 'Voal', colors: 'Maroon, Biru dongker', detail: 'Voal · Maroon, Biru dongker', payMethod: 'Transfer bank BRI'),
    Order(id: 'BK-0147', title: 'Dasi Karyawan', customer: 'Sari', product: 'Dasi', qty: 30, unit: 45000, status: St.menungguDesain, created: '20 Nov',
        fabric: 'Polyester', colors: 'Biru dongker, Maroon', detail: 'Polyester · Biru dongker, Maroon', dpPaid: 675000, paidWeek: 3, payMethod: 'Transfer bank BRI'),
    Order(id: 'BK-0142', title: 'Seragam PKK', customer: 'Sari', product: 'Seragam', service: 'Bordir Saja', fabric: 'Bahan sendiri', qty: 48, unit: 8000,
        detail: 'Dada kiri · 8 cm · benang hitam dan kuning', bordirUnit: 8000, bordirSub: 'Dada kiri · 8 cm', positions: 'Dada kiri', threads: 'Hitam, kuning',
        status: St.dibordir, dpPaid: 192000, paidWeek: 2, operator: 'Wawa', created: '10 Nov', note: 'Logo di dada kiri, benang emas.', payMethod: 'Transfer bank BRI'),
    Order(id: 'BK-0139', title: 'Jaket angkatan', customer: 'Sari', product: 'Jaket', qty: 30, unit: 90000, status: St.diambil, dpPaid: 2700000, paidWeek: 1, operator: 'Rina', created: '28 Okt'),
    Order(id: 'BK-0131', title: 'Topi Komite', customer: 'Sari', product: 'Topi', qty: 100, unit: 27000, status: St.selesai, dpPaid: 2700000, paidWeek: 3, operator: 'Wawa', created: '2 Nov',
        fabric: 'Drill', colors: 'Hitam', detail: 'Drill · Hitam', payMethod: 'Transfer bank BRI'),
  ];

  final List<StockItem> stock = [
    StockItem('Drill hitam', 'Kain', 'm', 12, 30),
    StockItem('Polyester biru dongker', 'Kain', 'm', 38, 30),
    StockItem('Voal maroon', 'Kain', 'm', 0, 20),
    StockItem('Satin biru dongker', 'Kain', 'm', 25, 20),
    StockItem('Benang hitam', 'Benang bordir', 'cone', 6, 5),
    StockItem('Benang kuning', 'Benang bordir', 'cone', 2, 4),
    StockItem('Benang emas', 'Benang bordir', 'cone', 1, 3),
    StockItem('Strap logam topi', 'Aksesori', 'pcs', 150, 100),
    StockItem('Label etiket', 'Aksesori', 'pcs', 400, 200),
  ];

  // ---------- Akun ----------
  void login(String email) {
    final e = email.trim().toLowerCase();
    userEmail = e;
    isAdmin = e.contains('admin');
    if (isAdmin) {
      userName = 'Admin';
    } else if (_users.containsKey(e)) {
      userName = _users[e]!;
    } else {
      final p = e.split('@').first;
      userName = p.isEmpty ? 'Sari' : p[0].toUpperCase() + p.substring(1);
    }
    notifyListeners();
  }

  /// Isi data akun dari respons API (/login, /me).
  void applyUser(Map<String, dynamic> u) {
    userName = (u['name'] ?? '').toString();
    userEmail = (u['email'] ?? '').toString();
    userPhone = (u['phone'] ?? '').toString();
    isAdmin = u['role'] == 'admin';
    notifyListeners();
  }

  void register(String name, String email) => _users[email.trim().toLowerCase()] = name.trim();

  // ---------- Pelanggan ----------
  /// Ubah nama akun; pesanan lama ikut berganti pemilik agar tetap muncul di Lacak.
  void rename(String name) {
    final v = name.trim();
    if (v.isEmpty || v == userName) return;
    for (final o in orders) {
      if (o.customer == userName) o.customer = v;
    }
    _users[userEmail.toLowerCase()] = v;
    userName = v;
    notifyListeners();
  }

  /// Simpan perubahan profil (nama, email, nomor HP).
  void updateProfile({required String name, required String email, required String phone}) {
    rename(name);
    final e = email.trim();
    if (e.isNotEmpty && e != userEmail) {
      _users.remove(userEmail.toLowerCase());
      userEmail = e;
      _users[e.toLowerCase()] = userName;
    }
    userPhone = phone.trim();
    notifyListeners();
  }

  List<Order> get mine => orders.where((o) => o.customer == userName).toList();

  Order? get activeMine {
    for (final o in mine) {
      if (!o.isDone) return o;
    }
    return null;
  }

  String _today() {
    final n = DateTime.now();
    return '${n.day} ${kMonths[n.month - 1]}';
  }

  String _newId() => 'BK-${(_next++).toString().padLeft(4, '0')}';

  Order submitDraft({required bool proof, String? method, String? proofName, Uint8List? proofBytes}) {
    final d = draft;
    final o = Order(
      id: _newId(),
      title: d.jahit ? d.product : 'Bordir ${d.product}',
      customer: userName,
      product: d.product,
      service: d.service,
      fabric: d.jahit ? d.fabric : 'Bahan sendiri',
      colors: d.colors.join(', '),
      size: d.kind,
      bsize: d.bsize,
      note: d.note,
      qty: d.qty,
      unit: d.unit,
      bahanUnit: d.qty == 0 ? 0 : (d.bahanTotal / d.qty).round(),
      bahanRows: d.bahanRows,
      jahitUnit: d.jahitUnit,
      bordirUnit: d.bordirUnit,
      bahanSub: !d.jahit ? '' : (d.ownMaterial ? 'Bawa bahan sendiri' : '${d.fabric} · ${d.meterText}'),
      jahitSub: d.product,
      bordirSub: '${d.positions.join(', ')} · ${d.bsize}',
      hasDesign: d.hasDesign,
      withBordir: d.withBordir,
      detail: d.kind == 'bordir'
          ? '${d.positions.join(', ')} · ${d.bsize} · benang ${d.threads.join(' dan ').toLowerCase()}'
          : '${d.fabric} · ${d.colors.join(', ')}${d.withBordir ? ' · bordir ${d.bsize} (${d.positions.join(', ')})' : ''}',
      positions: d.positions.join(', '),
      sizeText: d.kind == 'bordir' ? '' : d.colors.expand((c) => (d.sizes[c] ?? const <String, int>{}).entries.where((e) => e.value > 0).map((e) => e.key)).toSet().join(', '),
      threads: d.threads.join(', ').toLowerCase(),
      payMethod: method ?? 'Transfer bank',
      status: proof ? St.menungguVerifikasi : St.menungguDp,
      created: _today(),
    );
    o.proofName = proofName;
    o.proofBytes = proofBytes;
    o.bordirText = d.text.trim();
    o.designName = d.designName;
    o.designBytes = d.designBytes;
    o.bordirName = d.bordirName;
    o.bordirBytes = d.bordirBytes;
    orders.insert(0, o);
    draft = OrderDraft();
    if (proof) _adminNote(NKind.dp, 'DP masuk', '${o.customer} mengirim bukti DP untuk ${o.title} (#${o.id}).', o.id);
    _note(o, NKind.dp, proof ? 'Bukti pembayaran terkirim' : 'Pesanan disimpan',
        proof ? '${o.title} (#${o.id}): admin akan memverifikasi maksimal 1 jam.' : '${o.title} (#${o.id}) menunggu DP. Bayar kapan saja untuk memulai produksi.');
    notifyListeners();
    return o;
  }

  void sendProof(Order o, {String? method, String? proofName, Uint8List? proofBytes}) {
    o.status = St.menungguVerifikasi;
    if (method != null) o.payMethod = method;
    o.proofName = proofName;
    o.proofBytes = proofBytes;
    _adminNote(NKind.dp, 'DP masuk', '${o.customer} mengirim bukti DP untuk ${o.title} (#${o.id}).', o.id);
    _note(o, NKind.dp, 'Bukti pembayaran terkirim', '${o.title} (#${o.id}): admin akan memverifikasi maksimal 1 jam.');
    notifyListeners();
  }

  // ---------- Admin ----------
  void verifyDp(Order o) {
    o.dpPaid = o.dp;
    o.paidWeek = 4;
    o.status = St.menungguDesain;
    _note(o, NKind.dp, 'DP terverifikasi', '${o.title} (#${o.id}) mulai diproses.');
    notifyListeners();
  }

  /// Tolak bukti DP: pelanggan diminta mengirim ulang.
  void rejectDp(Order o, String reason) {
    o.status = St.menungguDp;
    _note(o, NKind.warn, 'Bukti transfer ditolak', '${o.title} (#${o.id}): ${reason.isEmpty ? 'bukti kurang jelas, silakan kirim ulang.' : reason}');
    notifyListeners();
  }

  /// Pindah ke tahap [idx] (indeks pada Order.steps). Hanya untuk tahap setelah verifikasi DP.
  void setStage(Order o, int idx, {String note = '', bool notify = true}) {
    final base = o.kind == 'bordir' ? 4 : 3;
    final n = o.stepCount;
    if (idx >= n - 2) {
      o.status = St.selesai;
    } else if (idx >= base) {
      o.status = St.dibordir;
      o.prodStage = idx - base;
    } else {
      o.status = St.menungguDesain;
    }
    if (o.operator == '-') o.operator = 'Wawa';
    if (o.status == St.dibordir || o.status == St.selesai) _consumeStock(o);
    if (notify) {
      final extra = note.trim().isEmpty ? '' : ' ${note.trim()}';
      if (o.status == St.selesai) {
        _note(o, NKind.ready, 'Pesanan siap diambil', '${o.title} (#${o.id}) sudah selesai. Silakan ambil di toko.$extra');
      } else {
        _note(o, NKind.stage, 'Tahap berganti: ${o.steps[o.step.clamp(0, n - 1)]}', '${o.title} (#${o.id}) sekarang dalam tahap ${o.steps[o.step.clamp(0, n - 1)]}.$extra');
      }
    }
    notifyListeners();
  }

  /// Tambah foto progress pada tahap [stage] (indeks pada Order.steps); kosong = tahap yang sedang berjalan.
  void addPhotos(Order o, List<Uint8List> list, {int? stage, bool notify = true}) {
    if (list.isEmpty) return;
    final idx = (stage ?? o.step).clamp(0, o.stepCount - 1).toInt();
    (o.photosByStage[idx] ??= []).addAll(list);
    if (notify) {
      _note(o, NKind.photo, 'Foto progress baru',
          'Operator ${o.operator == '-' ? 'Wawa' : o.operator} mengirim ${list.length} foto di tahap ${o.steps[idx]} untuk ${o.title}.');
    }
    notifyListeners();
  }

  /// Tandai sisa pembayaran sudah diterima (pelunasan).
  void markPaid(Order o) {
    o.dpPaid = o.total;
    o.payoffPending = false;
    _note(o, NKind.dp, 'Pembayaran lunas', '${o.title} (#${o.id}): pembayaran sudah lunas. Terima kasih.');
    notifyListeners();
  }

  void approveDesign(Order o) {
    o.revisi = false;
    o.operator = 'Wawa';
    o.prodStage = 0;
    o.goodsReceived = true;
    o.status = St.dibordir;
    _consumeStock(o);
    _note(o, NKind.stage, 'Tahap berganti: ${o.prodSteps[0]}', '${o.title} (#${o.id}) sekarang dalam tahap ${o.prodSteps[0]}.');
    notifyListeners();
  }

  void requestRevision(Order o, [String reason = '']) {
    o.revisi = true;
    o.revisiNote = reason.trim();
    _note(o, NKind.warn, 'Desain perlu revisi',
        '${o.title} (#${o.id}): ${reason.trim().isEmpty ? 'admin meminta revisi desain.' : reason.trim()} Kirim desain baru lewat halaman Lacak.');
    notifyListeners();
  }

  /// Pelanggan mengirim desain revisi: admin meninjau lagi.
  void submitRevision(Order o, {required String name, Uint8List? bytes, bool bordir = false}) {
    if (bordir) {
      o.bordirName = name;
      o.bordirBytes = bytes;
    } else {
      o.designName = name;
      o.designBytes = bytes;
    }
    o.hasDesign = true;
    o.revisi = false;
    o.revisiNote = '';
    _adminNote(NKind.photo, 'Desain revisi masuk', '${o.customer} mengirim desain baru untuk ${o.title} (#${o.id}).', o.id);
    notifyListeners();
  }

  /// Pelanggan mengirim bukti pelunasan; admin yang mengonfirmasi lunas.
  void sendPayoff(Order o, {String? method, String? name, Uint8List? bytes}) {
    o.payoffPending = true;
    o.payoffName = name;
    o.payoffBytes = bytes;
    if (method != null) o.payMethod = method;
    _adminNote(NKind.dp, 'Pelunasan masuk', '${o.customer} mengirim bukti pelunasan untuk ${o.title} (#${o.id}).', o.id);
    _note(o, NKind.dp, 'Bukti pelunasan terkirim', '${o.title} (#${o.id}): admin akan memverifikasi pelunasanmu.');
    notifyListeners();
  }

  /// Lanjut ke tahap produksi berikutnya; jika sudah tahap terakhir, tandai selesai.
  void advanceStage(Order o) {
    if (o.prodStage < o.prodSteps.length - 1) {
      o.prodStage++;
      _note(o, NKind.stage, 'Tahap berganti: ${o.prodSteps[o.prodStage]}', '${o.title} (#${o.id}) sekarang dalam tahap ${o.prodSteps[o.prodStage]}.');
      notifyListeners();
    } else {
      markDone(o);
    }
  }

  void markDone(Order o) {
    o.status = St.selesai;
    _note(o, NKind.ready, 'Pesanan siap diambil', '${o.title} (#${o.id}) sudah selesai. Silakan ambil di toko.');
    notifyListeners();
  }

  void markPickedUp(Order o) {
    o.dpPaid = o.total;
    o.paidWeek = 4;
    o.status = St.diambil;
    notifyListeners();
  }

  void addAdminOrder({required String customer, required String product, required String bsize, required int qty}) {
    final o = Order(
      id: _newId(),
      title: product,
      customer: customer,
      product: product,
      service: 'Bordir Saja',
      fabric: 'Bahan sendiri',
      bsize: bsize,
      qty: qty,
      unit: kPrices.bordir[bsize] ?? kPrices.bordirOther,
      bordirUnit: kPrices.bordir[bsize] ?? kPrices.bordirOther,
      bordirSub: bsize,
      status: St.menungguDesain,
      created: _today(),
      paidWeek: 4,
    );
    o.dpPaid = o.dp;
    orders.insert(0, o);
    notifyListeners();
  }

  // ---------- Stok: semua perubahan dicatat di riwayat ----------
  void _log(StockItem i, String kind, int delta, String reason) =>
      i.history.insert(0, StockMove(DateTime.now(), kind, reason, delta, i.qty));

  void _alertStock(StockItem i, bool wasLow) {
    if (i.notify && i.low && !wasLow) {
      _adminNote(NKind.warn, i.empty ? 'Stok habis' : 'Stok menipis', i.empty ? '${i.name} habis.' : '${i.name} tersisa ${i.qty} ${i.unit}.');
    }
  }

  void stockIn(StockItem i, int n, String reason) {
    if (n <= 0) return;
    i.qty += n;
    _log(i, 'Stok masuk', n, reason);
    notifyListeners();
  }

  void stockOut(StockItem i, int n, String reason, {bool refresh = true}) {
    if (n <= 0) return;
    final wasLow = i.low;
    final used = n > i.qty ? i.qty : n;
    i.qty -= used;
    _log(i, 'Stok keluar', -used, reason);
    _alertStock(i, wasLow);
    if (refresh) notifyListeners();
  }

  /// Koreksi: samakan stok dengan hasil hitung fisik.
  void stockCorrect(StockItem i, int newQty, String reason) {
    final wasLow = i.low;
    final delta = newQty - i.qty;
    if (delta == 0) return;
    i.qty = newQty < 0 ? 0 : newQty;
    _log(i, 'Koreksi', delta, reason);
    _alertStock(i, wasLow);
    notifyListeners();
  }

  void setStockMin(StockItem i, int v) {
    i.min = v < 0 ? 0 : v;
    notifyListeners();
  }

  void setStockNotify(StockItem i, bool v) {
    i.notify = v;
    notifyListeners();
  }

  StockItem addStockItem(String name, String cat, String unit, int qty, int min) {
    final i = StockItem(name, cat, unit, qty, min);
    if (qty > 0) i.history.add(StockMove(DateTime.now(), 'Stok masuk', 'Stok awal', qty, qty));
    stock.add(i);
    notifyListeners();
    return i;
  }

  /// Saat produksi dimulai, kain dan benang yang dipakai pesanan dikurangi dari stok.
  /// Kain: meter pesanan dibagi rata ke warna yang cocok. Benang (Bordir saja): 1 cone per 60 pcs.
  void _consumeStock(Order o) {
    if (o.stockUsed) return;
    o.stockUsed = true;
    final why = 'Dipakai pesanan #${o.id}';
    if (o.kind != 'bordir' && o.bahanRows.isNotEmpty) {
      final meters = o.bahanRows.fold<double>(0, (a, r) => a + r.qty * r.meters);
      final cols = o.colors.split(',').map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toList();
      final items = stock
          .where((e) => e.cat == 'Kain' && e.name.toLowerCase().contains(o.fabric.toLowerCase()) && (cols.isEmpty || cols.any((c) => e.name.toLowerCase().contains(c))))
          .toList();
      if (items.isNotEmpty) {
        final per = (meters / items.length).ceil();
        for (final i in items) {
          stockOut(i, per, why, refresh: false);
        }
      }
    }
    if (o.kind == 'bordir' && o.threads.isNotEmpty) {
      final cones = (o.qty / 60).ceil().clamp(1, 999).toInt();
      for (final c in o.threads.split(',').map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty)) {
        for (final i in stock.where((e) => e.cat == 'Benang bordir' && e.name.toLowerCase() == 'benang $c')) {
          stockOut(i, cones, why, refresh: false);
        }
      }
    }
  }

  // ---------- Ringkasan ----------
  int get income => orders.fold(0, (a, o) => a + o.dpPaid);
  int get receivable => orders.where((o) => o.dpPaid > 0 && o.remaining > 0).fold(0, (a, o) => a + o.remaining);
  int get activeCount => orders.where((o) => !o.isDone).length;
  List<Order> get pendingVerify => orders.where((o) => o.status == St.menungguVerifikasi).toList();
  int get needsAction => pendingVerify.length + orders.where((o) => o.status == St.menungguDesain).length;

  List<int> get weekly {
    final w = [0, 0, 0, 0];
    for (final o in orders) {
      if (o.paidWeek >= 1 && o.paidWeek <= 4) w[o.paidWeek - 1] += o.dpPaid;
    }
    return w;
  }
}
