import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'experience.dart';

/// Injectable storage keeps the offline lifecycle testable without a device.
abstract interface class ExperienceCache {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SharedPreferencesExperienceCache implements ExperienceCache {
  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async => (await _preferences).getString(key);

  @override
  Future<void> write(String key, String value) async {
    await (await _preferences).setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await (await _preferences).remove(key);
  }
}

/// Live bundles use a 60-second conditional GET and durable last-good cache.
/// Preview tokens are sent only to the preview path and never enter storage.
/// Neither HTTP failures nor invalid newer documents replace a valid snapshot;
/// an explicit kill switch clears it immediately. Rollbacks remain valid.
class ExperienceRepository {
  ExperienceRepository({
    required this.origin,
    http.Client? client,
    ExperienceCache? cache,
    this.previewToken,
    this.appVersion = '1.0.0+1',
    this.platform = 'android',
    this.timeout = const Duration(seconds: 8),
    this.refreshInterval = const Duration(seconds: 60),
    DateTime Function()? now,
  }) : _http = client ?? http.Client(),
       _cache = cache ?? SharedPreferencesExperienceCache(),
       _now = now ?? DateTime.now;

  final Uri origin;
  final String? previewToken;
  final String appVersion;
  final String platform;
  final Duration timeout;
  final Duration refreshInterval;
  final http.Client _http;
  final ExperienceCache _cache;
  final DateTime Function() _now;

  static const maxBundleBytes = 2 * 1024 * 1024;
  String? _etag;
  ExperienceBundle? _last;
  DateTime? _lastAttempt;
  Future<ExperienceBundle?>? _restoring;
  Future<ExperienceBundle?>? _inFlight;
  bool _closed = false;

  bool get isPreview => previewToken != null && previewToken!.isNotEmpty;
  ExperienceBundle? get lastGood => _last;

  String get clientHeader =>
      'app/$appVersion; platform=$platform; caps=${ExperienceBundle.supportedBlocks.join(',')}';

  /// Origin and capability isolation prevent another environment/build from
  /// adopting cached content it cannot draw. No preview credential is a key.
  String get cacheKey =>
      'jw.experience.v1.${_stableHash('${origin.origin}|${ExperienceBundle.schemaVersion}|'
      '${ExperienceBundle.supportedBlocks.join(',')}')}';

  Uri get _uri => isPreview
      ? origin.replace(
          path: '/v1/experience/app/preview',
          queryParameters: {'token': previewToken},
          fragment: '',
        )
      : origin.replace(path: '/v1/experience/app', query: '', fragment: '');

  /// Call before drawing Home to show the last publication without networking.
  /// Startup HTTP fetching still runs independently in the background.
  Future<ExperienceBundle?> restore() async {
    if (isPreview || _closed) return null;
    await (_restoring ??= _restore());
    return _last;
  }

  Future<ExperienceBundle?> _restore() async {
    try {
      final saved = await _cache.read(cacheKey);
      if (saved == null) return null;
      if (utf8.encode(saved).length > maxBundleBytes) {
        await _cache.remove(cacheKey);
        return null;
      }
      final decoded = jsonDecode(saved);
      if (decoded is! Map ||
          decoded['cacheVersion'] != 1 ||
          decoded['origin'] != origin.origin ||
          decoded['bundle'] is! Map) {
        await _cache.remove(cacheKey);
        return null;
      }
      final bundle = ExperienceBundle.fromJson(
        Map<String, dynamic>.from(decoded['bundle'] as Map),
        origin: origin,
      );
      if (bundle == null) {
        await _cache.remove(cacheKey);
        return null;
      }
      _last = bundle;
      _etag = decoded['etag'] is String ? decoded['etag'] as String : null;
      return bundle;
    } catch (_) {
      // Storage unavailable/corrupt is equivalent to a first offline launch.
      return null;
    }
  }

  Future<ExperienceBundle?> fetch({bool force = false}) async {
    if (_closed) return _last;
    await restore();
    if (_inFlight != null) return _inFlight!;
    final now = _now();
    if (!isPreview &&
        !force &&
        _lastAttempt != null &&
        now.difference(_lastAttempt!) < refreshInterval &&
        !now.isBefore(_lastAttempt!)) {
      return _last;
    }
    _lastAttempt = now;
    final request = _fetch();
    _inFlight = request;
    try {
      return await request;
    } finally {
      _inFlight = null;
    }
  }

  Future<ExperienceBundle?> _fetch() async {
    final headers = <String, String>{
      'accept': 'application/json',
      'x-jw-client': clientHeader,
      if (!isPreview && _etag != null) 'if-none-match': _etag!,
    };
    try {
      final response = await _http.get(_uri, headers: headers).timeout(timeout);
      if (_closed) return _last;
      if (response.statusCode == 304 && !isPreview) return _last;
      if (response.statusCode != 200 ||
          response.bodyBytes.length > maxBundleBytes) {
        return isPreview ? null : _last;
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return isPreview ? null : _last;
      final json = Map<String, dynamic>.from(decoded);
      final bundle = ExperienceBundle.fromJson(json, origin: origin);
      if (isPreview) return bundle;
      final off =
          json['enabled'] == false &&
          json['schemaVersion'] == ExperienceBundle.schemaVersion &&
          json['channel'] == 'app';
      if (bundle == null && !off) return _last;
      _last = bundle;
      _etag = bundle == null ? null : response.headers['etag'];
      try {
        if (off) {
          await _cache.remove(cacheKey);
        } else {
          await _cache.write(
            cacheKey,
            jsonEncode({
              'cacheVersion': 1,
              'origin': origin.origin,
              'etag': _etag,
              'bundle': json,
            }),
          );
        }
      } catch (_) {
        // Publication still applies when disk persistence fails.
      }
      return bundle;
    } on TimeoutException {
      return isPreview ? null : _last;
    } catch (_) {
      return isPreview ? null : _last;
    }
  }

  void close() {
    _closed = true;
    _http.close();
  }
}

String _stableHash(String value) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(value)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
