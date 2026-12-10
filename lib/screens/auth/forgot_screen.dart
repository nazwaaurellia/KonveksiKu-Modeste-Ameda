import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/auth_shell.dart';
import '../../core/profile_sync.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Lupa kata sandi: kirim kode, cek kode, lalu atur kata sandi baru.
class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final login = TextEditingController(), code = TextEditingController(), pass = TextEditingController(), pass2 = TextEditingController();
  int step = 0; // 0 = isi email/HP, 1 = isi kode, 2 = kata sandi baru
  bool busy = false;

  @override
  void dispose() {
    login.dispose();
    code.dispose();
    pass.dispose();
    pass2.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await job();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _send() async {
    if (login.text.trim().isEmpty) return toast(context, 'Isi email atau nomor HP dulu');
    await _run(() async {
      final msg = await ProfileSync.sendResetCode(login.text);
      if (!mounted) return;
      setState(() => step = 1);
      toast(context, msg);
    });
  }

  Future<void> _verify() async {
    if (code.text.trim().length != 6) return toast(context, 'Kode harus 6 digit');
    await _run(() async {
      await ProfileSync.verifyResetCode(login.text, code.text);
      if (mounted) setState(() => step = 2);
    });
  }

  Future<void> _reset() async {
    if (pass.text.length < 8) return toast(context, 'Kata sandi minimal 8 karakter');
    if (pass.text != pass2.text) return toast(context, 'Kata sandi tidak sama');
    await _run(() async {
      await ProfileSync.resetPassword(login.text, code.text, pass.text);
      if (!mounted) return;
      toast(context, 'Kata sandi diganti. Silakan masuk.');
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) => AuthShell('Pemulihan akun', [
        AuthTitle('Lupa kata sandi',
            subtitle: step == 0
                ? 'Masukkan email atau nomor HP. Kami kirim kode verifikasi 6 digit ke email akunmu.'
                : (step == 1 ? 'Masukkan kode 6 digit yang dikirim ke email akunmu. Berlaku 15 menit.' : 'Buat kata sandi baru untuk akunmu.')),
        if (step == 0) ...[
          Fld('Email atau nomor HP', 'sari@gmail.com', ctrl: login, keyboard: TextInputType.emailAddress),
          Btn(busy ? 'Mengirim...' : 'Kirim kode', large: true, busy ? null : _send),
        ],
        if (step == 1) ...[
          Fld('Kode verifikasi', '6 digit', ctrl: code, keyboard: TextInputType.number),
          Btn(busy ? 'Memeriksa...' : 'Verifikasi', large: true, busy ? null : _verify),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: busy ? null : _send,
              child: Text('Kirim ulang kode', style: t(12, color: C.brown, w: FontWeight.w700)),
            ),
          ),
        ],
        if (step == 2) ...[
          Fld('Kata sandi baru', 'Minimal 8 karakter', ctrl: pass, obscure: true),
          Fld('Ulangi kata sandi baru', 'Ketik ulang', ctrl: pass2, obscure: true),
          Btn(busy ? 'Menyimpan...' : 'Simpan kata sandi', large: true, busy ? null : _reset),
        ],
        const SizedBox(height: 12),
        Center(
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text('Ingat sandi? Masuk', style: t(12, color: C.brown, w: FontWeight.w700)),
            ),
          ),
        ),
      ]);
}
