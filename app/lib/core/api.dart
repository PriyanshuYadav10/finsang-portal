import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef J = Map<String, dynamic>;

/// The portal your app talks to. Change it in the app's Settings screen if you move the site.
const String kDefaultBaseUrl = 'https://360careerprogram.com';

/// Addresses earlier builds used; a saved one of these is moved to [kDefaultBaseUrl].
const List<String> kOldBaseUrls = ['https://portal.finsang.in', 'https://360skills.finsang.in'];

class ApiException implements Exception {
  ApiException(this.message, {this.status = 0, this.data});
  final String message;
  final int status;
  final J? data;
  @override
  String toString() => message;
}

/// Talks to the Finsang portal's JSON API (the same API the website uses).
/// The session is a cookie (fs_sid); the app keeps it and sends it with every request.
class Api {
  Api({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  String baseUrl = kDefaultBaseUrl;
  String? _cookie;

  bool get hasSession => _cookie != null && _cookie!.isNotEmpty;
  Map<String, String> get authHeaders => {if (_cookie != null) 'Cookie': _cookie!};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('baseUrl');
    // earlier builds defaulted to portal.finsang.in (no API) and 360skills.finsang.in (moved): switch those to the new address
    baseUrl = (saved == null || kOldBaseUrls.contains(saved)) ? kDefaultBaseUrl : saved;
    _cookie = p.getString('cookie');
  }

  Future<void> setBaseUrl(String url) async {
    var u = url.trim();
    if (u.endsWith('/')) u = u.substring(0, u.length - 1);
    if (!u.startsWith('http')) u = 'https://$u';
    baseUrl = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('baseUrl', u);
  }

  Future<void> _saveCookie(String? c) async {
    _cookie = c;
    final p = await SharedPreferences.getInstance();
    if (c == null) {
      await p.remove('cookie');
    } else {
      await p.setString('cookie', c);
    }
  }

  Uri uri(String path, [Map<String, String>? query]) {
    final b = Uri.parse(baseUrl);
    return b.replace(path: path, queryParameters: query);
  }

  String fileUrl(String id) => '$baseUrl/api/files/$id';

  Future<J> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);
  Future<J> post(String path, [Object? body]) => _send('POST', path, body: body ?? <String, dynamic>{});
  Future<J> put(String path, [Object? body]) => _send('PUT', path, body: body ?? <String, dynamic>{});
  Future<J> delete(String path) => _send('DELETE', path);

  Future<J> _send(String method, String path, {Object? body, Map<String, String>? query}) async {
    final req = http.Request(method, uri(path, query));
    req.headers['Accept'] = 'application/json';
    req.headers.addAll(authHeaders);
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    return _finish(req);
  }

  Future<J> _finish(http.BaseRequest req) async {
    http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(const Duration(seconds: 60)));
    } catch (_) {
      throw ApiException('Cannot reach the server. Check your internet connection.');
    }
    final sc = res.headers['set-cookie'];
    if (sc != null) {
      final m = RegExp(r'fs_sid=([^;]*)').firstMatch(sc);
      if (m != null) await _saveCookie(m.group(1)!.isEmpty ? null : 'fs_sid=${m.group(1)}');
    }
    J data = {};
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      if (d is Map) data = Map<String, dynamic>.from(d);
    } catch (_) {}
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401 && hasSession && !req.url.path.endsWith('/login')) await _saveCookie(null);
      throw ApiException(data['error']?.toString() ?? 'Request failed (${res.statusCode})', status: res.statusCode, data: data);
    }
    return data;
  }

  /// Upload a file: POST /api/upload?kind=...&name=... with the raw bytes. Returns {id, name, size}.
  Future<J> upload(Uint8List bytes, String name, String kind) {
    final req = http.Request('POST', uri('/api/upload', {'kind': kind, 'name': name}));
    req.headers.addAll(authHeaders);
    req.headers['Content-Type'] = 'application/octet-stream';
    req.bodyBytes = bytes;
    return _finish(req);
  }

  /// Download a protected file (needs the session cookie).
  Future<Uint8List> getBytes(String path) async {
    http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(http.Request('GET', uri(path))..headers.addAll(authHeaders)).timeout(const Duration(minutes: 5)));
    } catch (_) {
      throw ApiException('Cannot reach the server. Check your internet connection.');
    }
    if (res.statusCode != 200) {
      String m = 'Could not download the file (${res.statusCode}).';
      try {
        final d = jsonDecode(utf8.decode(res.bodyBytes));
        if (d is Map && d['error'] != null) m = d['error'].toString();
      } catch (_) {}
      throw ApiException(m, status: res.statusCode);
    }
    return res.bodyBytes;
  }

  Future<void> clearSession() => _saveCookie(null);
}
