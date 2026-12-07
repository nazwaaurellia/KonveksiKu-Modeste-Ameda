import 'package:flutter/material.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Daftar pesanan admin: cari, filter, dan sorot pesanan yang perlu tindakan.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});
  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  final q = TextEditingController();
  String filter = 'Semua';

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  static bool _isNew(Order o) => o.status == St.menungguDp || o.status == St.menungguVerifikasi || o.status == St.menungguDesain;

  bool _match(Order o) {
    switch (filter) {
      case 'Baru':
        return _isNew(o);
      case 'Diproses':
        return o.status == St.dibordir;
      case 'Siap diambil':
        return o.status == St.selesai;
      default:
        return o.status != St.diambil;
    }
  }

  (String, String, Color?) _pay(Order o) {
    if (o.payoffPending) return ('Pelunasan menunggu dicek', rp(o.remaining), null);
    if (o.status == St.menungguVerifikasi) return ('DP menunggu dicek', rp(o.dp), null);
    if (o.status == St.menungguDp) return ('Menunggu DP', rp(o.dp), null);
    if (o.remaining <= 0) return ('Pembayaran', 'Lunas', C.green);
    if (o.status == St.menungguDesain) return ('DP diterima', 'Belum lunas', null);
    return ('Sisa tagihan', rp(o.remaining), null);
  }

  Widget _card(BuildContext context, Order o) {
    final (left, right, rightColor) = _pay(o);
    final urgent = o.status == St.menungguVerifikasi || o.payoffPending;
    final service = o.kind == 'bordir' ? 'Bordir saja' : 'Jahit';
    return GestureDetector(
      onTap: () => openAdminOrder(context, o),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: urgent ? C.brown : C.ink.withOpacity(.05), width: urgent ? 1.6 : 1),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (urgent)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('PERLU TINDAKAN', style: t(10.5, color: C.brown, w: FontWeight.w800).copyWith(letterSpacing: 1.1)),
            ),
          Row(children: [
            Expanded(child: Text(o.title, style: t(16, w: FontWeight.w800))),
            const Icon(Icons.chevron_right, color: C.ink),
          ]),
          const SizedBox(height: 2),
          Text('#${o.id} · ${o.customer} · ${o.qty} pcs · $service', style: t(12, color: C.muted)),
          const SizedBox(height: 12),
          Row(children: [
            Tag(o.label, o.status == St.selesai ? C.green : C.gold),
            const Spacer(),
            Text('${o.step} dari ${o.stepCount} tahap', style: t(12, color: C.muted)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: o.progress, minHeight: 6, color: C.green, backgroundColor: C.sand),
          ),
          Divider(height: 24, color: C.sand),
          Row(children: [
            Expanded(child: Text(left, style: t(12.5, color: C.muted))),
            Text(right, style: t(13, w: FontWeight.w800, color: rightColor ?? C.ink)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final query = q.text.trim().toLowerCase();
        final list = s.orders.where(_match).where((o) {
          if (query.isEmpty) return true;
          return o.id.toLowerCase().contains(query) || o.customer.toLowerCase().contains(query) || o.title.toLowerCase().contains(query) || o.product.toLowerCase().contains(query);
        }).toList()
          ..sort((a, b) => ((b.status == St.menungguVerifikasi || b.payoffPending) ? 1 : 0).compareTo((a.status == St.menungguVerifikasi || a.payoffPending) ? 1 : 0));
        final active = s.orders.where((o) => o.status != St.diambil).length;
        return Screen(title: 'Pesanan', back: true, children: [
          PillField('Cari kode, pelanggan, atau produk', ctrl: q, search: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in ['Semua', 'Baru', 'Diproses', 'Siap diambil']) Choice(f, filter == f, () => setState(() => filter = f)),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(2, 14, 0, 12), child: Text('$active pesanan aktif', style: t(12.5, color: C.muted))),
          if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Tidak ada pesanan.', style: t(13, color: C.muted)))),
          for (final o in list) _card(context, o),
        ]);
      });
}
