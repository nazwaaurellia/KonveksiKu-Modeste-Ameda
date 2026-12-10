import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/order_ui.dart';
import '../../core/settings_sync.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'admin_ui.dart';

/// Metode pembayaran yang tampil di halaman pembayaran pelanggan. Perubahan langsung berlaku.
class PaymentSettingsScreen extends StatefulWidget {
  const PaymentSettingsScreen({super.key});
  @override
  State<PaymentSettingsScreen> createState() => _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState extends State<PaymentSettingsScreen> {
  /// Tampilkan perubahan, lalu simpan ke server. Kalau gagal, data dikembalikan dari server.
  Future<void> _changed() async {
    AppStore.I.refresh();
    setState(() {});
    try {
      await SettingsSync.savePay();
    } on ApiException catch (e) {
      if (mounted) toast(context, 'Gagal menyimpan: ${e.message}');
      try {
        await SettingsSync.load();
      } catch (_) {}
      if (mounted) setState(() {});
    }
  }

  Future<void> _editNumber(Map<String, String> m, String key) async {
    final v = await askText(context, 'Nomor $key', 'Nomor rekening / HP', initial: m[key] ?? '');
    if (v != null && v.isNotEmpty) {
      m[key] = v;
      _changed();
    }
  }

  Future<void> _addTo(Map<String, String> m, Set<String> on, String what) async {
    final name = await askText(context, 'Tambah $what', 'Nama $what');
    if (name == null || name.isEmpty || m.containsKey(name)) return;
    if (!mounted) return;
    final no = await askText(context, 'Nomor $name', 'Nomor rekening / HP');
    if (no == null || no.isEmpty) return;
    m[name] = no;
    on.add(name);
    _changed();
  }

  Widget _method(Map<String, String> m, Set<String> on, String key, bool last) => SettingRow(
        key,
        sub: m[key],
        last: last,
        onTap: () => _editNumber(m, key),
        chevron: false,
        dense: true,
        trailing: _sw(on.contains(key), (v) {
          v ? on.add(key) : on.remove(key);
          _changed();
        }),
      );

  Widget _sw(bool v, ValueChanged<bool> onChanged) => Transform.scale(
        scale: .78,
        child: Switch(
          value: v,
          onChanged: onChanged,
          activeColor: Colors.white,
          activeTrackColor: C.green,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: const Color(0xFFD9C9A3),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );

  Future<void> _pickQris() async {
    final f = await pickFile(image: true);
    if (f?.bytes == null) return;
    try {
      await SettingsSync.uploadQris(f!.name, f.bytes!);
      if (mounted) {
        setState(() {});
        toast(context, 'Gambar QRIS diperbarui');
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final banks = kPay.banks.keys.toList();
    final wallets = kPay.wallets.keys.toList();
    return Screen(title: 'Metode pembayaran', back: true, children: [
      Box(
        child: SettingRow('Atas nama', sub: kPay.holder, last: true, dense: true, onTap: () async {
          final v = await askText(context, 'Atas nama', 'Nama pemilik rekening', initial: kPay.holder);
          if (v != null && v.isNotEmpty) {
            kPay.holder = v;
            _changed();
          }
        }),
      ),
      const SectionRow('Transfer bank'),
      Box(child: Column(children: [for (var i = 0; i < banks.length; i++) _method(kPay.banks, kPay.bankOn, banks[i], i == banks.length - 1)])),
      Align(alignment: Alignment.centerLeft, child: OutChip('+ Tambah bank', () => _addTo(kPay.banks, kPay.bankOn, 'bank'))),
      const SectionRow('QRIS'),
      Box(
        child: Column(children: [
          SettingRow('QRIS', sub: kPay.qrisBytes == null ? 'Memakai gambar bawaan' : 'Memakai gambar yang kamu unggah', chevron: false, dense: true,
              trailing: _sw(kPay.qrisOn, (v) {
                kPay.qrisOn = v;
                _changed();
              })),
          SettingRow('Ganti gambar QRIS', sub: 'Unggah kode QR dari bank atau penyedia QRIS', dense: true, onTap: _pickQris, last: kPay.qrisBytes == null),
          if (kPay.qrisBytes != null)
            SettingRow('Pakai gambar bawaan', dense: true, onTap: () async {
              try {
                await SettingsSync.deleteQris();
                if (mounted) setState(() {});
              } on ApiException catch (e) {
                if (mounted) toast(context, e.message);
              }
            }, last: true),
        ]),
      ),
      const SectionRow('E-wallet'),
      Box(child: Column(children: [for (var i = 0; i < wallets.length; i++) _method(kPay.wallets, kPay.walletOn, wallets[i], i == wallets.length - 1)])),
      Align(alignment: Alignment.centerLeft, child: OutChip('+ Tambah e-wallet', () => _addTo(kPay.wallets, kPay.walletOn, 'e-wallet'))),
    ]);
  }
}
