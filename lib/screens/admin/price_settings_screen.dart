import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_ui.dart';
import '../../core/settings_sync.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Atur harga: ongkos jahit, bahan, dan bordir. Dipakai langsung oleh form pelanggan.
class PriceSettingsScreen extends StatefulWidget {
  const PriceSettingsScreen({super.key});
  @override
  State<PriceSettingsScreen> createState() => _PriceSettingsScreenState();
}

class _PriceSettingsScreenState extends State<PriceSettingsScreen> {
  late final Map<String, int> sew = {...kPrices.sewFee};
  late final Map<String, int> fab = {...kPrices.fabricPerM};
  late final Map<String, int> bor = {...kPrices.bordir};
  late int other = kPrices.bordirOther;
  bool allSew = false, allFab = false;

  Future<int?> _ask(String title, int cur) async {
    final v = await askText(context, title, 'Harga (angka)', initial: cur > 0 ? '$cur' : '');
    return v == null ? null : parseNum(v);
  }

  Future<void> _edit(Map<String, int> m, String key) async {
    final v = await _ask(key, m[key] ?? 0);
    if (v != null) setState(() => m[key] = v);
  }

  Future<void> _add(Map<String, int> m, String what, String hint) async {
    final name = await askText(context, 'Tambah $what', hint);
    if (name == null || name.isEmpty || m.containsKey(name)) return;
    if (!mounted) return;
    final v = await _ask(name, 0);
    if (v != null) setState(() => m[name] = v);
  }

  Future<void> _save() async {
    try {
      await SettingsSync.savePrices(sew: sew, fab: fab, bor: bor, other: other);
      if (mounted) toast(context, 'Harga disimpan. Pesanan baru memakai harga ini.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _rows(Map<String, int> m, List<String> keys) => Box(
        child: Column(children: [
          for (var i = 0; i < keys.length; i++)
            SettingRow(keys[i], value: rp(m[keys[i]] ?? 0), onTap: () => _edit(m, keys[i]), last: i == keys.length - 1),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final sewKeys = sew.keys.toList();
    final fabKeys = fab.keys.toList();
    final borKeys = bor.keys.toList()..sort((a, b) => (parseNum(a) ?? 0).compareTo(parseNum(b) ?? 0));
    return Screen(title: 'Atur harga', back: true, action: saveAction(_save), children: [
      const SectionRow('Ongkos jahit', trailing: 'per pcs'),
      _rows(sew, allSew ? sewKeys : sewKeys.take(5).toList()),
      WideOutBtn(allSew ? 'Tampilkan lebih sedikit' : 'Lihat semua produk ›', () => setState(() => allSew = !allSew)),
      const SectionRow('Bahan', trailing: 'per meter'),
      _rows(fab, allFab ? fabKeys : fabKeys.take(3).toList()),
      if (allFab) WideOutBtn('+ Tambah bahan', () => _add(fab, 'bahan', 'Nama bahan')),
      WideOutBtn(allFab ? 'Tampilkan lebih sedikit' : 'Lihat semua bahan ›', () => setState(() => allFab = !allFab)),
      const SectionRow('Bordir', trailing: 'per pcs, per posisi'),
      Box(
        child: Column(children: [
          for (final k in borKeys) SettingRow(k, value: rp(bor[k] ?? 0), onTap: () => _edit(bor, k)),
          SettingRow('Ukuran lain',
              sub: 'Dikonfirmasi admin sebelum DP', value: other > 0 ? rp(other) : null, last: true, onTap: () async {
            final v = await _ask('Ukuran lain', other);
            if (v != null) setState(() => other = v);
          }),
        ]),
      ),
      WideOutBtn('+ Tambah ukuran bordir', () => _add(bor, 'ukuran bordir', 'Mis. 7 cm')),
    ]);
  }
}
