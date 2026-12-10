import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class ApiUpload {
  final String field, filename;
  final Uint8List bytes;
  const ApiUpload(this.field, this.bytes, this.filename);
}

/// Klien HTTP ke API Laravel: alamat server, token, dan helper GET/POST/PUT/DELETE.
class Api {
  Api._();
  static final Api I = Api._();

  static const _env = String.fromEnvironment('API_URL');
  static const _kToken = 'api_token';

  /// Chrome/Windows: localhost. Emulator Android: 10.0.2.2.
  /// HP asli: jalankan dengan --dart-define=API_URL=http://IP-LAPTOP:8000/api
  static String get base {
    if (_env.isNotEmpty) return _env;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api';
    return 'http://localhost:8000/api';
  }

  String? token;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString(_kToken);
  }

  /// [persist] true = token disimpan di perangkat ("Ingat saya").
  Future<void> setToken(String? t, {bool persist = true}) async {
    token = t;
    final p = await SharedPreferences.getInstance();
    if (t != null && persist) {
      await p.setString(_kToken, t);
    } else {
      await p.remove(_kToken);
    }
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? q]) => Uri.parse('$base$path').replace(queryParameters: q);

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers));
  Future<dynamic> post(String path, [Object? body]) =>
      _send(() => http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));
  Future<dynamic> put(String path, [Object? body]) =>
      _send(() => http.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));
  Future<dynamic> delete(String path) => _send(() => http.delete(_uri(path), headers: _headers));

  Future<dynamic> _send(Future<http.Response> Function() call) async {
    final http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException('Tidak bisa terhubung ke server. Pastikan server menyala dan alamat benar.');
    }
    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(res.body);
      } catch (_) {}
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    var msg = 'Terjadi kesalahan (${res.statusCode})';
    if (body is Map) {
      final errs = body['errors'];
      if (errs is Map && errs.isNotEmpty) {
        final first = errs.values.first;
        msg = first is List && first.isNotEmpty ? '${first.first}' : '$first';
      } else if (body['message'] is String) {
        msg = body['message'] as String;
      }
    }
    if (res.statusCode == 401) await setToken(null);
    throw ApiException(msg, res.statusCode);
  }

  /// Kirim form multipart: [fields] (kunci boleh bertingkat, mis. "colors[0]") dan [files].
  Future<dynamic> postMultipart(String path, Map<String, String> fields, List<ApiUpload> files) => _send(() async {
        final req = http.MultipartRequest('POST', _uri(path))
          ..headers.addAll({'Accept': 'application/json', if (token != null) 'Authorization': 'Bearer $token'})
          ..fields.addAll(fields);
        for (final f in files) {
          req.files.add(http.MultipartFile.fromBytes(f.field, f.bytes, filename: f.filename));
        }
        return http.Response.fromStream(await req.send());
      });

  /// Unggah satu berkas (multipart). [field] = nama kolom di server.
  Future<dynamic> postFile(String path, String field, Uint8List bytes, String filename) =>
      postMultipart(path, {}, [ApiUpload(field, bytes, filename)]);

  /// Unduh berkas privat (butuh token), mis. gambar QRIS.
  Future<Uint8List> getBytes(String path) async {
    final http.Response res;
    try {
      res = await http
          .get(_uri(path), headers: {'Accept': '*/*', if (token != null) 'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException('Tidak bisa terhubung ke server.');
    }
    if (res.statusCode != 200) throw ApiException('Berkas tidak ditemukan', res.statusCode);
    return res.bodyBytes;
  }

  // ---------- Auth ----------
  Future<Map<String, dynamic>> login(String login, String password, {bool remember = true}) async {
    final r = await post('/login', {'login': login.trim(), 'password': password}) as Map;
    await setToken(r['token'] as String, persist: remember);
    return Map<String, dynamic>.from(r['user'] as Map);
  }

  Future<Map<String, dynamic>> register(String name, String email, String phone, String password) async {
    final r = await post('/register', {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      'password': password,
    }) as Map;
    // Setelah daftar, pengguna diminta masuk sendiri (alur aplikasi): token tidak disimpan.
    return Map<String, dynamic>.from(r['user'] as Map);
  }

  Future<void> logout() async {
    try {
      if (token != null) await post('/logout');
    } catch (_) {}
    await setToken(null);
  }
}
