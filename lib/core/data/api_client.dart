import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../errors/api_failure.dart';

/// Where the long-lived refresh token is kept. The access token only ever lives in memory.
abstract interface class TokenStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String? token);
}

/// Android Keystore / iOS Keychain backed storage.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _key = 'jw_refresh_token';

  @override
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null; // unreadable keystore ⇒ signed out, never a crash
    }
  }

  @override
  Future<void> writeRefreshToken(String? token) async {
    try {
      if (token == null) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: token);
      }
    } catch (_) {}
  }
}

class InMemoryTokenStore implements TokenStore {
  String? _token;
  @override
  Future<String?> readRefreshToken() async => _token;
  @override
  Future<void> writeRefreshToken(String? token) async => _token = token;
}

/// Thin HTTP client for the JIMMY WAX API (`contracts/api/openapi.yaml`).
///
/// * Bearer access tokens expire in minutes; the client refreshes them itself and **single-flights** the refresh
///   (refresh tokens rotate, so two parallel refreshes would sign the customer out).
/// * Non-2xx answers become [ApiFailure]; network problems become `offline` (reads) or `uncertain` (writes whose
///   outcome is unknown — callers must retry with the same idempotency key).
class ApiClient {
  ApiClient({
    required this.origin,
    TokenStore? store,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  }) : _store = store ?? InMemoryTokenStore(),
       _http = httpClient ?? http.Client();

  final Uri origin;
  final Duration timeout;
  final TokenStore _store;
  final http.Client _http;

  String? _access;
  DateTime _accessExpiry = DateTime.fromMillisecondsSinceEpoch(0);
  String? _refresh;
  Future<void>? _refreshing;
  String? accountLabel;
  final _auth = StreamController<bool>.broadcast();

  Stream<bool> get authChanges => _auth.stream;
  bool get isAuthenticated => _refresh != null;

  /// Restores a previous session (if any). Offline start keeps the token and refreshes on first use.
  Future<void> restore() async {
    _refresh = await _store.readRefreshToken();
    if (_refresh == null) return;
    try {
      await _refreshNow();
    } on ApiFailure catch (e) {
      if (e.kind == ApiFailureKind.offline || e.kind == ApiFailureKind.server) {
        return;
      }
      await clearSession(notify: false);
    }
  }

  /// Tells the server to revoke this session (best effort; the caller clears local state regardless).
  Future<void> signOutRemote() async {
    final token = _refresh;
    if (token == null) return;
    await _raw('POST', '/v1/auth/logout', body: {'refreshToken': token});
  }

  /// Stores a session returned by register / login / otp verify.
  Future<void> adoptSession(Map<String, dynamic> json) async {
    _applyTokens(json);
    final user = (json['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    final email = user['email'] as String?;
    final phone = user['phone'] as String?;
    accountLabel = (email != null && email.isNotEmpty)
        ? email
        : (phone ?? 'JIMMY WAX customer');
    await _store.writeRefreshToken(_refresh);
    _auth.add(true);
  }

  Future<void> clearSession({bool notify = true}) async {
    _access = null;
    _refresh = null;
    accountLabel = null;
    _accessExpiry = DateTime.fromMillisecondsSinceEpoch(0);
    await _store.writeRefreshToken(null);
    if (notify) _auth.add(false);
  }

  void _applyTokens(Map<String, dynamic> json) {
    _access = json['accessToken'] as String?;
    final r = json['refreshToken'] as String?;
    if (r != null) _refresh = r;
    final secs = (json['expiresIn'] as num?)?.toInt() ?? 600;
    _accessExpiry = DateTime.now().add(Duration(seconds: secs));
  }

  Future<void> _refreshNow() async {
    final token = _refresh;
    if (token == null) throw _sessionExpired();
    final res = await _raw(
      'POST',
      '/v1/auth/refresh',
      body: {'refreshToken': token},
    );
    if (res.status == 401) {
      await clearSession();
      throw _sessionExpired();
    }
    _ensureOk(res);
    _applyTokens((res.json as Map).cast<String, dynamic>());
    await _store.writeRefreshToken(_refresh);
  }

  Future<void> _ensureFreshAccess() async {
    if (_refresh == null) return;
    final soon = DateTime.now().add(const Duration(seconds: 30));
    if (_access != null && _accessExpiry.isAfter(soon)) return;
    await (_refreshing ??= _refreshNow().whenComplete(
      () => _refreshing = null,
    ));
  }

  ApiFailure _sessionExpired() => const ApiFailure(
    kind: ApiFailureKind.sessionExpired,
    message: 'Your session has ended. Please sign in again.',
    code: 'session_expired',
  );

  /// Calls the API. [auth] = attach the bearer token (and refresh it when needed).
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = true,
    bool isWrite = false,
  }) async {
    if (auth) {
      if (_refresh == null) {
        throw const ApiFailure(
          kind: ApiFailureKind.unauthenticated,
          message: 'Please sign in to continue.',
          code: 'unauthenticated',
        );
      }
      await _ensureFreshAccess();
    }
    var res = await _raw(
      method,
      path,
      body: body,
      query: query,
      headers: headers,
      auth: auth,
      isWrite: isWrite,
    );
    if (auth && res.status == 401) {
      // access token rejected (e.g. revoked key): refresh once and retry
      await (_refreshing ??= _refreshNow().whenComplete(
        () => _refreshing = null,
      ));
      res = await _raw(
        method,
        path,
        body: body,
        query: query,
        headers: headers,
        auth: auth,
        isWrite: isWrite,
      );
    }
    _ensureOk(res);
    return res.json;
  }

