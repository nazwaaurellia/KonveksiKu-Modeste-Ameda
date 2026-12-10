import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_ui.dart';
import '../../core/settings_sync.dart';
import '../../core/shop_info.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Alamat, jam buka, dan status tutup sementara. Langsung dipakai kartu alamat di beranda pelanggan.
class ShopSettingsScreen extends StatefulWidget {
  const ShopSettingsScreen({super.key});
  @override
  State<ShopSettingsScreen> createState() => _ShopSettingsScreenState();
}

class _ShopSettingsScreenState extends State<ShopSettingsScreen> {
  late final name = TextEditingController(text: kShop.name);
  late final addr = TextEditingController(text: kShop.address);
  late bool same = kShop.sameEveryDay, closed = kShop.tempClosed;
  late int openMin = kShop.openMin, closeMin = kShop.closeMin;
  late final List<DayHours> days = [for (final d in kShop.days) d.copy()];

  @override
  void dispose() {
    name.dispose();
    addr.dispose();
    super.dispose();
  }

  Future<int?> _pick(int cur) async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    return t == null ? null : t.hour * 60 + t.minute;
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty || addr.text.trim().isEmpty) return toast(context, 'Nama dan alamat toko wajib diisi');
    if (same && closeMin <= openMin) return toast(context, 'Jam tutup harus setelah jam buka');
    for (final d in days) {
      if (!same && d.open && d.closeMin <= d.openMin) return toast(context, 'Jam tutup harus setelah jam buka');
    }
    try {
      await SettingsSync.saveShop(
        name: name.text.trim(),
        address: addr.text.trim(),
        same: same,
        openMin: openMin,
        closeMin: closeMin,
        days: days,
        closed: closed,
      );
      if (mounted) toast(context, 'Pengaturan toko disimpan');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _time(String label, int v, VoidCallback onTap) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: t(12, color: C.muted)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 46,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE6D7B5))),
              child: Row(children: [
                Expanded(child: Text(fmtMin(v), style: t(14, w: FontWeight.w700))),
                const Icon(Icons.schedule, size: 18, color: C.muted),
              ]),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Alamat & jam buka',
      back: true,
      action: saveAction(_save),
      bottom: Btn('Simpan perubahan', _save),
      children: [
        Fld('Nama toko', 'Nama toko', ctrl: name, onChanged: (_) => setState(() {})),
        Fld('Alamat lengkap', 'Jalan, kelurahan, kota', ctrl: addr, lines: 3, onChanged: (_) => setState(() {})),
        const SectionRow('Jam buka'),
        ToggleCard('Sama setiap hari', 'Matikan untuk mengatur jam per hari', same, (v) => setState(() => same = v)),
        if (same)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(children: [
              _time('Buka', openMin, () async {
                final v = await _pick(openMin);
                if (v != null) setState(() => openMin = v);
              }),
              const SizedBox(width: 12),
              _time('Tutup', closeMin, () async {
                final v = await _pick(closeMin);
                if (v != null) setState(() => closeMin = v);
              }),
            ]),
          )
        else
          Box(
            child: Column(children: [
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    SizedBox(width: 64, child: Text(kDayNames[i], style: t(13.5, w: FontWeight.w700))),
                    Switch(
                      value: days[i].open,
                      activeColor: Colors.white,
                      activeTrackColor: C.green,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFFD9C9A3),
                      onChanged: (v) => setState(() => days[i].open = v),
                    ),
                    const Spacer(),
                    if (days[i].open) ...[
                      TextButton(
                        onPressed: () async {
                          final v = await _pick(days[i].openMin);
                          if (v != null) setState(() => days[i].openMin = v);
                        },
                        child: Text(fmtMin(days[i].openMin), style: t(13.5, color: C.brown, w: FontWeight.w700)),
                      ),
                      Text('–', style: t(13, color: C.muted)),
                      TextButton(
                        onPressed: () async {
                          final v = await _pick(days[i].closeMin);
                          if (v != null) setState(() => days[i].closeMin = v);
                        },
                        child: Text(fmtMin(days[i].closeMin), style: t(13.5, color: C.brown, w: FontWeight.w700)),
                      ),
                    ] else
                      Text('Tutup', style: t(13, color: C.muted)),
                  ]),
                ),
            ]),
          ),
        const SectionRow('Tutup sementara'),
        ToggleCard('Tandai toko tutup', "Pelanggan melihat 'Tutup sementara' dan diminta menunda antar barang.", closed, (v) => setState(() => closed = v)),
        const SizedBox(height: 8),
      ],
    );
  }
}
