import 'package:flutter/material.dart';
import '../../core/chat_sync.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../customer/chat_screen.dart';
import 'admin_ui.dart';

/// Daftar chat dengan pelanggan. Pesan terhubung dengan halaman Chat admin di sisi pelanggan.
class AdminChatListScreen extends StatelessWidget {
  const AdminChatListScreen({super.key});

  static String _when(DateTime d) {
    final n = DateTime.now();
    if (d.year == n.year && d.month == n.month && d.day == n.day) {
      return '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day} ${kMonths[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        // Hanya pelanggan yang punya akun yang bisa dichat (pelanggan toko tanpa akun tidak ada di sini).
        final names = <String>{...ChatSync.ids.keys, ...s.chats.keys}.toList();
        DateTime? last(String n) => s.threadOf(n).isEmpty ? null : s.threadOf(n).last.at;
        names.sort((a, b) {
          final x = last(a), y = last(b);
          if (x == null && y == null) return a.compareTo(b);
          if (x == null) return 1;
          if (y == null) return -1;
          return y.compareTo(x);
        });
        return Screen(title: 'Chat', back: true, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('Chat dengan pelanggan. Balasanmu langsung muncul di halaman Chat admin milik pelanggan.', style: t(12.5, color: C.muted).copyWith(height: 1.45)),
          ),
          if (names.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('Belum ada pelanggan.', style: t(13, color: C.muted)))),
          for (final n in names)
            () {
              final thread = s.threadOf(n);
              final unread = s.unreadChat(n, asAdmin: true);
              final lastMsg = thread.isEmpty ? null : thread.last;
              final preview = lastMsg == null
                  ? 'Belum ada pesan'
                  : '${lastMsg.fromAdmin ? 'Kamu: ' : ''}${lastMsg.text.isNotEmpty ? lastMsg.text : 'Berkas: ${lastMsg.fileName}'}';
              return Box(
                onTap: () => go(context, ChatScreen(asAdmin: true, customer: n)),
                child: Row(children: [
                  CircleAvatar(radius: 22, backgroundColor: const Color(0xFFF1E4C8), child: Text(n[0].toUpperCase(), style: t(16, color: C.brown, w: FontWeight.w800))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(n, style: t(14.5, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(preview,
                          style: t(12.5, color: unread > 0 ? C.ink : C.muted, w: unread > 0 ? FontWeight.w700 : FontWeight.w500)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    if (lastMsg != null) Text(_when(lastMsg.at), style: t(11.5, color: C.muted)),
                    if (unread > 0) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: C.brown, shape: BoxShape.circle),
                        child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ]),
                ]),
              );
            }(),
        ]);
      });
}
