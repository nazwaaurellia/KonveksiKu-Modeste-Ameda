import 'dart:typed_data';
import 'api.dart';
import 'chat_sync.dart';
import 'files.dart';
import 'notif_sync.dart';
import 'order_sync.dart';
import 'store.dart';

/// Profil, foto, kata sandi, dan lupa sandi lewat API.
class ProfileSync {
  /// Foto profil mengikuti akun yang masuk: unduh kalau ada, kosongkan kalau tidak.
  static Future<void> loadAvatar(Map<String, dynamic> user) async {
    if (user['avatar_url'] == null) {
      kAvatar.value = null;
      return;
    }
    try {
      kAvatar.value = await Api.I.getBytes('/me/avatar');
    } catch (_) {
      kAvatar.value = null;
    }
  }

  /// Kirim kode 6 angka ke email BARU sebelum email diganti.
  static Future<void> sendEmailCode(String email) async {
    await Api.I.post('/me/email-code', {'email': email.trim()});
  }

  /// Simpan nama, email, dan nomor HP. [code] wajib kalau email berganti.
  static Future<void> save({required String name, required String email, required String phone, String? code}) async {
    final s = AppStore.I;
    final old = s.userName;
    final u = await Api.I.put('/me', {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      if (code != null && code.isNotEmpty) 'code': code,
    }) as Map;
    s.applyUser(Map<String, dynamic>.from(u));
    if (old != s.userName) {
      // Chat dan notifikasi dikunci dengan nama pelanggan, jadi muat ulang dengan nama baru.
      s.chats.remove(old);
      await Future.wait([
        OrderSync.loadMine().catchError((_) {}),
        ChatSync.loadMine().catchError((_) {}),
        NotifSync.load().catchError((_) {}),
      ]);
    }
  }

  static Future<void> uploadAvatar(Uint8List bytes, String filename) async {
    await Api.I.postFile('/me/avatar', 'photo', bytes, filename);
    kAvatar.value = bytes;
  }

  /// Ganti kata sandi. Perangkat lain otomatis keluar.
  static Future<void> changePassword(String current, String next) async {
    await Api.I.put('/me/password', {'current_password': current, 'password': next});
  }

  // ---------- Lupa kata sandi ----------
  static Future<String> sendResetCode(String login) async {
    final r = await Api.I.post('/forgot-password', {'login': login.trim()});
    return r is Map && r['message'] is String ? r['message'] as String : 'Kode verifikasi dikirim.';
  }

  static Future<void> verifyResetCode(String login, String code) async {
    await Api.I.post('/verify-reset-code', {'login': login.trim(), 'code': code.trim()});
  }

  static Future<void> resetPassword(String login, String code, String password) async {
    await Api.I.post('/reset-password', {'login': login.trim(), 'code': code.trim(), 'password': password});
  }
}
