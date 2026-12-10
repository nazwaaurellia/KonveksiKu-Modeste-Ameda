import 'api.dart';
import 'store.dart';

/// Notifikasi dari/ke server. Pelanggan mendapat miliknya, admin mendapat notifikasi admin.
class NotifSync {
  static NKind _kind(String? k) => switch (k) {
        'ready' => NKind.ready,
        'photo' => NKind.photo,
        'chat' => NKind.chat,
        'stage' => NKind.stage,
        'dp' => NKind.dp,
        _ => NKind.warn,
      };

  static Future<void> load() async {
    final s = AppStore.I;
    final j = await Api.I.get('/notifications');
    final items = j is Map && j['items'] is List ? j['items'] as List : const [];
    final list = <Notif>[
      for (final raw in items)
        if (raw is Map)
          Notif(
            '${raw['title']}',
            '${raw['body']}',
            DateTime.tryParse('${raw['at']}')?.toLocal() ?? DateTime.now(),
            _kind(raw['kind'] as String?),
            orderId: raw['order_code'] == null ? null : '${raw['order_code']}',
            read: raw['read'] == true,
            customer: s.isAdmin ? null : s.userName,
          )..id = (raw['id'] as num).toInt(),
    ];
    final target = s.isAdmin ? s.adminNotifs : s.notifs;
    target
      ..clear()
      ..addAll(list);
    s.refresh();
  }

  /// Tandai satu notifikasi dibaca: langsung di layar, lalu di server.
  static void markRead(Notif n) {
    if (n.read) return;
    AppStore.I.markRead(n);
    if (n.id != 0) Api.I.post('/notifications/${n.id}/read').catchError((_) => null);
  }

  static void markAll(List<Notif> source) {
    for (final n in source) {
      n.read = true;
    }
    AppStore.I.refresh();
    Api.I.post('/notifications/read-all').catchError((_) => null);
  }
}
