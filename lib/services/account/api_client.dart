/// Satu-satunya pintu jaringan aplikasi: backend DoMark lewat HTTPS. Isi
/// dokumen tidak pernah dikirim.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const String kApiBaseUrl = String.fromEnvironment(
  'DOMARK_API_URL',
  defaultValue: 'https://domark.xyz',
);

/// Kode galat yang dipakai UI untuk memilih pesan.
class ApiException implements Exception {
  const ApiException(this.status, this.code);

  /// 0 berarti tidak ada jaringan.
  final int status;
  final String code;

  bool get offline => status == 0;
  bool get signedOut => status == 401;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Penyimpanan rahasia; di aplikasi memakai Keystore Android.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class SecureSecretStore implements SecretStore {
  const SecureSecretStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}

class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

const _tokenKey = 'domark.session';

class ApiClient {
  ApiClient({
    required this.store,
    http.Client? client,
    this.baseUrl = kApiBaseUrl,
  }) : _http = client ?? http.Client();

  final SecretStore store;
  final String baseUrl;
  final http.Client _http;

  Future<bool> get hasSession async => (await store.read(_tokenKey)) != null;

  Future<void> forgetSession() => store.write(_tokenKey, null);

  Future<dynamic> get(String path) => _send('GET', path, null);
  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body ?? const <String, Object>{});
  Future<dynamic> put(String path, Object body) => _send('PUT', path, body);

  Future<dynamic> _send(String method, String path, Object? body) async {
    final token = await store.read(_tokenKey);
    final request = http.Request(method, Uri.parse('$baseUrl/api$path'))
      ..followRedirects = false
      ..headers.addAll({
        'origin': baseUrl,
        'accept': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      });
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(const Duration(seconds: 20)),
      );
    } on TimeoutException {
      throw const ApiException(0, 'offline');
    } on Exception {
      throw const ApiException(0, 'offline');
    }
    final issued = response.headers['set-auth-token'];
    if (issued != null && issued.isNotEmpty) {
      await store.write(_tokenKey, issued);
    }
    dynamic decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      decoded = null;
    }
    if (response.statusCode >= 400 || response.statusCode < 200) {
      final map = decoded is Map ? decoded : const {};
      throw ApiException(
        response.statusCode,
        '${map['code'] ?? map['error'] ?? 'server_error'}',
      );
    }
    return decoded;
  }
}
