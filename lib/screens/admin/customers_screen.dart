import 'package:flutter/material.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Daftar pelanggan (dari semua pesanan). Ketuk untuk melihat riwayat.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final q = TextEditingController();

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final all = customersOf(s);
        final names = all.keys.where((n) => n.toLowerCase().contains(q.text.trim().toLowerCase())).toList()
          ..sort((a, b) => all[b]!.length.compareTo(all[a]!.length));
        return Screen(title: 'Pelanggan', back: true, action: Tag('${all.length} orang'), children: [
          PillField('Cari nama pelanggan', ctrl: q, search: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 16),
          if (names.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Pelanggan tidak ditemukan.', style: t(13, color: C.muted)))),
          for (final n in names)
            Box(
              onTap: () => go(context, CustomerDetailScreen(n)),
              child: Row(children: [
                CircleAvatar(radius: 22, backgroundColor: const Color(0xFFF1E4C8), child: Text(n[0].toUpperCase(), style: t(16, color: C.brown, w: FontWeight.w800))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n, style: t(14.5, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('${all[n]!.length} pesanan · ${rp(all[n]!.fold<int>(0, (a, o) => a + o.total))}', style: t(12, color: C.muted)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: C.muted),
              ]),
            ),
        ]);
      });
}

/// Riwayat pesanan satu pelanggan. Ketuk pesanan untuk membukanya.
class CustomerDetailScreen extends StatelessWidget {
  final String name;
  const CustomerDetailScreen(this.name, {super.key});

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final list = s.orders.where((o) => o.customer == name).toList();
        return Screen(title: 'Riwayat pesanan', back: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(2, 0, 0, 12), child: Text(name, style: t(14, color: C.muted, w: FontWeight.w700))),
          if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Belum ada pesanan.', style: t(13, color: C.muted)))),
          for (final o in list)
            Box(
              onTap: () => openAdminOrder(context, o),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.title, style: t(14, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('#${o.id} · ${o.qty} pcs · ${o.created}', style: t(12, color: C.muted)),
                    const SizedBox(height: 8),
                    Row(children: [Tag(o.label, o.isDone ? C.green : C.gold)]),
                  ]),
                ),
                Text(rp(o.total), style: t(14, w: FontWeight.w800)),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: C.muted),
              ]),
            ),
        ]);
      });
}
