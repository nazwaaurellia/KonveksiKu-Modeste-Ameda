import 'package:flutter/material.dart';
import '../../core/files.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../admin/admin_ui.dart';
import 'track_detail_screen.dart';

class NotificationScreen extends StatelessWidget {
  /// admin = true menampilkan notifikasi admin (DP masuk, chat, stok menipis).
  final bool admin;
  const NotificationScreen({this.admin = false, super.key});

  static (IconData?, Color, Color) _style(NKind k) {
    switch (k) {
      case NKind.ready:
        return (Icons.check, const Color(0xFFD9EBE2), C.green);
      case NKind.photo:
        return (Icons.image_outlined, const Color(0xFFEBDDBC), C.brown);
      case NKind.chat:
        return (null, const Color(0xFFEBDDBC), C.brown);
      case NKind.stage:
        return (Icons.view_in_ar_outlined, const Color(0xFFF1D8A0), C.brown);
      case NKind.dp:
        return (Icons.account_balance_wallet_outlined, const Color(0xFFD9EBE2), C.green);
      case NKind.warn:
        return (Icons.warning_amber_rounded, const Color(0xFFF6D9D6), C.red);
    }
  }

  static String _time(Notif n, int daysAgo) {
    String two(int v) => v.toString().padLeft(2, '0');
    final hm = '${two(n.at.hour)}.${two(n.at.minute)}';
    if (daysAgo <= 0) return hm;
    final d = '${n.at.day} ${kMonths[n.at.month - 1]}';
    return daysAgo == 1 ? '$d, $hm' : d;
  }

  void _open(BuildContext context, AppStore s, Notif n) {
    s.markRead(n);
    final match = s.orders.where((o) => o.id == n.orderId);
    if (match.isNotEmpty) {
      admin ? openAdminOrder(context, match.first) : go(context, TrackDetailScreen(match.first));
    }
  }

  Widget _row(BuildContext context, AppStore s, Notif n, int daysAgo, bool last) {
    final (icon, bg, fg) = _style(n.kind);
    return InkWell(
      onTap: () => _open(context, s, n),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: n.read ? Colors.white : const Color(0xFFFFF6DE),
          border: last ? null : Border(bottom: BorderSide(color: n.read ? C.sand : Colors.white, width: n.read ? 1 : 3)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Center(child: icon == null ? ChatIcon(size: 20, color: fg) : Icon(icon, size: 22, color: fg)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.title, style: t(14, w: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(n.body, style: t(13).copyWith(height: 1.4)),
              const SizedBox(height: 4),
              Text(_time(n, daysAgo), style: t(11.5, color: C.muted)),
            ]),
          ),
          if (!n.read)
            Container(
              margin: const EdgeInsets.only(left: 8, top: 6),
              width: 9,
              height: 9,
              decoration: const BoxDecoration(color: C.brown, shape: BoxShape.circle),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final today = DateTime.now();
        final base = DateTime(today.year, today.month, today.day);
        int ago(Notif n) => base.difference(DateTime(n.at.year, n.at.month, n.at.day)).inDays;
        final source = admin ? s.adminNotifs : s.notifsOf(s.userName);
        final unread = source.where((x) => !x.read).length;
        final sorted = [...source]..sort((a, b) => b.at.compareTo(a.at));
        final groups = <String, List<Notif>>{'Hari ini': [], 'Kemarin': [], 'Lebih lama': []};
        for (final n in sorted) {
          final d = ago(n);
          groups[d <= 0 ? 'Hari ini' : (d == 1 ? 'Kemarin' : 'Lebih lama')]!.add(n);
        }
        return Screen(
          title: 'Notifikasi',
          back: true,
          action: unread > 0
              ? TextButton(
                  onPressed: () {
                    for (final n in source) {
                      n.read = true;
                    }
                    s.refresh();
                  }, child: Text('Tandai dibaca', style: t(12.5, color: C.brown, w: FontWeight.w700)))
              : null,
          children: [
            if (sorted.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(child: Text('Belum ada notifikasi.', style: t(13, color: C.muted))),
              ),
            for (final e in groups.entries)
              if (e.value.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 0, 10),
                  child: Text(e.key, style: t(13, color: C.muted, w: FontWeight.w700)),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 3))],
                  ),
                  child: Column(children: [
                    for (var i = 0; i < e.value.length; i++) _row(context, s, e.value[i], ago(e.value[i]), i == e.value.length - 1),
                  ]),
                ),
              ],
          ],
        );
      });
}
