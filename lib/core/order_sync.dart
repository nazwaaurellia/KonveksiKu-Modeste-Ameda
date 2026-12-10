import 'dart:typed_data';
import 'api.dart';
import 'store.dart';
import 'report_sync.dart';
import 'stock_sync.dart';

Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _ml(dynamic v) => v is List ? [for (final e in v) _m(e)] : <Map<String, dynamic>>[];

/// Pesanan dari/ke server. Pelanggan: daftar, buat, bukti DP, pelunasan, kirim desain revisi.
class OrderSync {
  static final Map<String, Uint8List> _cache = {};
  static final Set<String> _skip = {}; // berkas yang bukan gambar (jangan diunduh berulang)

  static St _status(String? s) => switch (s) {
        'menunggu_verifikasi' => St.menungguVerifikasi,
        'menunggu_desain' => St.menungguDesain,
        'dibordir' => St.dibordir,
        'selesai' => St.selesai,
        'diambil' => St.diambil,
        _ => St.menungguDp,
      };

  static String _date(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal() ?? DateTime.now();
    return '${d.day} ${kMonths[d.month - 1]}';
  }

  /// Minggu ke berapa dalam bulan (1 sampai 4), dari tanggal pesanan dibuat.
  static int _week(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal() ?? DateTime.now();
    return (((d.day - 1) ~/ 7) + 1).clamp(1, 4).toInt();
  }

  static bool _looksImage(Uint8List b) {
    if (b.length < 12) return false;
    final png = b[0] == 0x89 && b[1] == 0x50;
    final jpg = b[0] == 0xFF && b[1] == 0xD8;
    final webp = b[0] == 0x52 && b[1] == 0x49 && b[8] == 0x57; // RIFF....WEBP
    final gif = b[0] == 0x47 && b[1] == 0x49;
    return png || jpg || webp || gif;
  }

  /// Ubah satu pesanan dari JSON API menjadi objek [Order] yang dipakai layar.
  static Order fromJson(Map<String, dynamic> j) {
    final qty = (j['qty'] as num).toInt();
    final total = (j['total'] as num).toInt();
    final product = '${j['product']}';
    final jahit = j['service'] == 'Jahit Baju';
    final own = j['own_material'] == true;
    final rows = [
      for (final i in _ml(j['items']))
        BahanRow('${i['size']}', '${i['fabric']}', (i['qty'] as num).toInt(), (i['meters'] as num).toDouble(), (i['price_per_m'] as num).toInt()),
    ];
    final m = kPrices.meters[product] ?? 1.5;
    final mText = '±${m.toString().replaceAll('.0', '').replaceAll('.', ',')} m per pcs';
    final files = _ml(j['files']);
    final pays = _ml(j['payments']);

    final o = Order(
      id: '${j['code']}',
      title: '${j['title']}',
      customer: '${j['customer_name'] ?? AppStore.I.userName}',
      product: product,
      qty: qty,
      unit: qty == 0 ? 0 : (total / qty).round(),
      status: _status(j['status'] as String?),
      created: _date(j['created_at'] as String?),
      service: '${j['service']}',
      fabric: '${j['fabric'] ?? ''}',
      colors: '${j['colors'] ?? ''}',
      size: '${j['kind'] ?? ''}',
      bsize: '${j['bsize'] ?? ''}',
      note: '${j['note'] ?? ''}',
      dpPaid: (j['paid'] as num?)?.toInt() ?? 0,
      paidWeek: ((j['paid'] as num?)?.toInt() ?? 0) > 0 ? _week(j['created_at'] as String?) : 0,
      revisi: j['revisi'] == true,
      hasDesign: j['has_design'] == true,
      operator: '${j['operator'] ?? '-'}',
      detail: '${j['detail'] ?? ''}',
      withBordir: j['with_bordir'] == true,
      prodStage: (j['prod_stage'] as num?)?.toInt() ?? 0,
      bahanUnit: (j['bahan_unit'] as num?)?.toInt() ?? 0,
      jahitUnit: (j['jahit_unit'] as num?)?.toInt() ?? 0,
      bordirUnit: (j['bordir_unit'] as num?)?.toInt() ?? 0,
      bahanSub: !jahit ? '' : (own ? 'Bawa bahan sendiri' : '${j['fabric']} · $mText'),
      jahitSub: product,
      bordirSub: '${j['positions'] ?? ''} · ${j['bsize'] ?? ''}',
      bahanRows: rows,
      positions: '${j['positions'] ?? ''}',
      threads: '${j['threads'] ?? ''}',
      payMethod: '${j['pay_method'] ?? 'Transfer bank'}',
      sizeText: '${j['size_text'] ?? ''}',
    );
    o.apiId = (j['id'] as num).toInt();
    o.serverTotal = total;
    o.bordirText = '${j['bordir_text'] ?? ''}';
    o.revisiNote = '${j['revisi_note'] ?? ''}';
    o.goodsReceived = j['goods_received'] == true;
    o.payoffPending = j['payoff_pending'] == true;
    o.filesMeta = files;
    o.paymentsMeta = pays;
    for (final f in files) {
      if (f['kind'] == 'design') o.designName = '${f['name']}';
      if (f['kind'] == 'bordir') o.bordirName = '${f['name']}';
    }
    for (final p in pays) {
      if (p['proof_url'] == null) continue;
      if (p['type'] == 'dp') o.proofName = 'bukti-dp';
      if (p['type'] == 'pelunasan') o.payoffName = 'bukti-pelunasan';
    }
    return o;
  }

