import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../core/files.dart';
import 'chat_screen.dart';
import 'invoice_screen.dart';
import 'payment_screen.dart';

/// Detail satu pesanan: progres, tahapan, ringkasan pembayaran.
class TrackDetailScreen extends StatelessWidget {
  final Order order;
  const TrackDetailScreen(this.order, {super.key});

  String _estimate(Order o) {
    final p = o.created.split(' ');
    final m = p.length == 2 ? kMonths.indexOf(p[1]) : -1;
    final d = int.tryParse(p.first);
    if (m < 0 || d == null) return '-';
    final e = DateTime(DateTime.now().year, m + 1, d).add(const Duration(days: 8));
    return '${e.day} ${kMonths[e.month - 1]}';
  }

  Widget _step(BuildContext context, Order o, int i) {
    final cur = i == o.step && o.status != St.diambil;
    final running = cur && o.status == St.dibordir;
    final ph = o.photosByStage[i] ?? const <Uint8List>[]; // foto progress di tahap ini (tahap mana saja)
    final last = o.stepCount - 1;
    final done = i < o.step;
    final info = o.timeline[i][1];
    final est = _estimate(o);
    final circle = Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? C.green : (cur ? Colors.white : Colors.transparent),
        border: done ? null : Border.all(color: cur ? C.brown : const Color(0xFFD9C9A3), width: 2.5),
      ),
      child: done
          ? const Icon(Icons.check, size: 18, color: Colors.white)
          : (cur ? Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: C.brown, shape: BoxShape.circle))) : null),
    );
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(o.steps[i], style: t(15, w: (done || cur) ? FontWeight.w800 : FontWeight.w500, color: (done || cur) ? C.ink : C.muted)),
      if (info.isNotEmpty || running)
        Text(running ? 'Sedang berjalan · estimasi $est' : info, style: t(12, color: C.muted)),
      if (ph.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final p in ph)
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(backgroundColor: Colors.transparent, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(p, fit: BoxFit.contain))),
              ),
              child: Container(
                width: 76,
                height: 76,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: const Color(0xFFEBDDBC), borderRadius: BorderRadius.circular(14)),
                child: Image.memory(p, fit: BoxFit.cover),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Text('Foto progress · dikirim operator ${o.operator == '-' ? 'Wawa' : o.operator}', style: t(12, color: C.muted)),
      ],
    ]);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          circle,
          if (i < last) Expanded(child: Container(width: 3, color: i < o.step ? C.green : const Color(0xFFE6D7B5))),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: i < last ? 14 : 0),
            child: body,
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final o = order;
        // Sisa pembayaran dibayar saat pesanan selesai, dan hanya satu bukti pelunasan yang menunggu admin.
        final ready = o.status == St.selesai && o.dpPaid > 0 && o.remaining > 0 && !o.payoffPending;
        final needRevision = o.revisi && o.status == St.menungguDesain;
        return Screen(
          title: 'Lacak pesanan',
          back: true,
          action: Tag(o.label, o.isDone ? C.green : C.gold),
          bottom: Column(mainAxisSize: MainAxisSize.min, children: [
            if (o.status == St.menungguDp)
              Btn('Bayar DP', () => go(context, PaymentScreen(order: o)))
            else if (ready)
              Btn('Bayar sisa', () => go(context, PaymentScreen(order: o, remainder: true))),
            HelpLink(order: o),
          ]),
          children: [
            Text(o.title, style: h(24)),
            const SizedBox(height: 4),
            Text('#${o.id} · ${o.qty} pcs · dibuat ${o.created}', style: t(12.5, color: C.muted)),
            if (needRevision) ...[
              const SizedBox(height: 14),
              Box(
                color: const Color(0xFFFBE4E1),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Desain perlu revisi', style: t(14, w: FontWeight.w800, color: const Color(0xFF9C2B22))),
                  const SizedBox(height: 4),
                  Text(o.revisiNote.isEmpty ? 'Admin meminta kamu mengirim desain yang baru.' : o.revisiNote, style: t(12.5).copyWith(height: 1.4)),
                  const SizedBox(height: 12),
                  Btn('Kirim desain revisi', () async {
                    final f = await pickFile(ext: kDesignExt);
                    if (f?.bytes == null || !context.mounted) return;
                    try {
                      final fresh = await OrderSync.revision(o, name: f!.name, bytes: f.bytes!);
                      if (!context.mounted) return;
                      toast(context, 'Desain revisi terkirim ke admin');
                      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TrackDetailScreen(fresh)));
                    } on ApiException catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                  }, compact: true),
                ]),
              ),
            ],
            if (o.payoffPending) ...[
              const SizedBox(height: 14),
              Box(
                color: const Color(0xFFFBEFD5),
                child: Text('Bukti pelunasan sudah terkirim. Admin akan memverifikasinya, lalu pesananmu bisa diambil.', style: t(12.5).copyWith(height: 1.4)),
              ),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('${o.step} dari ${o.stepCount} tahap selesai', style: t(12.5, w: FontWeight.w800))),
              Text('Estimasi ${_estimate(o)}', style: t(12.5, color: C.brown, w: FontWeight.w800)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: o.progress, minHeight: 7, color: C.green, backgroundColor: C.sand),
            ),
            const SizedBox(height: 16),
            Box(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [for (var i = 0; i < o.stepCount; i++) _step(context, o, i)]),
              ),
            ),
            Box(
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Total', style: t(13.5)),
                  Text(rp(o.total), style: t(13.5)),
                ]),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('DP dibayar', style: t(13.5)),
                  Text(rp(o.dpPaid), style: t(13.5)),
                ]),
                Divider(height: 24, color: C.sand),
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Sisa pembayaran', style: t(13.5, w: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Tag(o.remaining == 0 ? 'Lunas' : 'Belum lunas', o.remaining == 0 ? C.green : C.gold),
                    ]),
                  ),
                  Text(rp(o.remaining), style: h(24)),
                ]),
                Divider(height: 24, color: C.sand),
                InkWell(
                  onTap: () => go(context, InvoiceScreen(o)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      const Icon(Icons.description_outlined, size: 20, color: C.brown),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Lihat bukti transaksi', style: t(14, w: FontWeight.w700))),
                      const Icon(Icons.chevron_right, color: C.ink),
                    ]),
                  ),
                ),
              ]),
            ),
          ],
        );
      });
}
