import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_ui.dart';
import '../../core/settings_sync.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Kebutuhan kain per ukuran. Harga bahan pelanggan = meter × harga per meter kain yang dipilih.
class FabricNeedScreen extends StatefulWidget {
  const FabricNeedScreen({super.key});
  @override
  State<FabricNeedScreen> createState() => _FabricNeedScreenState();
}

class _FabricNeedScreenState extends State<FabricNeedScreen> {
  late final Map<String, Map<String, double>> buf = {
    for (final e in kPrices.sizeMeters.entries) e.key: {...e.value},
  };
  late String product = buf.keys.first;

  static String _fmt(double v) => v.toString().replaceAll('.0', '').replaceAll('.', ',');

  Future<void> _save() async {
    try {
      await SettingsSync.saveSizes(buf);
      if (mounted) toast(context, 'Kebutuhan kain disimpan. Harga bahan pelanggan ikut berubah.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _addSize() async {
    final n = await askText(context, 'Tambah ukuran', 'Mis. 3XL');
    if (n == null || n.isEmpty || buf[product]!.containsKey(n)) return;
    final vals = buf[product]!.values;
    setState(() => buf[product]![n] = vals.isEmpty ? 1.0 : vals.last);
  }

  @override
  Widget build(BuildContext context) {
    final sizes = buf[product]!;
    return Screen(title: 'Kebutuhan kain', back: true, action: saveAction(_save), children: [
      Chips(buf.keys.toList(), (x) => x == product, (x) => setState(() => product = x)),
      SectionRow('Berapa meter tiap ukuran · $product'),
      Box(
        child: Column(children: [
          for (final e in sizes.entries.toList())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: Text(e.key, style: t(15, w: FontWeight.w800))),
                SizedBox(
                  width: 78,
                  child: TextFormField(
                    key: ValueKey('$product-${e.key}'),
                    initialValue: _fmt(e.value),
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: t(14, w: FontWeight.w700),
                    onChanged: (v) {
                      final d = double.tryParse(v.replaceAll(',', '.'));
                      if (d != null) setState(() => sizes[e.key] = d);
                    },
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: C.sand,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(width: 40, child: Text('meter', style: t(12.5, color: C.muted))),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Hapus ukuran',
                  onPressed: sizes.length > 1 ? () => setState(() => sizes.remove(e.key)) : null,
                  icon: const Icon(Icons.close, size: 18, color: C.muted),
                ),
              ]),
            ),
        ]),
      ),
      Align(alignment: Alignment.centerLeft, child: OutChip('+ Tambah ukuran', _addSize)),
    ]);
  }
}