  // ---------- Pelanggan ----------
  /// Samakan daftar pesanan di aplikasi dengan data server. Objek lama dipertahankan
  /// (diperbarui di tempat) supaya layar yang sedang terbuka ikut berubah dan gambar tidak diunduh ulang.
  static void _merge(dynamic list) {
    final s = AppStore.I;
    final fresh = [for (final e in _ml(list)) fromJson(e)];
    final old = {for (final x in s.orders) x.apiId: x};
    final merged = <Order>[];
    for (final n in fresh) {
      final cur = old[n.apiId];
      if (cur == null) {
        merged.add(n);
      } else {
        cur.updateFrom(n);
        merged.add(cur);
      }
    }
    s.orders
      ..clear()
      ..addAll(merged);
    s.refresh();
  }

  static Future<void> _fetchAll() async {
    for (final o in List<Order>.of(AppStore.I.orders)) {
      final review = o.status == St.menungguVerifikasi || o.status == St.menungguDesain || o.payoffPending;
      try {
        await fetchFiles(o, all: review);
      } catch (_) {}
    }
  }

  /// Pelanggan: muat pesanan milik pelanggan yang sedang masuk.
  static Future<void> loadMine() async {
    _merge(await Api.I.get('/orders'));
    await _fetchAll();
  }

  /// Admin: muat semua pesanan.
  static Future<void> loadAll() async {
    _merge(await Api.I.get('/admin/orders'));
    await _fetchAll();
  }

  /// Unduh gambar milik pesanan (foto progress; dengan [all] juga desain dan bukti bayar).
  static Future<void> fetchFiles(Order o, {bool all = false}) async {
    var changed = false;
    Future<Uint8List?> get(String path) async {
      var b = _cache[path];
      if (b == null) {
        if (_skip.contains(path)) return null;
        try {
          b = await Api.I.getBytes(path);
        } catch (_) {
          return null;
        }
        if (!_looksImage(b)) {
          _skip.add(path);
          return null;
        }
        _cache[path] = b;
      }
      return b;
    }

    for (final f in o.filesMeta) {
      final kind = f['kind'];
      if (kind != 'progress' && !all) continue;
      final b = await get('/order-files/${f['id']}');
      if (b == null) continue;
      changed = true;
      if (kind == 'progress') {
        final st = (f['stage'] as num?)?.toInt() ?? o.step;
        final list = (o.photosByStage[st] ??= []);
        if (!list.any((x) => identical(x, b))) list.add(b);
      } else if (kind == 'design') {
        o.designBytes = b;
      } else if (kind == 'bordir') {
        o.bordirBytes = b;
      }
    }
    if (all) {
      for (final p in o.paymentsMeta) {
        if (p['proof_url'] == null) continue;
        final b = await get('/payments/${p['id']}/proof');
        if (b == null) continue;
        changed = true;
        if (p['type'] == 'dp') o.proofBytes = b;
        if (p['type'] == 'pelunasan') o.payoffBytes = b;
      }
    }
    if (changed) AppStore.I.refresh();
  }

  static Order _replace(dynamic json) {
    final s = AppStore.I;
    final n = fromJson(_m(json));
    final i = s.orders.indexWhere((x) => x.apiId == n.apiId);
    final Order o;
    if (i >= 0) {
      o = s.orders[i]..updateFrom(n);
    } else {
      o = n;
      s.orders.insert(0, o);
    }
    s.refresh();
    fetchFiles(o, all: AppStore.I.isAdmin);
    if (s.isAdmin) ReportSync.loadDashboard().catchError((_) {}); // angka pemasukan ikut berubah
    return o;
  }

  /// Buat pesanan dari isian form ([AppStore.draft]). Harga dihitung ulang oleh server.
  static Future<Order> submit({String? method, String? proofName, Uint8List? proofBytes}) async {
    final s = AppStore.I;
    final d = s.draft;
    String b(bool v) => v ? '1' : '0';
    final f = <String, String>{
      'service': d.service,
      'product': d.product,
      'fabric': d.fabric,
      'bsize': d.bsize,
      'bordir': b(d.bordir),
      'has_design': b(d.hasDesign),
      'own_material': b(d.ownMaterial),
      'item_qty': '${d.itemQty}',
      if (d.note.trim().isNotEmpty) 'note': d.note.trim(),
      if (d.text.trim().isNotEmpty) 'text': d.text.trim(),
      if (method != null) 'method': method,
    };
    final colors = d.colors.toList();
    for (var i = 0; i < colors.length; i++) {
      f['colors[$i]'] = colors[i];
      (d.sizes[colors[i]] ?? const <String, int>{}).forEach((size, q) {
        if (q > 0) f['sizes[${colors[i]}][$size]'] = '$q';
      });
    }
    final pos = d.positions.toList(), thr = d.threads.toList();
    for (var i = 0; i < pos.length; i++) {
      f['positions[$i]'] = pos[i];
    }
    for (var i = 0; i < thr.length; i++) {
      f['threads[$i]'] = thr[i];
    }
    final files = <ApiUpload>[
      if (proofBytes != null) ApiUpload('proof', proofBytes, proofName ?? 'bukti.jpg'),
      if (d.designRaw != null) ApiUpload('design', d.designRaw!, d.designName ?? 'desain.png'),
      if (d.bordirRaw != null) ApiUpload('bordir_file', d.bordirRaw!, d.bordirName ?? 'bordir.png'),
    ];
    final o = _replace(await Api.I.postMultipart('/orders', f, files));
    s.draft = OrderDraft();
    s.refresh();
    return o;
  }

