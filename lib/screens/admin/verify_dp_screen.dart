import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/order_sync.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/order_ui.dart';
import '../../core/widgets.dart';

/// Verifikasi DP: lihat bukti transfer, cek, lalu setujui atau tolak.
class VerifyDpScreen extends StatefulWidget {
  final Order order;
  const VerifyDpScreen(this.order, {super.key});
  @override
  State<VerifyDpScreen> createState() => _VerifyDpScreenState();
}

class _VerifyDpScreenState extends State<VerifyDpScreen> {
  bool amountOk = false, nameOk = false, fundsOk = false;

  Order get o => widget.order;

  /// "Transfer bank BRI" -> "rekening BRI"; "E-wallet DANA" -> "akun DANA"; QRIS -> "rekening QRIS".
  String get _target {
    final m = o.payMethod;
    if (m.startsWith('Transfer bank ')) return 'rekening ${m.substring(14)}';
    if (m.startsWith('E-wallet ')) return 'akun ${m.substring(9)}';
    return m == 'QRIS' ? 'rekening QRIS' : 'rekening';
  }

  Future<void> _reject() async {
    final r = await askText(context, 'Tolak DP', 'Alasan untuk pelanggan, mis. foto bukti buram');
    if (r == null || !mounted) return;
    try {
      await OrderSync.rejectDp(o, r);
      if (!mounted) return;
      toast(context, 'DP ditolak. Pelanggan diminta mengirim ulang.');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _approve() async {
    if (!(amountOk && nameOk && fundsOk)) return toast(context, 'Centang semua pengecekan dulu');
    try {
      await OrderSync.verifyDp(o);
      if (!mounted) return;
      toast(context, 'DP ${o.id} terverifikasi');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _check(String text, bool v, ValueChanged<bool> on, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: C.sand))),
        child: Row(children: [
          Expanded(child: Text(text, style: t(13.5, w: FontWeight.w700))),
          Transform.scale(
            scale: .85,
            child: Switch(
              value: v,
              onChanged: on,
              activeColor: Colors.white,
              activeTrackColor: C.green,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFD9C9A3),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Live((context, s) => Screen(
        title: 'Verifikasi DP',
        back: true,
        bottom: Column(mainAxisSize: MainAxisSize.min, children: [
          Btn('Setujui DP', _approve),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _reject,
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: C.red, width: 1.2), shape: const StadiumBorder()),
                  child: Text('Tolak dan beri alasan', style: t(13.5, color: C.red, w: FontWeight.w600)),
                ),
              ),
            ),
          ),
        ]),
        children: [
          Box(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.title, style: t(16, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('#${o.id} · ${o.customer} · ${o.qty} pcs', style: t(12, color: C.muted)),
                  ]),
                ),
                Tag(o.status == St.menungguVerifikasi ? 'Menunggu verifikasi' : o.label),
              ]),
              Divider(height: 22, color: C.sand),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Total pesanan', style: t(13, color: C.muted)),
                Text(rp(o.total), style: t(13, w: FontWeight.w700)),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('DP 50% yang harus masuk', style: t(13, w: FontWeight.w800))),
                Text(rp(o.dp), style: h(22)),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Metode', style: t(13, color: C.muted)),
                Text(o.payMethod, style: t(13, w: FontWeight.w700)),
              ]),
            ]),
          ),
          const Label('Bukti transfer'),
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(color: const Color(0xFFE6D5AE), borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: o.proofBytes != null
                ? Image.memory(o.proofBytes!, fit: BoxFit.contain)
                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.image_outlined, size: 38, color: C.brown),
                    const SizedBox(height: 10),
                    Text(o.proofName != null ? 'Berkas: ${o.proofName}' : 'Bukti transfer dari ${o.customer}', style: t(13, color: C.brown, w: FontWeight.w700)),
                  ]),
          ),
          const Label('Cek dulu'),
          Box(
            child: Column(children: [
              _check('Nominal sesuai ${rp(o.dp)}', amountOk, (v) => setState(() => amountOk = v)),
              _check('Nama pengirim sesuai', nameOk, (v) => setState(() => nameOk = v)),
              _check('Dana sudah masuk $_target', fundsOk, (v) => setState(() => fundsOk = v), last: true),
            ]),
          ),
          Box(
            color: const Color(0xFFFBEFD5),
            child: Text('Setelah disetujui, pelanggan langsung melihat "DP terverifikasi" di Lacak dan menerima notifikasi.',
                style: t(12.5, color: C.muted).copyWith(height: 1.45)),
          ),
        ],
      ));
}
