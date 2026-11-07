import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/location/location_controller.dart';
import 'package:jimmy_wax_app/core/location/location_provider.dart';
import 'package:jimmy_wax_app/core/location/ola_maps_client.dart';

/// Scripted device location: returns [point] or throws [failure].
class FakeLocationProvider implements LocationProvider {
  FakeLocationProvider({this.point = const GeoPoint(22.5726, 88.3639)});

  GeoPoint point;
  LocationFailure? failure;
  int fixes = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<GeoPoint> currentPosition() async {
    fixes++;
    final f = failure;
    if (f != null) throw f;
    return point;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;
}

/// Response shapes recorded from the Ola Maps API (trimmed).
Map<String, Object?> reverseGeocodeBody({
  String city = 'Kolkata',
  String pin = '700012',
  String area = 'College Square',
}) => {
  'results': [
    {
      'formatted_address':
          'Chatterjee Lane, $area, $city, West Bengal, $pin, India',
      'address_components': [
        {
          'types': ['country'],
          'long_name': 'India',
        },
        {
          'types': ['administrative_area_level_1'],
          'long_name': 'West Bengal',
        },
        {
          'types': ['locality'],
          'long_name': city,
        },
        {
          'types': ['sublocality'],
          'long_name': area,
        },
        {
          'types': ['postal_code'],
          'long_name': pin,
        },
      ],
    },
  ],
};

Map<String, Object?> geocodePinBody(String pin) => {
  'status': 'ok',
  'geocodingResults': [
    {
      'formatted_address':
          'Gaighata, North Twenty Four Parganas District, West Bengal, $pin, India',
      'geometry': {
        'location': {'lat': 22.919416, 'lng': 88.763363},
      },
      'address_components': [
        {
          'types': ['administrative_area_level_1'],
          'long_name': 'West Bengal',
        },
        {
          'types': ['administrative_area_level_3'],
          'long_name': 'Gaighata',
        },
        {
          'types': ['postal_code'],
          'long_name': pin,
        },
      ],
    },
  ],
};

Map<String, Object?> autocompleteBody() => {
  'predictions': [
    {
      'description':
          'Salt Lake City, Bidhannagar, Kolkata, West Bengal, 700064, India',
      'place_id': 'ola-platform:1',
      'structured_formatting': {
        'main_text': 'Salt Lake City',
        'secondary_text': 'Bidhannagar, Kolkata, West Bengal, 700064, India',
      },
      'geometry': {
        'location': {'lat': 22.58, 'lng': 88.41},
      },
    },
    // No geometry: must be skipped.
    {'description': 'Nowhere', 'place_id': 'x'},
  ],
};

/// Records requests so tests can assert on them.
class OlaRecorder {
  final List<Uri> requests = [];
  http.Response Function(Uri uri)? override;
}

OlaMapsClient fakeOla(OlaRecorder recorder, {String apiKey = 'test-key'}) =>
    OlaMapsClient(
      apiKey: apiKey,
      client: MockClient((request) async {
        recorder.requests.add(request.url);
        final custom = recorder.override;
        if (custom != null) return custom(request.url);
        final path = request.url.path;
        if (path.endsWith('/reverse-geocode')) {
          return http.Response(jsonEncode(reverseGeocodeBody()), 200);
        }
        if (path.endsWith('/geocode')) {
          return http.Response(
            jsonEncode(geocodePinBody(request.url.queryParameters['address']!)),
            200,
          );
        }
        if (path.endsWith('/autocomplete')) {
          return http.Response(jsonEncode(autocompleteBody()), 200);
        }
        return http.Response('{}', 404);
      }),
    );

LocationController fakeLocationController({
  FakeLocationProvider? provider,
  OlaRecorder? recorder,
  String apiKey = 'test-key',
  Future<bool?> Function(String pin)? serviceability,
}) => LocationController(
  ola: fakeOla(recorder ?? OlaRecorder(), apiKey: apiKey),
  provider: provider ?? FakeLocationProvider(),
  serviceability: serviceability,
);
