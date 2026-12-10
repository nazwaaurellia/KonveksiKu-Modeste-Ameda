import 'api.dart';
import 'store.dart';

Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// Stok dari/ke server (khusus admin). Semua perubahan stok dicatat dan dihitung oleh server.
class StockSync {
  static void _apply(StockItem it, Map<String, dynamic> j) {
    it
      ..apiId = (j['id'] as num).toInt()
      ..name = '${j['name']}'
      ..cat = '${j['cat']}'
      ..unit = '${j['unit']}'
      ..qty = (j['qty'] as num).toInt()
      ..min = (j['min'] as num).toInt()
      ..notify = j['notify'] == true;
    // Daftar stok tidak membawa riwayat; riwayat hanya ada di detail satu barang.
    if (j['history'] is List) {
      it.history
        ..clear()
        ..addAll([
          for (final h in (j['history'] as List).map(_m))
            StockMove(
              DateTime.tryParse('${h['at']}')?.toLocal() ?? DateTime.now(),
              '${h['kind']}',
              '${h['reason']}',
              (h['delta'] as num).toInt(),
              (h['after'] as num).toInt(),
              note: h['note'] == null ? '' : '${h['note']}',
              orderCode: h['order_code'] == null ? '' : '${h['order_code']}',
            ),
        ]);
      it.historyLoaded = true;
    }
  }

  /// Muat seluruh daftar stok. Objek yang sudah ada dipakai ulang, jadi layar yang terbuka ikut berubah.
  static Future<void> load() async {
    final s = AppStore.I;
    final list = await Api.I.get('/admin/stock') as List;
    final byId = {for (final i in s.stock) if (i.apiId != 0) i.apiId: i};
    final next = <StockItem>[];
    for (final raw in list) {
      final j = _m(raw);
      final id = (j['id'] as num).toInt();
      final it = byId[id] ?? StockItem('', 'Kain', 'm', 0, 0);
      _apply(it, j);
      next.add(it);
    }
    s.stock
      ..clear()
      ..addAll(next);
    s.refresh();
  }

  /// Muat satu barang beserta riwayatnya.
  static Future<void> loadOne(StockItem it) async {
    _apply(it, _m(await Api.I.get('/admin/stock/${it.apiId}')));
    AppStore.I.refresh();
  }

  static void _done(StockItem it, dynamic res) {
    _apply(it, _m(res));
    AppStore.I.refresh();
  }

  /// Tambah barang baru ([qty] > 0 dicatat sebagai "Stok awal").
  static Future<StockItem> add(String name, String cat, String unit, int qty, int min) async {
    final res = _m(await Api.I.post('/admin/stock', {'name': name, 'cat': cat, 'unit': unit, 'qty': qty, 'min': min}));
    final it = StockItem('', cat, unit, 0, 0);
    _apply(it, res);
    final s = AppStore.I;
    s.stock.add(it);
    s.refresh();
    return it;
  }

  /// Stok masuk. [reason]: Pembelian atau Dikembalikan.
  static Future<void> stockIn(StockItem it, int qty, String reason) async =>
      _done(it, await Api.I.post('/admin/stock/${it.apiId}/in', {'qty': qty, 'reason': reason}));

  /// Stok keluar. "Dipakai pesanan" wajib membawa [orderApiId]; "Rusak" boleh membawa [note].
  static Future<void> stockOut(StockItem it, int qty, String reason, {int? orderApiId, String note = ''}) async =>
      _done(it, await Api.I.post('/admin/stock/${it.apiId}/out', {
        'qty': qty,
        'reason': reason,
        if (reason == 'Dipakai pesanan' && orderApiId != null) 'order_id': orderApiId,
        if (reason == 'Rusak' && note.trim().isNotEmpty) 'note': note.trim(),
      }));

  /// Koreksi: samakan stok dengan hasil hitung fisik.
  static Future<void> correct(StockItem it, int qty, String reason) async =>
      _done(it, await Api.I.post('/admin/stock/${it.apiId}/correct', {'qty': qty, 'reason': reason}));

  static Future<void> setMin(StockItem it, int v) async =>
      _done(it, await Api.I.put('/admin/stock/${it.apiId}', {'min': v < 0 ? 0 : v}));

  static Future<void> setNotify(StockItem it, bool v) async =>
      _done(it, await Api.I.put('/admin/stock/${it.apiId}', {'notify': v}));
}
