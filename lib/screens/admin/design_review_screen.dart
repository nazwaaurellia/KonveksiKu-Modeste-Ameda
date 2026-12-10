import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Tinjau desain pelanggan: lihat berkas, setujui, atau minta revisi dengan alasan.
class DesignReviewScreen extends StatefulWidget {
  final Order order;
  const DesignReviewScreen({required this.order, super.key});
  @override
  State<DesignReviewScreen> createState() => _DesignReviewScreenState();
}

class _DesignReviewScreenState extends State<DesignReviewScreen> {
  bool goodsOk = false;

  Order get o => widget.order;

  Future<void> _approve() async {
    if (o.revisi) return toast(context, 'Menunggu desain revisi dari pelanggan');
    if (o.kind == 'bordir' && !(goodsOk || o.goodsReceived)) return toast(context, 'Konfirmasi dulu bahwa barang sudah diterima di toko');
    try {
      await OrderSync.approveDesign(o);
      if (!mounted) return;
      toast(context, 'Desain disetujui. Pesanan masuk tahap ${o.prodSteps.first}.');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _revise() async {
    final r = await askText(context, 'Minta revisi', 'Apa yang perlu diubah? (dilihat pelanggan)');
    if (r == null) return;
    if (r.trim().isEmpty) {
      if (mounted) toast(context, 'Tulis alasan revisi supaya pelanggan paham');
      return;
    }
    try {
      await OrderSync.requestRevision(o, r);
      if (mounted) {
        toast(context, 'Permintaan revisi dikirim ke pelanggan');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: t(13, color: C.muted)),
          const SizedBox(width: 16),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: t(13, w: FontWeight.w700))),
        ]),
      );

  Widget _file(String title, String? name, Uint8List? bytes) => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: t(13, w: FontWeight.w800)),
          const SizedBox(height: 8),
          if (bytes != null)
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(backgroundColor: Colors.transparent, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(bytes, fit: BoxFit.contain))),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(color: const Color(0xFFF3EAD3), width: double.infinity, height: 200, child: Image.memory(bytes, fit: BoxFit.contain)),
              ),
            )
          else
            Row(children: [
              Icon(name != null ? Icons.insert_drive_file_outlined : Icons.image_not_supported_outlined, color: C.brown),
              const SizedBox(width: 10),
              Expanded(child: Text(name != null ? '$name (berkas ini tidak bisa dipratinjau)' : 'Pelanggan belum mengunggah file', style: t(12.5, color: C.muted))),
            ]),
          if (bytes != null) ...[const SizedBox(height: 6), Text('${name ?? 'Gambar'} · ketuk untuk memperbesar', style: t(11.5, color: C.muted))],
        ]),
      );

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final bordir = o.kind == 'bordir';
        final rows = <(String, String)>[
          ('Layanan', bordir ? 'Bordir saja' : 'Jahit baju'),
          ('Barang', o.title),
          ('Jumlah', '${o.qty} pcs'),
          if (bordir) ...[
            ('Posisi', o.positions.isEmpty ? '-' : o.positions),
            ('Ukuran bordir', o.bsize),
            ('Warna benang', o.threads.isEmpty ? '-' : o.threads),
            if (o.bordirText.isNotEmpty) ('Teks bordir', o.bordirText),
          ] else ...[
            ('Kain', o.fabric),
            ('Warna', o.colors),
            if (o.sizeText.isNotEmpty) (o.kind == 'jahit' ? 'Ukuran baju' : 'Ukuran', o.sizeText),
            if (o.withBordir) ('Bordir', '${o.positions.isEmpty ? '' : '${o.positions} · '}${o.bsize}'),
          ],
        ];
        return Screen(
          title: o.title,
          back: true,
          action: Tag(o.revisi ? 'Perlu revisi' : (bordir ? 'Menunggu barang' : 'Menunggu desain'), o.revisi ? C.red : C.gold),
          bottom: Column(mainAxisSize: MainAxisSize.min, children: [
            Btn('Setujui desain', _approve),
            const SizedBox(height: 8),
            Btn('Minta revisi', _revise, light: true),
          ]),
          children: [
            Text('#${o.id} · ${o.customer} · ${o.qty} pcs', style: t(12.5, color: C.muted)),
            const SizedBox(height: 12),
            if (o.revisi)
              Box(
                color: const Color(0xFFFBE4E1),
                child: Text('Revisi diminta${o.revisiNote.isEmpty ? '' : ': ${o.revisiNote}'}. Menunggu desain baru dari pelanggan.', style: t(12.5).copyWith(height: 1.4)),
              ),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('SPESIFIKASI', style: t(11, color: C.brown, w: FontWeight.w800).copyWith(letterSpacing: 1.2)),
                ),
                for (final r in rows) _kv(r.$1, r.$2),
              ]),
            ),
            const SectionRow('Desain dari pelanggan'),
            _file(bordir ? 'Desain bordir' : 'Desain produk', bordir ? (o.bordirName ?? o.designName) : o.designName, bordir ? (o.bordirBytes ?? o.designBytes) : o.designBytes),
            if (!bordir && o.withBordir) _file('Desain bordir', o.bordirName, o.bordirBytes),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('CATATAN PELANGGAN', style: t(11, color: C.brown, w: FontWeight.w800).copyWith(letterSpacing: 1.2)),
                ),
                Text(o.note.isEmpty ? '-' : o.note, style: t(13)),
              ]),
            ),
            if (bordir)
              ToggleCard('Barang sudah diterima di toko', 'Pelanggan mengantar barangnya sendiri', goodsOk || o.goodsReceived, (v) => setState(() => goodsOk = v)),
          ],
        );
      });
}
