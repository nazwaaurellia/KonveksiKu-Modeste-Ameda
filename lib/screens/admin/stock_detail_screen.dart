import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/stock_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';
import 'stock_move_screen.dart';
import 'stock_screen.dart';

/// Detail satu barang: stok, batas minimum, pengingat, dan riwayat perubahan.
class StockDetailScreen extends StatefulWidget {
  final StockItem item;
  const StockDetailScreen(this.item, {super.key});
  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  StockItem get item => widget.item;

  @override
  void initState() {
    super.initState();
    // Riwayat hanya ada di detail satu barang, jadi diambil saat layar dibuka.
    StockSync.loadOne(item).catchError((_) {});
  }

  Future<void> _run(Future<void> Function() job, [String? ok]) async {
    try {
      await job();
      if (mounted && ok != null) toast(context, ok);
    } on ApiException catch (e) {
      if (mounted) {
        toast(context, e.message);
        StockSync.loadOne(item).catchError((_) {}); // kembalikan tampilan ke data server
      }
    }
  }

  static String _when(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final n = DateTime.now();
    final today = d.year == n.year && d.month == n.month && d.day == n.day;
    return today ? 'Hari ini, ${two(d.hour)}.${two(d.minute)}' : '${d.day} ${kMonths[d.month - 1]}, ${two(d.hour)}.${two(d.minute)}';
  }

  Future<void> _correct(BuildContext context, AppStore s) async {
    final v = await askText(context, 'Koreksi stok', 'Jumlah hasil hitung fisik (${item.unit})', initial: '${item.qty}');
    final n = v == null ? null : parseNum(v);
    if (n != null) await _run(() => StockSync.correct(item, n, 'Hasil hitung fisik'), 'Stok dikoreksi');
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final i = item;
        final catLabel = i.cat == 'Benang bordir' ? 'Benang bordir' : i.cat;
        return Screen(
          title: i.name,
          back: true,
          action: stockTag(i),
          bottom: Row(children: [
            Expanded(child: Btn('Stok masuk', () => go(context, StockMoveScreen(i, incoming: true)), wide: true)),
            const SizedBox(width: 10),
            Expanded(child: Btn('Stok keluar', i.qty <= 0 ? null : () => go(context, StockMoveScreen(i, incoming: false)), light: true, wide: true)),
          ]),
          children: [
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$catLabel · stok sekarang', style: t(12.5, color: C.muted)),
                const SizedBox(height: 4),
                Text('${i.qty} ${i.unit}', style: h(40)),
                const SizedBox(height: 10),
                StockBar(i, height: 8),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Text('Minimum ${i.min} ${i.unit}', style: t(12.5, color: C.muted))),
                  Text(i.untracked ? 'Belum ada stok' : (i.low ? 'Kurang ${i.min - i.qty} ${i.unit}' : 'Di atas minimum'), style: t(12.5, color: i.untracked ? C.muted : (i.low ? C.brown : C.green), w: FontWeight.w800)),
                ]),
              ]),
            ),
            const SectionRow('Pengaturan'),
            Box(
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Batas minimum', style: t(14, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Admin diingatkan di bawah batas ini', style: t(12, color: C.muted)),
                    ]),
                  ),
                  QtyStepper(i.min, (v) {
                    i.min = v; // tampil langsung, lalu disimpan ke server
                    s.refresh();
                    _run(() => StockSync.setMin(i, v));
                  }),
                ]),
                Divider(height: 24, color: C.sand),
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Ingatkan saat menipis', style: t(14, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Muncul di Beranda admin', style: t(12, color: C.muted)),
                    ]),
                  ),
                  Transform.scale(
                    scale: .85,
                    child: Switch(
                      value: i.notify,
                      onChanged: (v) {
                        i.notify = v;
                        s.refresh();
                        _run(() => StockSync.setNotify(i, v));
                      },
                      activeColor: Colors.white,
                      activeTrackColor: C.green,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFFD9C9A3),
                    ),
                  ),
                ]),
              ]),
            ),
            Align(alignment: Alignment.centerLeft, child: OutChip('Koreksi stok', () => _correct(context, s))),
            const SectionRow('Riwayat'),
            Box(
              child: i.history.isEmpty
                  ? Text(item.historyLoaded ? 'Belum ada perubahan stok.' : 'Memuat riwayat...', style: t(13, color: C.muted))
                  : Column(children: [
                      for (var k = 0; k < i.history.length; k++)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(border: k == i.history.length - 1 ? null : Border(bottom: BorderSide(color: C.sand))),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(i.history[k].kind, style: t(13.5, w: FontWeight.w800)),
                                const SizedBox(height: 1),
                                Text(
                                    '${i.history[k].reason}${i.history[k].orderCode.isEmpty ? '' : ' · ${i.history[k].orderCode}'}${i.history[k].note.isEmpty ? '' : ' · ${i.history[k].note}'} · ${_when(i.history[k].at)}',
                                    style: t(11.5, color: C.muted)),
                              ]),
                            ),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text('${i.history[k].delta > 0 ? '+' : ''}${i.history[k].delta} ${i.unit}',
                                  style: t(13.5, w: FontWeight.w800, color: i.history[k].delta >= 0 ? C.green : C.red)),
                              Text('Stok ${i.history[k].after}', style: t(11.5, color: C.muted)),
                            ]),
                          ]),
                        ),
                    ]),
            ),
          ],
        );
      });
}
