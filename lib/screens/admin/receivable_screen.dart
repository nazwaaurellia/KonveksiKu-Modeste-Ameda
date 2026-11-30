import 'package:flutter/material.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Pesanan yang pembayarannya belum lunas. Ketuk untuk membuka pesanan.
class ReceivableScreen extends StatelessWidget {
  const ReceivableScreen({super.key});

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final list = unpaidOf(s);
        final total = list.fold<int>(0, (a, o) => a + o.remaining);
        return Screen(title: 'Tagihan belum lunas', back: true, action: Tag('${list.length} pesanan', list.isEmpty ? C.green : C.red), children: [
          Box(
            color: const Color(0xFFFBEFD5),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Total sisa tagihan', style: t(12.5, color: C.muted)),
                  const SizedBox(height: 2),
                  Text(rp(total), style: h(26, list.isEmpty ? C.green : C.red)),
                ]),
              ),
              const Icon(Icons.account_balance_wallet_outlined, color: C.brown, size: 28),
            ]),
          ),
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Semua pesanan sudah lunas.', style: t(13, color: C.muted)))),
          for (final o in list)
            Box(
              onTap: () => openAdminOrder(context, o),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(o.title, style: t(14.5, w: FontWeight.w800))),
                  const Icon(Icons.chevron_right, color: C.muted),
                ]),
                const SizedBox(height: 2),
                Text('${o.customer} · #${o.id} · ${o.qty} pcs', style: t(12, color: C.muted)),
                const SizedBox(height: 10),
                Row(children: [
                  Tag(o.label, o.isDone ? C.green : C.gold),
                  const Spacer(),
                  Text('Sisa ${rp(o.remaining)}', style: t(14, w: FontWeight.w800, color: C.red)),
                ]),
                const SizedBox(height: 6),
                Text('Dibayar ${rp(o.dpPaid)} dari ${rp(o.total)}', style: t(11.5, color: C.muted)),
              ]),
            ),
        ]);
      });
}
