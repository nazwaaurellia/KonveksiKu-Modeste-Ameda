import 'dart:typed_data';
import 'api.dart';
import 'store.dart';

Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List _l(dynamic v) => v is List ? v : const [];

/// Chat pelanggan <-> admin dari/ke server. Satu percakapan per pelanggan,
/// disimpan di [AppStore.chats] dengan nama pelanggan sebagai kunci.
class ChatSync {
  /// Nama pelanggan -> id akunnya (dibutuhkan admin untuk membuka percakapan).
  static final Map<String, int> ids = {};
  static final Map<int, Uint8List> _files = {};
  static final Set<int> _fetching = {};
  static final Set<String> _opened = {}; // percakapan yang sudah dimuat penuh

  /// Kosongkan semua data chat dan notifikasi (dipanggil saat masuk).
  static void reset() {
    ids.clear();
    _files.clear();
    _fetching.clear();
    _opened.clear();
    final s = AppStore.I;
    s.chats.clear();
    s.chatUnreadSrv.clear();
    s.notifs.clear();
    s.adminNotifs.clear();
  }

  static ChatMsg _msg(Map<String, dynamic> j) {
    final id = (j['id'] as num).toInt();
    final m = ChatMsg(
      '${j['text'] ?? ''}',
      DateTime.tryParse('${j['at']}')?.toLocal() ?? DateTime.now(),
      j['from_admin'] == true,
      fileName: j['file_name'] == null ? null : '${j['file_name']}',
      fileBytes: _files[id],
      read: j['read'] == true,
    )..id = id;
    if (j['file_name'] != null && j['is_image'] == true && !_files.containsKey(id)) _fetch(id);
    return m;
  }

  /// Unduh gambar lampiran (privat, butuh token), lalu segarkan tampilan.
  static Future<void> _fetch(int id) async {
    if (!_fetching.add(id)) return;
    try {
      _files[id] = await Api.I.getBytes('/chat-files/$id');
      for (final list in AppStore.I.chats.values) {
        for (var i = 0; i < list.length; i++) {
          final m = list[i];
          if (m.id == id && m.fileBytes == null) {
            list[i] = ChatMsg(m.text, m.at, m.fromAdmin, fileName: m.fileName, fileBytes: _files[id], read: m.read)..id = id;
          }
        }
      }
      AppStore.I.refresh();
    } catch (_) {
      _fetching.remove(id);
    }
  }

  // ---------- Pelanggan ----------
  static Future<void> loadMine() async {
    final s = AppStore.I;
    final j = _m(await Api.I.get('/chat'));
    s.chats[s.userName] = [for (final e in _l(j['messages'])) _msg(_m(e))];
    s.refresh();
  }

  // ---------- Admin ----------
  /// Daftar percakapan: pelanggan beserta pesan terakhir dan jumlah belum dibaca.
  static Future<void> loadAdmin() async {
    final s = AppStore.I;
    for (final c in _l(await Api.I.get('/admin/customers'))) {
      final m = _m(c);
      if (m['id'] != null) ids['${m['name']}'] = (m['id'] as num).toInt();
    }
    final j = _m(await Api.I.get('/admin/chats'));
    final reload = <String>[];
    for (final e in _l(j['threads'])) {
      final t = _m(e);
      final c = _m(t['customer']);
      final name = '${c['name']}';
      ids[name] = (c['id'] as num).toInt();
      s.chatUnreadSrv[name] = (t['unread'] as num).toInt();
      final last = _msg(_m(t['last']));
      final cur = s.chats[name];
      if (_opened.contains(name) && cur != null && cur.isNotEmpty) {
        if (cur.last.id != last.id) reload.add(name);
      } else {
        s.chats[name] = [last];
      }
    }
    s.refresh();
    for (final n in reload) {
      await loadThread(n);
    }
  }

  /// Muat seluruh percakapan dengan satu pelanggan.
  static Future<void> loadThread(String name) async {
    final id = ids[name];
    if (id == null) return;
    final s = AppStore.I;
    final j = _m(await Api.I.get('/admin/chats/$id'));
    s.chats[name] = [for (final e in _l(j['messages'])) _msg(_m(e))];
    s.chatUnreadSrv[name] = (j['unread'] as num).toInt();
    _opened.add(name);
    s.refresh();
  }

  /// Muat ulang percakapan yang sedang dibuka (pelanggan atau admin).
  static Future<void> refreshThread(String who, {required bool asAdmin}) =>
      asAdmin ? loadThread(who) : loadMine();

  // ---------- Kirim dan tandai dibaca ----------
  /// Kirim pesan. Pelanggan boleh menyebut [order] agar admin tahu pesanan mana.
  static Future<void> send(String who, {required bool asAdmin, String text = '', Order? order, String? fileName, Uint8List? fileBytes}) async {
    final s = AppStore.I;
    final String path;
    if (asAdmin) {
      final id = ids[who];
      if (id == null) throw ApiException('$who tidak punya akun, jadi tidak bisa dichat.');
      path = '/admin/chats/$id';
    } else {
      path = '/chat';
    }
    final fields = <String, String>{
      if (text.trim().isNotEmpty) 'text': text.trim(),
      if (!asAdmin && order != null && order.apiId != 0) 'order_id': '${order.apiId}',
    };
    final files = [if (fileBytes != null) ApiUpload('file', fileBytes, fileName ?? 'berkas')];
    final j = _m(await Api.I.postMultipart(path, fields, files));
    final id = (j['id'] as num).toInt();
    if (fileBytes != null) _files[id] = fileBytes;
    (s.chats[who] ??= []).add(_msg(j));
    s.refresh();
  }

  /// Tandai pesan lawan bicara sudah dibaca: langsung di layar, lalu di server.
  static void markRead(String who, {required bool asAdmin}) {
    final s = AppStore.I;
    s.markChatRead(who, asAdmin: asAdmin);
    final String path;
    if (asAdmin) {
      final id = ids[who];
      if (id == null) return;
      path = '/admin/chats/$id/read';
    } else {
      path = '/chat/read';
    }
    Api.I.post(path).catchError((_) => null);
  }
}
