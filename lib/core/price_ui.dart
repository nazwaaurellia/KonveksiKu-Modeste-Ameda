import 'package:flutter/material.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Satu baris rincian harga. [unit] = biaya per pcs, [qty] = jumlah pcs untuk baris ini
/// (kosong = jumlah seluruh pesanan), [note] = teks kecil di kanan (mis. "2,2 m × Rp 25.000").
class PriceLine {
  final String label, sub;
  final int unit;
  final Color color;
  final int? qty;
  final String? note;
  final String group; // nama di legenda bar warna
  PriceLine(this.label, this.sub, this.unit, this.color, {this.qty, this.note, String? group}) : group = group ?? label;
  int amountFor(int orderQty) => unit * (qty ?? orderQty);
}

String _sew(String kind) => kind == 'jahit' ? 'Ongkos jahit' : 'Ongkos produksi';

List<PriceLine> _bahan(List<BahanRow> rows) => [
      for (final r in rows)
        PriceLine('Bahan · Ukuran ${r.size}', '${r.fabric} · ${rp(r.perM)} per meter', r.unit, C.green,
            qty: r.qty, note: '${r.metersText} m × ${rp(r.perM)}', group: 'Bahan'),
    ];

/// Rincian dari isian form. Bahan dihitung per ukuran; jika bahan sendiri, baris Bahan bernilai Rp 0.
List<PriceLine> draftLines(OrderDraft d) => [
      if (d.jahit && d.ownMaterial) PriceLine('Bahan', 'Bawa bahan sendiri', 0, C.green),
      ..._bahan(d.bahanRows),
      if (d.jahitUnit > 0) PriceLine(_sew(d.kind), d.product, d.jahitUnit, C.brown),
      if (d.bordirUnit > 0)
        PriceLine('Bordir', '${d.positions.join(', ')} · ${d.bsize}${kPrices.bordir.containsKey(d.bsize) ? '' : ' (harga dikonfirmasi admin)'}',
            d.bordirUnit, C.gold),
    ];

String _meterText(double m) => '±${m.toString().replaceAll('.0', '').replaceAll('.', ',')} m per pcs';

/// Rincian dari pesanan yang sudah dibuat (dipakai di admin, bukti transaksi, dan halaman pelanggan).
/// Pesanan lama yang belum punya rincian dihitung dari daftar harga agar totalnya tetap sama.
List<PriceLine> orderLines(Order o) {
  final saved = o.bahanRows.isNotEmpty || o.bahanUnit > 0 || o.jahitUnit > 0 || o.bordirUnit > 0 || o.bahanSub.isNotEmpty;
  if (saved) {
    return [
      if (o.bahanRows.isNotEmpty)
        ..._bahan(o.bahanRows)
      else if (o.bahanUnit > 0 || o.bahanSub.isNotEmpty)
        PriceLine('Bahan', o.bahanSub, o.bahanUnit, C.green),
      if (o.jahitUnit > 0) PriceLine(_sew(o.kind), o.jahitSub, o.jahitUnit, C.brown),
      if (o.bordirUnit > 0) PriceLine('Bordir', o.bordirSub, o.bordirUnit, C.gold),
    ];
  }
  if (o.kind == 'bordir') {
    return [PriceLine('Bordir', o.detail.isNotEmpty ? o.detail : o.bsize, o.unit, C.gold)];
  }
  final bordir = o.withBordir ? (kPrices.bordir[o.bsize] ?? 0) : 0;
  final jahit = kPrices.sewFee[o.product] ?? 0;
  final bahan = o.unit - jahit - bordir;
  if (bahan < 0) return [PriceLine('Harga satuan', o.title, o.unit, C.brown)];
  return [
    if (bahan > 0) PriceLine('Bahan', '${o.fabric} · ${_meterText(kPrices.meters[o.product] ?? 1.5)}', bahan, C.green),
    if (jahit > 0) PriceLine(_sew(o.kind), o.product, jahit, C.brown),
    if (bordir > 0) PriceLine('Bordir', o.bsize, bordir, C.gold),
  ];
}

/// Tautan "Lihat rincian harga ›".
class PriceLink extends StatelessWidget {
  final VoidCallback onTap;
  const PriceLink(this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Lihat rincian harga', style: t(13, color: C.brown, w: FontWeight.w700)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: C.brown),
            ]),
          ),
        ),
      );
}

/// Buka halaman Rincian harga.
void showPriceSheet(BuildContext context,
        {required String subtitle, required List<PriceLine> lines, required int qty, required int dp}) =>
    go(context, PriceScreen(subtitle: subtitle, lines: lines, qty: qty, dp: dp));

class PriceScreen extends StatelessWidget {
  final String subtitle;
  final List<PriceLine> lines;
  final int qty, dp;
  const PriceScreen({required this.subtitle, required this.lines, required this.qty, required this.dp, super.key});

  @override
  Widget build(BuildContext context) {
    final total = lines.fold<int>(0, (a, l) => a + l.amountFor(qty));
    final shown = lines.where((l) => l.amountFor(qty) > 0).toList();
    final legend = <String, Color>{for (final l in lines) l.group: l.color};
    return Screen(
      title: 'Rincian harga',
      back: true,
      children: [
        Text(subtitle, style: t(13, color: C.muted)),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: shown.isEmpty
              ? Container(height: 8, color: C.sand)
              : Row(children: [for (final l in shown) Expanded(flex: l.amountFor(qty), child: Container(height: 8, color: l.color))]),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 18, runSpacing: 6, children: [
          for (final e in legend.entries)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: e.value, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(e.key, style: t(12.5, color: C.muted)),
            ]),
        ]),
        const SizedBox(height: 18),
        Box(
          child: Column(children: [
            for (var i = 0; i < lines.length; i++) ...[
              if (i > 0) Divider(height: 24, color: C.sand),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(lines[i].label, style: t(15, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(lines[i].sub,
                        style: t(12, color: lines[i].unit == 0 ? C.green : C.muted, w: lines[i].unit == 0 ? FontWeight.w700 : FontWeight.w500)),
                  ]),
                ),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rp(lines[i].amountFor(qty)), style: t(15, w: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(lines[i].note ?? '${rp(lines[i].unit)} / pcs', style: t(12, color: C.muted)),
                ]),
              ]),
            ],
          ]),
        ),
        Box(
          child: Column(children: [
            Row(children: [
              Expanded(child: Text('Total', style: t(15, w: FontWeight.w800))),
              Text(rp(total), style: h(26)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text('DP 50% dibayar sekarang', style: t(13, color: C.muted))),
              Text(rp(dp), style: t(15, color: C.brown, w: FontWeight.w800)),
            ]),
          ]),
        ),
      ],
    );
  }
}
