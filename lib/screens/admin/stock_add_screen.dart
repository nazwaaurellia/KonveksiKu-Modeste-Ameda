import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/stock_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'stock_detail_screen.dart';

/// Tambah barang baru ke stok.
class StockAddScreen extends StatefulWidget {
  const StockAddScreen({super.key});
  @override
  State<StockAddScreen> createState() => _StockAddScreenState();
}

class _StockAddScreenState extends State<StockAddScreen> {
  final name = TextEditingController();
  String cat = 'Kain';
  int qty = 0, min = 5;
  bool busy = false;

  static const _unit = {'Kain': 'm', 'Benang bordir': 'cone', 'Aksesori': 'pcs'};

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    final n = name.text.trim();
    if (n.isEmpty) return toast(context, 'Nama barang wajib diisi');
    final s = AppStore.I;
    if (s.stock.any((e) => e.name.toLowerCase() == n.toLowerCase())) return toast(context, 'Barang dengan nama ini sudah ada');
    setState(() => busy = true);
    try {
      final item = await StockSync.add(n, cat, _unit[cat]!, qty, min);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => StockDetailScreen(item)));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Screen(
        title: 'Tambah barang',
        back: true,
        bottom: Btn(busy ? 'Menyimpan...' : 'Simpan barang', busy ? null : _save),
        children: [
          Fld('Nama barang', 'Mis. Katun putih, Benang biru', ctrl: name),
          const SectionRow('Kategori'),
          Chips(_unit.keys.toList(), (x) => x == cat, (x) => setState(() => cat = x)),
          const SectionRow('Stok awal'),
          Box(
            child: Row(children: [
              Expanded(child: Text('Satuan: ${_unit[cat]}', style: t(13.5, color: C.muted))),
              QtyStepper(qty, (v) => setState(() => qty = v)),
            ]),
          ),
          const SectionRow('Batas minimum'),
          Box(
            child: Row(children: [
              Expanded(child: Text('Admin diingatkan di bawah ${_unit[cat]} ini', style: t(13, color: C.muted))),
              QtyStepper(min, (v) => setState(() => min = v)),
            ]),
          ),
        ],
      );
}
