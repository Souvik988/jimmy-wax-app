import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'delivery_location.dart';

/// Why an Ola Maps request failed. Messages never contain the request URL (it
/// carries the API key).
enum OlaFailureKind {
  notConfigured,
  network,
  unauthorized,
  rateLimited,
  notFound,
  unknown,
}

class OlaFailure implements Exception {
  const OlaFailure(this.kind);
  final OlaFailureKind kind;

  @override
  String toString() => 'OlaFailure($kind)';
}

/// An autocomplete result the customer can pick.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    required this.placeId,
  });
  final String title;
  final String subtitle;
  final double latitude;
  final double longitude;
  final String placeId;
}

/// Minimal Ola Maps REST client (places autocomplete, geocode, reverse
/// geocode). The API key is a public, referrer/package-restricted client key
/// supplied at build time (`OLA_MAPS_API_KEY`); restrict it in the Ola console.
class OlaMapsClient {
  OlaMapsClient({
    required this.apiKey,
    http.Client? client,
    this.host = 'api.olamaps.io',
    this.timeout = const Duration(seconds: 10),
  }) : _http = client ?? http.Client();

  factory OlaMapsClient.fromEnvironment() =>
      OlaMapsClient(apiKey: const String.fromEnvironment('OLA_MAPS_API_KEY'));

  final String apiKey;
  final String host;
  final Duration timeout;
  final http.Client _http;

  bool get isConfigured => apiKey.isNotEmpty;

  /// Fetch a real light-style map without exposing the keyed URL to image
  /// error logs or persisting the customer's map to the image disk cache.
  Future<Uint8List> staticMap(DeliveryLocation location) async {
    if (!isConfigured) throw const OlaFailure(OlaFailureKind.notConfigured);
    final zoom = location.source == LocationSource.pin ? 12 : 15;
    final uri = Uri.https(
      host,
      '/tiles/v1/styles/default-light-standard/static/'
      '${location.longitude},${location.latitude},$zoom/800x400.png',
      {'api_key': apiKey},
    );
    try {
      final response = await _http.get(uri).timeout(timeout);
      final bytes = response.bodyBytes;
      final isPng =
          bytes.length > 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;
      if (response.statusCode != 200 || !isPng) {
        throw const OlaFailure(OlaFailureKind.network);
      }
      return bytes;
    } catch (_) {
      throw const OlaFailure(OlaFailureKind.network);
    }
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    if (!isConfigured) throw const OlaFailure(OlaFailureKind.notConfigured);
    final uri = Uri.https(host, path, {...query, 'api_key': apiKey});
    final http.Response response;
    try {
      response = await _http.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const OlaFailure(OlaFailureKind.network);
    } catch (_) {
      // Do not surface the exception text: it can include the request URL.
      throw const OlaFailure(OlaFailureKind.network);
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const OlaFailure(OlaFailureKind.unauthorized);
    }
    if (response.statusCode == 429) {
      throw const OlaFailure(OlaFailureKind.rateLimited);
    }
    if (response.statusCode == 404) {
      throw const OlaFailure(OlaFailureKind.notFound);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const OlaFailure(OlaFailureKind.unknown);
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    throw const OlaFailure(OlaFailureKind.unknown);
  }

  /// Resolves coordinates (from the device GPS or a chosen suggestion) to a
  /// delivery area.
  Future<DeliveryLocation> reverseGeocode(
    double latitude,
    double longitude, {
    LocationSource source = LocationSource.gps,
  }) async {
    final body = await _get('/places/v1/reverse-geocode', {
      'latlng': '$latitude,$longitude',
    });
    final results = body['results'];
    if (results is! List || results.isEmpty) {
      throw const OlaFailure(OlaFailureKind.notFound);
    }
    return _fromResult(
      Map<String, dynamic>.from(results.first as Map),
      latitude,
      longitude,
      source,
    );
  }

  /// Looks up a 6-digit PIN code.
  Future<DeliveryLocation> geocodePin(String pin) async {
    final body = await _get('/places/v1/geocode', {'address': pin});
    final results = body['geocodingResults'];
    if (results is! List || results.isEmpty) {
      throw const OlaFailure(OlaFailureKind.notFound);
    }
    final first = Map<String, dynamic>.from(results.first as Map);
    final loc = (first['geometry'] as Map?)?['location'] as Map?;
    final lat = (loc?['lat'] as num?)?.toDouble();
    final lng = (loc?['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      throw const OlaFailure(OlaFailureKind.notFound);
    }
    final resolved = _fromResult(first, lat, lng, LocationSource.pin);
    // The result is for the PIN the customer typed even if the provider omits
    // it from the components.
    return resolved.pin.isEmpty
        ? DeliveryLocation(
            city: resolved.city,
            state: resolved.state,
            pin: pin,
            latitude: lat,
            longitude: lng,
            source: LocationSource.pin,
            area: resolved.area,
            formattedAddress: resolved.formattedAddress,
          )
        : resolved;
  }

  /// Autocomplete for the manual search field. Returns an empty list for
  /// queries shorter than three characters.
  Future<List<PlaceSuggestion>> autocomplete(
    String input, {
    double? nearLatitude,
    double? nearLongitude,
  }) async {
    final query = input.trim();
    if (query.length < 3) return const [];
    final body = await _get('/places/v1/autocomplete', {
      'input': query,
      if (nearLatitude != null && nearLongitude != null)
        'location': '$nearLatitude,$nearLongitude',
    });
    final predictions = body['predictions'];
    if (predictions is! List) return const [];
    final out = <PlaceSuggestion>[];
    for (final raw in predictions) {
      if (raw is! Map) continue;
      final loc = (raw['geometry'] as Map?)?['location'] as Map?;
      final lat = (loc?['lat'] as num?)?.toDouble();
      final lng = (loc?['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      final formatting = raw['structured_formatting'] as Map?;
      final description = '${raw['description'] ?? ''}';
      out.add(
        PlaceSuggestion(
          title: '${formatting?['main_text'] ?? description.split(',').first}',
          subtitle: '${formatting?['secondary_text'] ?? description}',
          latitude: lat,
          longitude: lng,
          placeId: '${raw['place_id'] ?? ''}',
        ),
      );
      if (out.length == 6) break;
    }
    return out;
  }

  DeliveryLocation _fromResult(
    Map<String, dynamic> result,
    double lat,
    double lng,
    LocationSource source,
  ) {
    String component(String type) {
      final components = result['address_components'];
      if (components is! List) return '';
      for (final c in components) {
        if (c is Map &&
            (c['types'] is List) &&
            (c['types'] as List).contains(type)) {
          return '${c['long_name'] ?? ''}';
        }
      }
      return '';
    }

    final city = [
      component('locality'),
      component('administrative_area_level_3'),
      component('administrative_area_level_2'),
    ].firstWhere((v) => v.isNotEmpty, orElse: () => '');
    final area = [
      component('sublocality'),
      component('neighborhood'),
    ].firstWhere((v) => v.isNotEmpty, orElse: () => '');
    return DeliveryLocation(
      city: city,
      state: component('administrative_area_level_1'),
      pin: component('postal_code'),
      latitude: lat,
      longitude: lng,
      source: source,
      area: area,
      formattedAddress: '${result['formatted_address'] ?? ''}',
    );
  }

  void close() => _http.close();
}