  /// Raw bytes upload (review photos).
  Future<dynamic> sendBytes(
    String path,
    Uint8List bytes, {
    required String contentType,
  }) async {
    await _ensureFreshAccess();
    final res = await _raw(
      'POST',
      path,
      rawBody: bytes,
      headers: {'content-type': contentType},
      isWrite: true,
    );
    _ensureOk(res);
    return res.json;
  }

  Future<_Res> _raw(
    String method,
    String path, {
    Object? body,
    Uint8List? rawBody,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
    bool isWrite = false,
  }) async {
    final uri = origin.replace(
      path: path,
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
    final req = http.Request(method, uri);
    req.headers['accept'] = 'application/json';
    if (auth && _access != null) {
      req.headers['authorization'] = 'Bearer $_access';
    }
    headers?.forEach((k, v) => req.headers[k] = v);
    if (rawBody != null) {
      req.bodyBytes = rawBody;
    } else if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    try {
      final streamed = await _http.send(req).timeout(timeout);
      final res = await http.Response.fromStream(streamed).timeout(timeout);
      Object? parsed;
      if (res.body.isNotEmpty) {
        try {
          parsed = jsonDecode(utf8.decode(res.bodyBytes));
        } catch (_) {
          parsed = res.headers['content-type']?.contains('text/html') == true ? utf8.decode(res.bodyBytes) : null;
        }
      }
      final retryAfter = int.tryParse(res.headers['retry-after'] ?? '');
      return _Res(res.statusCode, parsed, retryAfter);
    } on TimeoutException {
      throw _network(isWrite);
    } catch (e) {
      final t = e.runtimeType.toString();
      if (t.contains('SocketException') ||
          t.contains('ClientException') ||
          t.contains('HandshakeException')) {
        throw _network(isWrite);
      }
      rethrow;
    }
  }

  ApiFailure _network(bool isWrite) => ApiFailure(
    kind: isWrite ? ApiFailureKind.uncertain : ApiFailureKind.offline,
    message: isWrite
        ? 'We could not confirm that request. Checking again is safe.'
        : 'We couldn’t reach JIMMY WAX. Check your connection and try again.',
    code: isWrite ? 'uncertain' : 'offline',
  );

  void _ensureOk(_Res res) {
    if (res.status >= 200 && res.status < 300) return;
    final json = res.json;
    if (json is Map) {
      throw ApiFailure.fromEnvelope(
        json.cast<String, dynamic>(),
        status: res.status,
        retryAfterHeader: res.retryAfter,
      );
    }
    throw ApiFailure(
      kind: res.status >= 500 ? ApiFailureKind.server : ApiFailureKind.conflict,
      message: 'Something went wrong. Please try again.',
    );
  }

  void close() => _http.close();

  /// RFC 4122 v4 id for Idempotency-Key headers.
  static String newIdempotencyKey() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String h(int s, int e) =>
        b.sublist(s, e).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
  }
}

class _Res {
  const _Res(this.status, this.json, this.retryAfter);
  final int status;
  final Object? json;
  final int? retryAfter;
}
