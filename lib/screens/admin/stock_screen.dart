import 'package:flutter/material.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';
import 'stock_add_screen.dart';
import 'stock_detail_screen.dart';
import 'stock_move_screen.dart';

const _kBarWarn = Color(0xFFC98B0B);

Color stockColor(StockItem i) => i.untracked ? C.sand : (i.empty ? C.red : (i.low ? _kBarWarn : C.green));

/// Bar stok: batas minimum berada di tengah.
class StockBar extends StatelessWidget {
  final StockItem item;
  final double height;
  const StockBar(this.item, {this.height = 6, super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(value: item.ratio, minHeight: height, color: stockColor(item), backgroundColor: C.sand),
      );
}

Tag stockTag(StockItem i) => Tag(i.status, i.untracked ? C.muted : (i.empty ? C.red : (i.low ? C.gold : C.green)));

/// Daftar stok kain, benang bordir, dan aksesori.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final q = TextEditingController();
  String chip = 'Semua';
  bool allFabrics = false;

  static const _cats = ['Kain', 'Benang bordir', 'Aksesori'];

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  Widget _count(int n, String label, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.ink.withOpacity(.05))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$n', style: h(26, c)),
            const SizedBox(height: 2),
            Text(label, style: t(12.5, color: C.muted)),
          ]),
        ),
      );

  Widget _row(BuildContext context, StockItem i, {required bool last}) => InkWell(
        onTap: () => go(context, StockDetailScreen(i)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: C.sand))),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.name, style: t(14.5, w: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(i.untracked ? 'Belum dicatat · atur minimum di detail' : 'Minimum ${i.min} ${i.unit}', style: t(12, color: C.muted)),
                ]),
              ),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${i.qty} ${i.unit}', style: t(15, w: FontWeight.w800)),
                const SizedBox(height: 4),
                stockTag(i),
              ]),
            ]),
            const SizedBox(height: 10),
            StockBar(i),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final query = q.text.trim().toLowerCase();
        bool pass(StockItem i) {
          final c = chip == 'Semua' || (chip == 'Benang' ? i.cat == 'Benang bordir' : i.cat == chip);
          return c && (query.isEmpty || i.name.toLowerCase().contains(query));
        }

        final all = s.stock;
        final lowN = all.where((e) => e.low && !e.empty).length;
        final emptyList = all.where((e) => e.empty).toList();
        final okN = all.where((e) => !e.low && !e.untracked).length;
        return Screen(
          title: 'Stok barang',
          back: true,
          action: OutlinedButton(
            onPressed: () => go(context, const StockAddScreen()),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: C.brown), shape: const StadiumBorder(), minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 16)),
            child: Text('+ Item', style: t(13, color: C.brown, w: FontWeight.w700)),
          ),
          children: [
            PillField('Cari kain, benang, aksesori', ctrl: q, search: true, onChanged: (_) => setState(() {})),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in ['Semua', 'Kain', 'Benang', 'Aksesori']) Choice(c, chip == c, () => setState(() => chip = c)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _count(lowN, 'Menipis', const Color(0xFFA0680F)),
              const SizedBox(width: 10),
              _count(emptyList.length, 'Habis', C.red),
              const SizedBox(width: 10),
              _count(okN, 'Aman', C.green),
            ]),
            if (emptyList.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFBE4E1), borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(emptyList.length == 1 ? '${emptyList.first.name} habis' : '${emptyList.length} barang habis', style: t(14.5, color: const Color(0xFF9C2B22), w: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(emptyList.length == 1 ? 'Catat stok masuk setelah bahan ini dibeli.' : emptyList.map((e) => e.name).join(', '), style: t(12.5, color: C.muted)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      onPressed: () => go(context, StockMoveScreen(emptyList.first, incoming: true)),
                      style: ElevatedButton.styleFrom(backgroundColor: C.brown, foregroundColor: Colors.white, elevation: 0, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 22)),
                      child: Text('Catat stok masuk', style: t(13, color: Colors.white, w: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
            for (final c in _cats)
              if (all.any((i) => i.cat == c && pass(i))) ...[
                SectionRow(c),
                ...() {
                  final every = all.where((i) => i.cat == c && pass(i)).toList();
                  final tracked = every.where((i) => !i.untracked).toList();
                  final rest = every.where((i) => i.untracked).toList();
                  // Bahan yang belum pernah distok tetap bisa dicari; di daftar mereka dilipat.
                  final reveal = query.isNotEmpty || allFabrics || tracked.isEmpty;
                  final shown = [...tracked, if (reveal) ...rest];
                  return <Widget>[
                    Box(child: Column(children: [for (var k = 0; k < shown.length; k++) _row(context, shown[k], last: k == shown.length - 1)])),
                    if (rest.isNotEmpty && query.isEmpty && tracked.isNotEmpty)
                      WideOutBtn(allFabrics ? 'Sembunyikan yang belum ada stok' : 'Tampilkan semua (${rest.length} belum ada stok)', () => setState(() => allFabrics = !allFabrics)),
                  ];
                }(),
              ],
            if (!all.any(pass)) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Barang tidak ditemukan.', style: t(13, color: C.muted)))),
          ],
        );
      });
}
