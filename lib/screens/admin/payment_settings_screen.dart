import 'package:flutter/material.dart';
import '../../core/files.dart';
import '../../core/order_ui.dart';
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
  void _changed() {
    AppStore.I.refresh();
    setState(() {});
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
        trailing: Switch(
          value: on.contains(key),
          activeColor: Colors.white,
          activeTrackColor: C.green,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: const Color(0xFFD9C9A3),
          onChanged: (v) {
            v ? on.add(key) : on.remove(key);
            _changed();
          },
        ),
      );

  Future<void> _pickQris() async {
    final f = await pickFile(image: true);
    if (f?.bytes != null) {
      kPay.qrisBytes = f!.bytes;
      _changed();
      if (mounted) toast(context, 'Gambar QRIS diperbarui');
    }
  }

  @override
  Widget build(BuildContext context) {
    final banks = kPay.banks.keys.toList();
    final wallets = kPay.wallets.keys.toList();
    return Screen(title: 'Metode pembayaran', back: true, children: [
      Box(
        child: SettingRow('Atas nama', sub: kPay.holder, last: true, onTap: () async {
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
          SettingRow('QRIS', sub: kPay.qrisBytes == null ? 'Memakai gambar bawaan' : 'Memakai gambar yang kamu unggah', chevron: false,
              trailing: Switch(
                value: kPay.qrisOn,
                activeColor: Colors.white,
                activeTrackColor: C.green,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD9C9A3),
                onChanged: (v) {
                  kPay.qrisOn = v;
                  _changed();
                },
              )),
          SettingRow('Ganti gambar QRIS', sub: 'Unggah kode QR dari bank atau penyedia QRIS', onTap: _pickQris, last: kPay.qrisBytes == null),
          if (kPay.qrisBytes != null)
            SettingRow('Pakai gambar bawaan', onTap: () {
              kPay.qrisBytes = null;
              _changed();
            }, last: true),
        ]),
      ),
      const SectionRow('E-wallet'),
      Box(child: Column(children: [for (var i = 0; i < wallets.length; i++) _method(kPay.wallets, kPay.walletOn, wallets[i], i == wallets.length - 1)])),
      Align(alignment: Alignment.centerLeft, child: OutChip('+ Tambah e-wallet', () => _addTo(kPay.wallets, kPay.walletOn, 'e-wallet'))),
    ]);
  }
}
