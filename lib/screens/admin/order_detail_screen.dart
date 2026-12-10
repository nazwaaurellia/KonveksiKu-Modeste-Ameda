import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_sync.dart';
import '../../core/files.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../customer/chat_screen.dart';
import '../customer/invoice_screen.dart';
import 'design_review_screen.dart';
import 'update_stage_screen.dart';
import 'verify_dp_screen.dart';

/// Detail pesanan untuk admin: pelanggan, rincian, tahap, foto progress, dan pembayaran.
class OrderDetailScreen extends StatelessWidget {
  final Order order;
  const OrderDetailScreen({required this.order, super.key});

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: t(13, color: C.muted)),
          const SizedBox(width: 16),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: t(13, w: FontWeight.w800))),
        ]),
      );

  static String _cap(String x) => x.isEmpty ? '-' : x[0].toUpperCase() + x.substring(1);

  Widget _step(BuildContext context, Order o, int i) {
    final done = i < o.step;
    final cur = i == o.step && o.status != St.diambil;
    final info = o.timeline[i][1];
    final canEdit = o.status == St.menungguDesain || o.status == St.dibordir || o.status == St.selesai;
    return InkWell(
      onTap: () => canEdit ? go(context, UpdateStageScreen(o, initial: i)) : toast(context, 'Verifikasi DP dulu sebelum mengubah tahap'),
      child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: i == o.stepCount - 1 ? null : Border(bottom: BorderSide(color: C.sand))),
      child: Row(children: [
        done
            ? Container(width: 24, height: 24, decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle), child: const Icon(Icons.check, size: 15, color: Colors.white))
            : Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cur ? C.brown : const Color(0xFFD9C9A3), width: cur ? 2.4 : 1.8)),
              ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(o.steps[i], style: t(14, w: (done || cur) ? FontWeight.w800 : FontWeight.w500, color: (done || cur) ? C.ink : C.muted)),
            if (info.isNotEmpty) ...[const SizedBox(height: 2), Text(info, style: t(12, color: C.muted))],
          ]),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right, size: 18, color: C.muted),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final o = order;
        final toChat = () => go(context, ChatScreen(asAdmin: true, customer: o.customer, order: o));
        final rows = <(String, String)>[
          ('Layanan', o.kind == 'bordir' ? 'Bordir saja' : 'Jahit baju'),
          ('Barang', o.title),
          ('Jumlah', '${o.qty} pcs'),
          if (o.kind == 'bordir') ...[
            ('Posisi', o.positions.isEmpty ? '-' : o.positions),
            ('Ukuran bordir', o.bsize),
            ('Warna benang', _cap(o.threads)),
            if (o.bordirText.isNotEmpty) ('Teks bordir', o.bordirText),
            ('Cara serah', 'Antar ke toko'),
          ] else ...[
            ('Bahan', o.fabric),
            ('Warna', o.colors),
            if (o.withBordir) ('Bordir', '${o.positions.isEmpty ? '' : '${o.positions} · '}${o.bsize}'),
          ],
        ];
        Widget? primary;
        switch (o.status) {
          case St.menungguVerifikasi:
            primary = Btn('Verifikasi DP', () => go(context, VerifyDpScreen(o)));
            break;
          case St.menungguDesain:
            primary = Btn('Tinjau desain', () => go(context, DesignReviewScreen(order: o)));
            break;
          case St.dibordir:
          case St.selesai:
            primary = Btn('Update tahap & foto', () => go(context, UpdateStageScreen(o)));
            break;
          default:
            primary = null;
        }
        return Screen(
          title: '#${o.id}',
          back: true,
          action: Tag(o.label, o.isDone ? C.green : C.gold),
          bottom: Column(mainAxisSize: MainAxisSize.min, children: [
            if (primary != null) ...[primary, const SizedBox(height: 8)],
            Row(children: [
              Expanded(child: Btn('Bukti transaksi', () => go(context, InvoiceScreen(o)), light: true, compact: true)),
              const SizedBox(width: 10),
              Expanded(child: Btn('Chat pelanggan', toChat, light: true, compact: true)),
            ]),
          ]),
          children: [
            Box(
              child: Row(children: [
                CircleAvatar(radius: 24, backgroundColor: C.brown, child: Text(o.customer[0].toUpperCase(), style: t(18, color: Colors.white, w: FontWeight.w800))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.customer, style: t(15, w: FontWeight.w800)),
                    Text(o.customer == s.userName ? s.userEmail : 'Pelanggan', style: t(12, color: C.muted)),
                  ]),
                ),
              ]),
            ),
            const SectionRow('Rincian pesanan'),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final r in rows) _kv(r.$1, r.$2),
                if (o.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Catatan: ${o.note}', style: t(12.5, color: C.muted))),
              ]),
            ),
            const SectionRow('Tahap pesanan', trailing: 'Tampil di Lacak pelanggan'),
            Box(child: Column(children: [for (var i = 0; i < o.stepCount; i++) _step(context, o, i)])),
            const SectionRow('Foto progress'),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (o.photosByStage.values.every((l) => l.isEmpty))
                  Row(children: [
                    for (var k = 0; k < 3; k++)
                      Container(
                        width: 72,
                        height: 72,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(color: const Color(0xFFE6D5AE), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.image_outlined, color: C.brown),
                      ),
                  ])
                else
                  for (final e in (o.photosByStage.entries.where((e) => e.value.isNotEmpty).toList()..sort((a, b) => a.key.compareTo(b.key))))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.steps[e.key], style: t(12.5, w: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          for (final p in e.value)
                            Container(
                              width: 72,
                              height: 72,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(color: const Color(0xFFE6D5AE), borderRadius: BorderRadius.circular(14)),
                              child: Image.memory(p, fit: BoxFit.cover),
                            ),
                        ]),
                      ]),
                    ),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(child: Text('Dikirim operator ${o.operator == '-' ? 'Wawa' : o.operator}', style: t(12, color: C.muted))),
                  OutChip('+ Tambah foto', () => go(context, UpdateStageScreen(o, initial: o.step.clamp(0, o.stepCount - 1).toInt()))),
                ]),
              ]),
            ),
            const SectionRow('Pembayaran'),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Total', style: t(13, color: C.muted)),
                  Text(rp(o.total), style: t(13, w: FontWeight.w700)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text('DP dibayar · ${o.created}', style: t(13, color: C.muted))),
                  Text(rp(o.dpPaid), style: t(13, w: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Tag(o.dpPaid > 0 ? 'Terverifikasi' : 'Belum bayar', o.dpPaid > 0 ? C.green : C.gold),
                ]),
                Divider(height: 24, color: C.sand),
                Row(children: [
                  Expanded(child: Text('Sisa pembayaran', style: t(13, w: FontWeight.w800))),
                  Tag(o.remaining <= 0 ? 'Lunas' : 'Belum lunas', o.remaining <= 0 ? C.green : C.gold),
                ]),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(rp(o.remaining), style: h(26))),
                if (o.payoffPending) ...[
                  Divider(height: 24, color: C.sand),
                  Text('Bukti pelunasan dari ${o.customer} · ${o.payMethod}', style: t(12.5, w: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (o.payoffBytes != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(color: const Color(0xFFF3EAD3), width: double.infinity, height: 200, child: Image.memory(o.payoffBytes!, fit: BoxFit.contain)),
                    )
                  else
                    Text(o.payoffName != null ? 'Berkas: ${o.payoffName}' : 'Bukti belum bisa dipratinjau', style: t(12.5, color: C.muted)),
                  const SizedBox(height: 12),
                  Btn('Konfirmasi pelunasan', () async {
                    try {
                      await OrderSync.markPaid(o);
                      if (context.mounted) toast(context, 'Pelunasan ${o.id} dikonfirmasi');
                    } on ApiException catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                  }),
                ] else if (o.dpPaid > 0 && o.remaining > 0) ...[
                  const SizedBox(height: 12),
                  Btn('Tandai lunas', () async {
                    try {
                      await OrderSync.markPaid(o);
                      if (context.mounted) toast(context, 'Pembayaran ${o.id} ditandai lunas');
                    } on ApiException catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                  }, light: true),
                ],
                if (o.status == St.selesai && o.remaining <= 0) ...[
                  const SizedBox(height: 12),
                  Btn('Tandai sudah diambil', () async {
                    try {
                      await OrderSync.markPickedUp(o);
                      if (context.mounted) toast(context, 'Pesanan ${o.id} sudah diambil');
                    } on ApiException catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                  }, light: true),
                ],
              ]),
            ),
          ],
        );
      });
}