  /// Kirim bukti DP untuk pesanan yang sudah ada.
  static Future<Order> sendProof(Order o, {String? method, required String name, required Uint8List bytes}) async =>
      _replace(await Api.I.postMultipart('/orders/${o.apiId}/payments', {if (method != null) 'method': method}, [ApiUpload('proof', bytes, name)]));

  /// Kirim bukti pelunasan.
  static Future<Order> sendPayoff(Order o, {String? method, required String name, required Uint8List bytes}) async =>
      _replace(await Api.I.postMultipart('/orders/${o.apiId}/payoff', {if (method != null) 'method': method}, [ApiUpload('proof', bytes, name)]));

  /// Kirim desain baru atau revisi.
  static Future<Order> revision(Order o, {required String name, required Uint8List bytes, bool bordir = false}) async =>
      _replace(await Api.I.postMultipart('/orders/${o.apiId}/revision', {}, [ApiUpload(bordir ? 'bordir_file' : 'design', bytes, name)]));

  // ---------- Admin ----------
  static Map<String, dynamic> _pending(Order o, String type) {
    for (final p in o.paymentsMeta.reversed) {
      if (p['status'] == 'pending' && p['type'] == type) return p;
    }
    throw ApiException('Tidak ada pembayaran $type yang menunggu verifikasi');
  }

  static String _b(bool v) => v ? '1' : '0';

  /// Setujui bukti DP.
  static Future<Order> verifyDp(Order o) async =>
      _replace(await Api.I.post('/admin/payments/${_pending(o, 'dp')['id']}/verify'));

  /// Tolak bukti DP, pelanggan diminta kirim ulang.
  static Future<Order> rejectDp(Order o, String reason) async =>
      _replace(await Api.I.post('/admin/payments/${_pending(o, 'dp')['id']}/reject', {'reason': reason.trim()}));

  static Future<Order> approveDesign(Order o) async {
    final r = _replace(await Api.I.post('/admin/orders/${o.apiId}/approve-design'));
    StockSync.load().catchError((_) {}); // server mengurangi stok bahan pesanan
    return r;
  }

  static Future<Order> requestRevision(Order o, String reason) async =>
      _replace(await Api.I.post('/admin/orders/${o.apiId}/request-revision', {'reason': reason.trim()}));

  /// Pindah ke tahap [idx] (indeks pada Order.steps).
  static Future<Order> setStage(Order o, int idx, {String note = '', bool notify = true}) async {
    final r = _replace(await Api.I.post('/admin/orders/${o.apiId}/stage', {'stage': idx, 'note': note.trim(), 'notify': notify}));
    StockSync.load().catchError((_) {}); // pindah tahap juga bisa memicu pengurangan stok
    return r;
  }

  /// Foto progress per tahap: tahap -> daftar isi gambar.
  static Future<Order> addPhotos(Order o, Map<int, List<Uint8List>> byStage, {bool notify = true}) async {
    var res = o;
    for (final e in byStage.entries) {
      if (e.value.isEmpty) continue;
      final fields = {'stage': '${e.key}', 'notify': _b(notify)};
      final files = [for (var i = 0; i < e.value.length; i++) ApiUpload('photos[$i]', e.value[i], 'foto-$i.jpg')];
      res = _replace(await Api.I.postMultipart('/admin/orders/${o.apiId}/photos', fields, files));
    }
    return res;
  }

  /// Konfirmasi pelunasan atau tandai lunas (sisa dicatat tunai).
  static Future<Order> markPaid(Order o) async => _replace(await Api.I.post('/admin/orders/${o.apiId}/mark-paid'));

  static Future<Order> markPickedUp(Order o) async => _replace(await Api.I.post('/admin/orders/${o.apiId}/picked-up'));

  /// Pesanan bordir untuk pelanggan yang datang ke toko (tanpa akun). DP dianggap tunai.
  static Future<Order> createWalkIn({required String customer, required String product, required String bsize, required int qty}) async =>
      _replace(await Api.I.post('/admin/orders', {'customer': customer, 'product': product, 'bsize': bsize, 'qty': qty}));
}
