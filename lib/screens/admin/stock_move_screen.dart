import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/stock_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Catat stok masuk atau stok keluar untuk satu barang.
class StockMoveScreen extends StatefulWidget {
  final StockItem item;
  final bool incoming;
  const StockMoveScreen(this.item, {required this.incoming, super.key});
  @override
  State<StockMoveScreen> createState() => _StockMoveScreenState();
}

class _StockMoveScreenState extends State<StockMoveScreen> {
  late StockItem item = widget.item;
  int amount = 1;
  late String reason = widget.incoming ? 'Pembelian' : 'Dipakai pesanan';
  Order? order; // pesanan yang memakai bahan (khusus "Dipakai pesanan")
  final note = TextEditingController(); // catatan (khusus "Rusak")
  bool busy = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  /// Pesanan yang belum diambil, terbaru di atas. Hanya pesanan yang sudah ada di server.
  List<Order> get _orders => [
        for (final o in AppStore.I.orders)
          if (o.apiId != 0 && o.status != St.diambil) o
      ];

  Future<void> _pickOrder() async {
    final list = _orders;
    if (list.isEmpty) return toast(context, 'Belum ada pesanan');
    final picked = await showModalBottomSheet<Order>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .7),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
            Text('Pilih pesanan', style: h(20)),
            const SizedBox(height: 8),
            for (final o in list)
              ListTile(
                title: Text('${o.id} · ${o.title}', style: t(14, w: FontWeight.w700)),
                subtitle: Text(o.customer, style: t(12, color: C.muted)),
                onTap: () => Navigator.pop(context, o),
              ),
          ]),
        ),
      ),
    );
    if (picked != null) setState(() => order = picked);
  }

  bool get inc => widget.incoming;
  int get after => inc ? item.qty + amount : (item.qty - amount).clamp(0, 1 << 30).toInt();

  Future<void> _change() async {
    final s = AppStore.I;
    final picked = await showModalBottomSheet<StockItem>(
      context: context,
      backgroundColor: C.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          Text('Pilih barang', style: h(20)),
          const SizedBox(height: 8),
          for (final i in s.stock)
            ListTile(
              title: Text(i.name, style: t(14, w: FontWeight.w700)),
              subtitle: Text('Stok ${i.qty} ${i.unit}', style: t(12, color: C.muted)),
              trailing: stockTagText(i),
              onTap: () => Navigator.pop(context, i),
            ),
        ]),
      ),
    );
    if (picked != null) setState(() {
      item = picked;
      amount = 1;
    });
  }

  Widget stockTagText(StockItem i) => Text(i.status, style: t(12, color: i.untracked ? C.muted : (i.empty ? C.red : (i.low ? C.brown : C.green)), w: FontWeight.w800));

  Future<void> _typeAmount() async {
    final v = await askText(context, inc ? 'Jumlah masuk' : 'Jumlah keluar', 'Jumlah (${item.unit})', initial: '$amount');
    final n = v == null ? null : parseNum(v);
    if (n != null && n > 0) setState(() => amount = inc ? n : (n > item.qty ? item.qty : n));
  }

  Future<void> _save() async {
    if (busy) return;
    if (amount <= 0) return toast(context, 'Isi jumlah dulu');
    if (!inc && reason == 'Dipakai pesanan' && order == null) return toast(context, 'Pilih pesanan yang memakai bahan ini');
    setState(() => busy = true);
    try {
      if (inc) {
        await StockSync.stockIn(item, amount, reason);
      } else {
        await StockSync.stockOut(item, amount, reason, orderApiId: order?.apiId, note: note.text);
      }
      if (!mounted) return;
      toast(context, inc ? 'Stok masuk dicatat' : 'Stok keluar dicatat');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStore.I;
    final max = inc ? 1 << 30 : item.qty;
    if (!inc && amount > item.qty) amount = item.qty;
    final low = after < item.min;
    return Screen(
      title: inc ? 'Catat stok masuk' : 'Catat stok keluar',
      back: true,
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        Btn(busy ? 'Menyimpan...' : (inc ? 'Simpan stok masuk' : 'Simpan stok keluar'), (busy || (!inc && item.qty == 0)) ? null : _save),
        const SizedBox(height: 8),
        Btn('Batal', () => Navigator.pop(context), light: true),
      ]),
      children: [
        Box(
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(color: Color(0xFFF1E4C8), shape: BoxShape.circle),
              child: const Icon(Icons.view_in_ar_outlined, size: 20, color: C.brown),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.name, style: t(15, w: FontWeight.w800)),
                Text('Stok sekarang ${item.qty} ${item.unit}', style: t(12, color: C.muted)),
              ]),
            ),
            OutlinedButton(
              onPressed: _change,
              style: OutlinedButton.styleFrom(side: const BorderSide(color: C.brown), shape: const StadiumBorder(), minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 18)),
              child: Text('Ganti', style: t(13, color: C.brown, w: FontWeight.w700)),
            ),
          ]),
        ),
        SectionRow(inc ? 'Jumlah masuk' : 'Jumlah keluar'),
        Box(
          child: Row(children: [
            Expanded(child: Text(item.unit[0].toUpperCase() + item.unit.substring(1), style: t(13.5, color: C.muted))),
            StepBtn(Icons.remove, () => setState(() => amount = amount > 1 ? amount - 1 : 1)),
            GestureDetector(onTap: _typeAmount, child: SizedBox(width: 64, child: Center(child: Text('$amount', style: h(24))))),
            StepBtn(Icons.add, () => setState(() => amount = amount < max ? amount + 1 : amount)),
          ]),
        ),
        const SectionRow('Alasan'),
        Chips(inc ? ['Pembelian', 'Dikembalikan'] : ['Dipakai pesanan', 'Rusak'], (x) => x == reason, (x) => setState(() => reason = x)),
        if (!inc && reason == 'Dipakai pesanan') ...[
          const SectionRow('Pesanan'),
          Box(
            child: InkWell(
              onTap: _pickOrder,
              child: Row(children: [
                Expanded(
                  child: Text(order == null ? 'Pilih pesanan' : '${order!.id} · ${order!.title}',
                      style: t(13.5, color: order == null ? C.muted : C.ink, w: order == null ? FontWeight.w500 : FontWeight.w700)),
                ),
                const Icon(Icons.chevron_right, size: 20, color: C.muted),
              ]),
            ),
          ),
        ],
        if (!inc && reason == 'Rusak') ...[
          const SizedBox(height: 14),
          Fld('Catatan (opsional)', 'Mis. pecah saat dipotong', ctrl: note),
        ],
        const SizedBox(height: 16),
        Box(
          color: const Color(0xFFFBEFD5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Stok setelah disimpan', style: t(13, color: C.muted))),
              Text('$after ${item.unit}', style: h(24, C.brown)),
            ]),
            const SizedBox(height: 4),
            Text(
              after == 0
                  ? 'Stok akan habis. Item ini akan muncul di Stok habis.'
                  : (item.min <= 0 ? 'Belum ada batas minimum. Atur di detail barang.' : (low ? 'Di bawah minimum ${item.min} ${item.unit}. Item ini akan muncul di Stok menipis.' : 'Masih di atas minimum ${item.min} ${item.unit}.')),
              style: t(12, color: C.muted).copyWith(height: 1.4),
            ),
          ]),
        ),
      ],
    );
  }
}
