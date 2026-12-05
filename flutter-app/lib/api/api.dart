import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.status = 0]);
  final String message;
  final int status;

  @override
  String toString() => message;
}

typedef Json = Map<String, dynamic>;

/// Talks to the Saafera server's /api/mobile endpoints.
class Api {
  Api._();
  static final Api instance = Api._();

  // Encrypted with the Android Keystore / iOS Keychain by default.
  static const _storage = FlutterSecureStorage();
  final http.Client _client = http.Client();

  String? _token;
  String? get token => _token;

  /// Called when the server says the saved sign-in is no longer valid.
  void Function()? onUnauthorized;

  Future<void> loadToken() async {
    try {
      _token = await _storage.read(key: 'token');
    } catch (_) {
      _token = null;
    }
  }

  /// [persist] false keeps the sign-in for this session only ("Remember me" off).
  Future<void> setToken(String? value, {bool persist = true}) async {
    _token = value;
    if (value == null || !persist) {
      await _storage.delete(key: 'token');
    } else {
      await _storage.write(key: 'token', value: value);
    }
  }

  Future<String?> readStored(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeStored(String key, String? value) async {
    if (value == null) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: value);
    }
  }

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final qp = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) qp[k] = '$v';
    });
    // '/api/...' paths are used as-is; everything else is under /api/mobile.
    final base = Uri.parse(path.startsWith('/api/')
        ? '$kApiBase$path'
        : '$kApiBase/api/mobile$path');
    return qp.isEmpty ? base : base.replace(queryParameters: qp);
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<Json> get(String path, [Map<String, Object?>? query]) =>
      _send(() => _client.get(_uri(path, query), headers: _headers));

  Future<Json> post(String path, [Object? body]) => _send(() => _client
      .post(_uri(path), headers: _headers, body: jsonEncode(body ?? const {})));

  Future<Json> patch(String path, [Object? body]) =>
      _send(() => _client.patch(_uri(path),
          headers: _headers, body: jsonEncode(body ?? const {})));

  Future<Json> delete(String path) =>
      _send(() => _client.delete(_uri(path), headers: _headers));

  /// Calls one of the website's own server actions or reads through
  /// /api/mobile/rpc (see src/app/api/mobile/rpc/route.ts). Returns its result.
  /// Actions that answer `{ ok: false, error }` are turned into an [ApiException].
  Future<dynamic> rpc(String fn, [List<Object?> args = const []]) async {
    final r = await post('/rpc', {'fn': fn, 'args': args});
    final result = r['result'];
    if (result is Map && result['ok'] == false) {
      final e = result['error'];
      throw ApiException(e is String && e.isNotEmpty
          ? e
          : 'Something went wrong. Please try again.');
    }
    return result;
  }

  Future<Json> _send(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException(
          'The server took too long to answer. Please try again.');
    } catch (_) {
      throw ApiException(
          'No internet connection. Check your network and try again.');
    }

    Json data = {};
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    if (res.statusCode == 401 && _token != null) onUnauthorized?.call();
    final message = data['error'];
    throw ApiException(
      message is String && message.isNotEmpty
          ? message
          : 'Something went wrong (${res.statusCode}). Please try again.',
      res.statusCode,
    );
  }
}
