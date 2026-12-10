import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/settings_sync.dart';
import '../../core/shell.dart';
import '../../core/shop_info.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../customer/chat_screen.dart';
import 'admin_chat_screen.dart';
import 'admin_ui.dart';
import 'design_review_screen.dart';
import 'report_screen.dart';
import 'verify_dp_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// Pemasukan (DP + pelunasan yang sudah masuk) untuk pesanan yang dibuat dalam rentang tanggal.
  static int _income(AppStore s, DateTime a, DateTime b) => s.orders.where((o) {
        final d = orderDate(o);
        return d != null && !d.isBefore(a) && !d.isAfter(b);
      }).fold<int>(0, (x, o) => x + o.dpPaid);

  Widget _tile(BuildContext context, IconData icon, int n, String label, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.ink.withOpacity(.05)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: const Color(0xFFF6EBD2), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 19, color: C.brown),
                ),
                const Spacer(),
                Text('$n', style: h(26)),
              ]),
              const SizedBox(height: 10),
              Text(label, style: t(12.5, color: C.muted)),
            ]),
          ),
        ),
      );

  Widget _action(IconData icon, Color tint, Color fg, String title, String sub, String button, VoidCallback onTap, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: C.sand))),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: tint, shape: BoxShape.circle), child: Icon(icon, size: 19, color: fg)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t(13.5, w: FontWeight.w800)),
              const SizedBox(height: 1),
              Text(sub, style: t(12, color: C.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 32,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: C.brown,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: const StadiumBorder(),
              ),
              child: Text(button, style: t(12, color: Colors.white, w: FontWeight.w700)),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final mStart = DateTime(now.year, now.month, 1);
        final mEnd = DateTime(now.year, now.month + 1, 0);
        final pStart = DateTime(now.year, now.month - 1, 1);
        final pEnd = DateTime(now.year, now.month, 0);
        // Angka pemasukan dari server (sudah memakai tanggal pesanan yang tepat). Sebelum dimuat, hitung dari daftar pesanan.
        final d = s.dash;
        final inc = d?['income'] is Map ? Map<String, dynamic>.from(d!['income'] as Map) : null;
        int n0(dynamic v) => v is num ? v.toInt() : 0;
        final income = inc != null ? n0(inc['month']) : _income(s, mStart, mEnd);
        final prev = inc != null ? n0(inc['prev_month']) : _income(s, pStart, pEnd);
        final int? change = inc != null ? (inc['change'] is num ? n0(inc['change']) : null) : (prev == 0 ? null : ((income - prev) / prev * 100).round());
        final unpaid = inc != null
            ? n0(inc['unpaid'])
            : s.orders.where((o) => o.dpPaid > 0 && o.remaining > 0).fold<int>(0, (a, o) => a + o.remaining);
        var weeks = <int>[
          if (inc != null && inc['weeks'] is List) for (final w in inc['weeks'] as List) n0(w)
        ];
        if (weeks.isEmpty) {
          weeks = List<int>.filled(((mEnd.day - 1) ~/ 7) + 1, 0);
          for (final o in s.orders) {
            final dt = orderDate(o);
            if (dt != null && !dt.isBefore(mStart) && !dt.isAfter(mEnd)) weeks[(dt.day - 1) ~/ 7] += o.dpPaid;
          }
        }

        final active = s.orders.where((o) => o.status != St.diambil).length;
        final pending = s.pendingVerify;
        final ready = s.orders.where((o) => o.status == St.selesai).toList();
        final design = s.orders.where((o) => o.status == St.menungguDesain).toList();
        final unanswered = s.chats.keys.where((c) => s.threadOf(c).isNotEmpty && !s.threadOf(c).last.fromAdmin).toList();
        final low = s.stock.where((e) => e.low).toList();
        final open = !kShop.tempClosed;
        final hours = shopHoursToday();
        final sub = kShop.tempClosed
            ? 'Ditutup sementara. Pelanggan diminta menunda antar barang.'
            : (shopOpenNow() ? '${shopStatusNote()} · $hours' : '${shopStatusNote()} · $hours');

        final actions = <Widget>[];
        final rows = <Widget Function(bool)>[];
        for (final o in pending) {
          rows.add((last) => _action(Icons.account_balance_wallet_outlined, const Color(0xFFF6EBD2), C.brown, 'Verifikasi DP',
              '${o.title} · ${o.customer} · ${rp(o.dp)}', 'Cek', () => go(context, VerifyDpScreen(o)), last: last));
        }
        for (final o in s.orders.where((o) => o.payoffPending)) {
          rows.add((last) => _action(Icons.account_balance_wallet_outlined, const Color(0xFFD9EBE2), C.green, 'Verifikasi pelunasan',
              '${o.title} · ${o.customer} · ${rp(o.remaining)}', 'Cek', () => openAdminOrder(context, o), last: last));
        }
        for (final c in unanswered) {
          final m = s.threadOf(c).last;
          rows.add((last) => _action(Icons.chat_bubble_outline, const Color(0xFFF6EBD2), C.brown, 'Chat baru dari $c',
              m.text.isNotEmpty ? m.text : 'Berkas: ${m.fileName}', 'Balas', () => go(context, ChatScreen(asAdmin: true, customer: c)), last: last));
        }
        for (final o in design) {
          rows.add((last) => _action(Icons.brush_outlined, const Color(0xFFF6EBD2), C.brown, 'Tinjau desain', '${o.title} · ${o.customer}', 'Cek',
              () => go(context, DesignReviewScreen(order: o)), last: last));
        }
        if (low.isNotEmpty) {
          final names = low.take(2).map((e) => e.name).join(', ');
          rows.add((last) => _action(Icons.warning_amber_rounded, const Color(0xFFF6D9D6), C.red, 'Stok menipis',
              low.length > 2 ? '$names, dan ${low.length - 2} lainnya' : names, 'Cek', () => ShellScope.maybeOf(context)?.setTab(2), last: last));
        }
        for (final o in ready) {
          rows.add((last) => _action(Icons.check, const Color(0xFFD9EBE2), C.green, 'Siap diambil, belum diambil', '${o.title} · ${o.customer}', 'Lihat',
              () => openAdminOrder(context, o), last: last));
        }
        for (var i = 0; i < rows.length; i++) {
          actions.add(rows[i](i == rows.length - 1));
        }

        return Screen(children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: const Color(0xFFE6D7B5))),
              child: ClipOval(
                child: Image.asset('assets/images/logo_mark.png', fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(child: Text('MA', style: TextStyle(color: C.brown, fontWeight: FontWeight.w800)))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kShop.name, style: t(16, w: FontWeight.w800)),
                Text('${kDayLong[today.weekday - 1]}, ${today.day} ${kMonths[today.month - 1]} ${today.year}', style: t(12, color: C.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Box(
            child: Row(children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: open ? C.green : C.red, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(open ? 'Toko buka' : 'Toko tutup sementara', style: t(14, w: FontWeight.w800)),
                  const SizedBox(height: 1),
                  Text(sub, style: t(12, color: C.muted)),
                ]),
              ),
              Transform.scale(
                scale: .85,
                child: Switch(
                  value: open,
                  activeColor: Colors.white,
                  activeTrackColor: C.green,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFD9C9A3),
                  onChanged: (v) async {
                    kShop.tempClosed = !v;
                    s.refresh();
                    try {
                      await SettingsSync.setShopOpen(v);
                    } on ApiException catch (e) {
                      kShop.tempClosed = v; // kembalikan ke keadaan semula
                      s.refresh();
                      if (context.mounted) toast(context, e.message);
                    }
                  },
                ),
              ),
            ]),
          ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFFA0680F), Color(0xFF6B4309)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Pemasukan bulan ini', style: t(12.5, color: Colors.white70))),
                if (change != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(10)),
                    child: Text('${change >= 0 ? '+' : ''}$change% dari ${_months[pStart.month - 1]}', style: t(11.5, color: Colors.white, w: FontWeight.w700)),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(rp(income), style: h(32, Colors.white)),
              const SizedBox(height: 8),
              SizedBox(height: 56, width: double.infinity, child: CustomPaint(painter: _Spark(weeks))),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text('Belum masuk ${rp(unpaid)}', style: t(12.5, color: Colors.white70))),
                GestureDetector(
                  onTap: () => go(context, const ReportScreen()),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Lihat laporan', style: t(12.5, color: Colors.white, w: FontWeight.w800)),
                    const Icon(Icons.chevron_right, size: 18, color: Colors.white),
                  ]),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            _tile(context, Icons.assignment_outlined, active, 'Pesanan aktif', () => ShellScope.maybeOf(context)?.setTab(1)),
            const SizedBox(width: 12),
            _tile(context, Icons.credit_card_outlined, pending.length, 'DP perlu dicek',
                () => pending.isNotEmpty ? go(context, VerifyDpScreen(pending.first)) : ShellScope.maybeOf(context)?.setTab(1)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _tile(context, Icons.chat_bubble_outline, unanswered.length, 'Chat belum dibalas', () => go(context, const AdminChatListScreen())),
            const SizedBox(width: 12),
            _tile(context, Icons.check, ready.length, 'Siap diambil', () => ShellScope.maybeOf(context)?.setTab(1)),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 22, 0, 10),
            child: Row(children: [
              Expanded(child: Text('Perlu tindakan', style: t(15, w: FontWeight.w800))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFF1DFB5), borderRadius: BorderRadius.circular(10)),
                child: Text('${rows.length}', style: t(12, color: C.brown, w: FontWeight.w800)),
              ),
            ]),
          ),
          Box(
            child: actions.isEmpty
                ? Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('Tidak ada yang perlu ditindak sekarang.', style: t(13, color: C.muted)))
                : Column(children: actions),
          ),
        ]);
      });
}

/// Garis kecil pemasukan per minggu.
class _Spark extends CustomPainter {
  final List<int> v;
  _Spark(this.v);
  @override
  void paint(Canvas c, Size s) {
    final maxV = v.fold<int>(1, (a, b) => b > a ? b : a);
    final pts = <Offset>[
      for (var i = 0; i < v.length; i++)
        Offset(v.length == 1 ? s.width / 2 : s.width * i / (v.length - 1), s.height - 6 - (s.height - 14) * v[i] / maxV),
    ];
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = pts[i - 1], p1 = pts[i];
      final mid = (p0.dx + p1.dx) / 2;
      path.cubicTo(mid, p0.dy, mid, p1.dy, p1.dx, p1.dy);
    }
    c.drawPath(path, line);
    c.drawCircle(pts.last, 4.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _Spark old) => old.v != v;
}
