import 'dart:typed_data';
import 'api.dart';
import 'shop_info.dart';
import 'store.dart';
import 'stock_sync.dart';

Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List _l(dynamic v) => v is List ? v : const [];

/// Menyelaraskan kPrices, kPay, dan kShop dengan server.
/// Data dibaca dari GET /settings; perubahan admin dikirim ke API lalu diisi ulang dari respons server.
class SettingsSync {
  static String? _qrisUrl;

  /// Ambil semua pengaturan (harga, toko, pembayaran). Dipanggil setelah masuk.
  static Future<void> load() async => apply(await Api.I.get('/settings'));

  /// Isi data lokal dari respons server (boleh hanya sebagian kunci).
  static Future<void> apply(dynamic json) async {
    final j = _m(json);

    if (j.containsKey('fabrics')) {
      kPrices.fabricPerM
        ..clear()
        ..addAll({for (final e in _m(j['fabrics']).entries) e.key: (e.value as num).round()});
    }
    if (j.containsKey('products')) {
      final p = _m(j['products']);
      kPrices.sewFee
        ..clear()
        ..addAll({for (final e in p.entries) e.key: (_m(e.value)['sew_fee'] as num).round()});
      kPrices.meters
        ..clear()
        ..addAll({for (final e in p.entries) e.key: (_m(e.value)['default_meters'] as num).toDouble()});
    }
    if (j.containsKey('size_meters')) {
      kPrices.sizeMeters
        ..clear()
        ..addAll({
          for (final e in _m(j['size_meters']).entries)
            e.key: {for (final s in _m(e.value).entries) s.key: (s.value as num).toDouble()},
        });
    }
    if (j.containsKey('bordir')) {
      kPrices.bordir
        ..clear()
        ..addAll({for (final e in _m(j['bordir']).entries) e.key: (e.value as num).round()});
    }
    if (j['bordir_other'] is num) kPrices.bordirOther = (j['bordir_other'] as num).round();

    if (j['shop'] is Map) _applyShop(_m(j['shop']));
    if (j['payment'] is Map) await _applyPayment(_m(j['payment']));

    AppStore.I.ensureFabricStock();
    AppStore.I.refresh();
  }

  static void _applyShop(Map<String, dynamic> s) {
    kShop
      ..name = '${s['name'] ?? kShop.name}'
      ..address = '${s['address'] ?? kShop.address}'
      ..sameEveryDay = s['same_every_day'] == true
      ..openMin = (s['open_min'] as num?)?.toInt() ?? kShop.openMin
      ..closeMin = (s['close_min'] as num?)?.toInt() ?? kShop.closeMin
      ..tempClosed = s['temp_closed'] == true;
    final days = _l(s['days']);
    for (var i = 0; i < 7 && i < days.length; i++) {
      final d = _m(days[i]);
      kShop.days[i] = DayHours(
        open: d['open'] == true,
        openMin: (d['open_min'] as num?)?.toInt() ?? 420,
        closeMin: (d['close_min'] as num?)?.toInt() ?? 1020,
      );
    }
  }

  static Future<void> _applyPayment(Map<String, dynamic> p) async {
    kPay.holder = '${p['holder'] ?? kPay.holder}';
    kPay.banks
      ..clear()
      ..addAll({for (final e in _m(p['banks']).entries) e.key: '${e.value}'});
    kPay.bankOn
      ..clear()
      ..addAll(_l(p['banks_on']).map((e) => '$e'));
    kPay.wallets
      ..clear()
      ..addAll({for (final e in _m(p['wallets']).entries) e.key: '${e.value}'});
    kPay.walletOn
      ..clear()
      ..addAll(_l(p['wallets_on']).map((e) => '$e'));
    kPay.qrisOn = p['qris_on'] == true;

    final url = p['qris_url'] as String?;
    if (url == null) {
      kPay.qrisBytes = null;
      _qrisUrl = null;
    } else if (url != _qrisUrl) {
      try {
        kPay.qrisBytes = await Api.I.getBytes('/qris');
        _qrisUrl = url;
      } catch (_) {
        // gambar gagal diunduh: pakai gambar bawaan dulu
      }
    }
  }

  // ---------- Simpan (admin) ----------
  static Future<void> savePrices({
    required Map<String, int> sew,
    required Map<String, int> fab,
    required Map<String, int> bor,
    required int other,
  }) async {
    await apply(await Api.I.put('/admin/prices', {'sew_fee': sew, 'fabrics': fab, 'bordir': bor, 'bordir_other': other}));
    // Server menambah baris stok untuk bahan baru di daftar harga.
    StockSync.load().catchError((_) {});
  }

  static Future<void> saveSizes(Map<String, Map<String, double>> sizes) async =>
      apply(await Api.I.put('/admin/size-meters', {'sizes': sizes}));

  static Future<void> saveShop({
    required String name,
    required String address,
    required bool same,
    required int openMin,
    required int closeMin,
    required List<DayHours> days,
    required bool closed,
  }) async {
    final r = await Api.I.put('/admin/settings/shop', {
      'name': name,
      'address': address,
      'same_every_day': same,
      'open_min': openMin,
      'close_min': closeMin,
      'days': [for (final d in days) {'open': d.open, 'open_min': d.openMin, 'close_min': d.closeMin}],
      'temp_closed': closed,
    });
    _applyShop(_m(r));
    AppStore.I.refresh();
  }

  static Future<void> setShopOpen(bool open) async {
    final r = await Api.I.post('/admin/settings/shop/open', {'open': open});
    _applyShop(_m(r));
    AppStore.I.refresh();
  }

  /// Kirim pengaturan pembayaran (rekening, e-wallet, QRIS on/off) dari kPay.
  static Future<void> savePay() async {
    await Api.I.put('/admin/settings/payment', {
      'holder': kPay.holder,
      'banks': kPay.banks,
      'banks_on': kPay.bankOn.toList(),
      'wallets': kPay.wallets,
      'wallets_on': kPay.walletOn.toList(),
      'qris_on': kPay.qrisOn,
    });
  }

  static Future<void> uploadQris(String filename, Uint8List bytes) async {
    final r = await Api.I.postFile('/admin/settings/payment/qris', 'file', bytes, filename);
    await _applyPayment(_m(r));
    AppStore.I.refresh();
  }

  static Future<void> deleteQris() async {
    final r = await Api.I.delete('/admin/settings/payment/qris');
    await _applyPayment(_m(r));
    AppStore.I.refresh();
  }
}
