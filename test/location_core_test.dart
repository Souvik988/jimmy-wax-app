import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/location/delivery_location.dart';
import 'package:jimmy_wax_app/core/location/location_provider.dart';
import 'package:jimmy_wax_app/core/location/ola_maps_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_location.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OlaMapsClient', () {
    test(
      'reverse geocode resolves city, PIN and area and sends the key',
      () async {
        final recorder = OlaRecorder();
        final ola = fakeOla(recorder);
        final location = await ola.reverseGeocode(22.5726, 88.3639);
        expect(location.city, 'Kolkata');
        expect(location.pin, '700012');
        expect(location.area, 'College Square');
        expect(location.state, 'West Bengal');
        expect(location.label, 'Kolkata, 700012');
        expect(location.hasPin, isTrue);
        expect(location.source, LocationSource.gps);
        final uri = recorder.requests.single;
        expect(uri.host, 'api.olamaps.io');
        expect(uri.path, '/places/v1/reverse-geocode');
        expect(uri.queryParameters['latlng'], '22.5726,88.3639');
        expect(uri.queryParameters['api_key'], 'test-key');
      },
    );

    test('geocodes a PIN code', () async {
      final location = await fakeOla(OlaRecorder()).geocodePin('743287');
      expect(location.pin, '743287');
      expect(location.city, 'Gaighata');
      expect(location.source, LocationSource.pin);
      expect(location.latitude, closeTo(22.919416, 1e-6));
    });

    test(
      'autocomplete ignores short input and entries without coordinates',
      () async {
        final recorder = OlaRecorder();
        final ola = fakeOla(recorder);
        expect(await ola.autocomplete('sa'), isEmpty);
        expect(recorder.requests, isEmpty);
        final results = await ola.autocomplete('Salt Lake');
        expect(results, hasLength(1));
        expect(results.single.title, 'Salt Lake City');
        expect(results.single.latitude, 22.58);
      },
    );

    test('maps HTTP and network failures without leaking the key', () async {
      final recorder = OlaRecorder();
      final ola = fakeOla(recorder);

      Future<OlaFailure> failWith(http.Response Function(Uri) respond) async {
        recorder.override = respond;
        try {
          await ola.reverseGeocode(1, 1);
        } on OlaFailure catch (f) {
          return f;
        }
        fail('expected an OlaFailure');
      }

      expect(
        (await failWith((_) => http.Response('', 401))).kind,
        OlaFailureKind.unauthorized,
      );
      expect(
        (await failWith((_) => http.Response('', 403))).kind,
        OlaFailureKind.unauthorized,
      );
      expect(
        (await failWith((_) => http.Response('', 429))).kind,
        OlaFailureKind.rateLimited,
      );
      expect(
        (await failWith((_) => http.Response('', 404))).kind,
        OlaFailureKind.notFound,
      );
      expect(
        (await failWith((_) => http.Response('', 500))).kind,
        OlaFailureKind.unknown,
      );
      expect(
        (await failWith((_) => http.Response('not json', 200))).kind,
        OlaFailureKind.unknown,
      );
      expect(
        (await failWith((_) => http.Response('{"results":[]}', 200))).kind,
        OlaFailureKind.notFound,
      );

      final offline = OlaMapsClient(
        apiKey: 'secret-key-123',
        client: MockClient(
          (_) async => throw http.ClientException(
            'failed',
            Uri.parse('https://x/?api_key=secret-key-123'),
          ),
        ),
      );
      try {
        await offline.reverseGeocode(1, 1);
        fail('expected failure');
      } on OlaFailure catch (f) {
        expect(f.kind, OlaFailureKind.network);
        expect('$f'.contains('secret-key-123'), isFalse);
      }
    });

    test('is unusable (and makes no request) without an API key', () async {
      final recorder = OlaRecorder();
      final ola = fakeOla(recorder, apiKey: '');
      expect(ola.isConfigured, isFalse);
      await expectLater(
        ola.reverseGeocode(1, 1),
        throwsA(
          isA<OlaFailure>().having(
            (f) => f.kind,
            'kind',
            OlaFailureKind.notConfigured,
          ),
        ),
      );
      expect(recorder.requests, isEmpty);
    });
  });

  group('DeliveryLocation', () {
    test('round-trips through JSON and rejects garbage', () {
      const original = DeliveryLocation(
        city: 'Kolkata',
        state: 'West Bengal',
        pin: '700012',
        latitude: 22.5,
        longitude: 88.3,
        source: LocationSource.search,
        area: 'College Square',
        formattedAddress: 'Somewhere',
      );
      final decoded = DeliveryLocation.tryDecode(original.encode())!;
      expect(decoded.label, 'Kolkata, 700012');
      expect(decoded.source, LocationSource.search);
      expect(decoded.area, 'College Square');
      expect(DeliveryLocation.tryDecode('nope'), isNull);
      expect(DeliveryLocation.tryDecode('{"city":"x"}'), isNull);
      expect(DeliveryLocation.tryDecode(null), isNull);
    });

    test('label falls back gracefully when parts are missing', () {
      const noPin = DeliveryLocation(
        city: 'Kolkata',
        state: '',
        pin: '',
        latitude: 1,
        longitude: 1,
        source: LocationSource.gps,
      );
      expect(noPin.label, 'Kolkata');
      expect(noPin.hasPin, isFalse);
      const onlyArea = DeliveryLocation(
        city: '',
        state: 'WB',
        pin: '700001',
        latitude: 1,
        longitude: 1,
        source: LocationSource.gps,
        area: 'Bowbazar',
      );
      expect(onlyArea.label, 'Bowbazar, 700001');
    });
  });

  group('LocationController', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('stays disabled and silent without an Ola key', () async {
      final controller = fakeLocationController(apiKey: '');
      await controller.restore();
      expect(controller.enabled, isFalse);
      expect(controller.shouldPrompt, isFalse);
    });

    test(
      'prompts once on a first run, never again after it was shown',
      () async {
        final first = fakeLocationController();
        await first.restore();
        expect(first.shouldPrompt, isTrue);
        await first.markPromptSeen();
        expect(first.shouldPrompt, isFalse);

        // A later launch remembers that the prompt was already shown.
        final second = fakeLocationController();
        await second.restore();
        expect(second.shouldPrompt, isFalse);
        expect(second.current, isNull);
      },
    );

    test(
      'current location resolves, persists and checks serviceability',
      () async {
        final provider = FakeLocationProvider();
        final asked = <String>[];
        final controller = fakeLocationController(
          provider: provider,
          serviceability: (pin) async {
            asked.add(pin);
            return pin == '700012';
          },
        );
        await controller.restore();
        final location = await controller.useCurrentLocation();
        expect(location.label, 'Kolkata, 700012');
        expect(controller.current, same(location));
        expect(controller.serviceable, isTrue);
        expect(asked, ['700012']);
        expect(controller.shouldPrompt, isFalse);

        // A new session restores it without asking the device again.
        final next = fakeLocationController(
          provider: provider,
          serviceability: (_) async => false,
        );
        await next.restore();
        expect(next.current!.label, 'Kolkata, 700012');
        expect(next.serviceable, isFalse);
        expect(provider.fixes, 1);
      },
    );

    test('device failures surface and leave nothing saved', () async {
      final provider = FakeLocationProvider();
      final controller = fakeLocationController(provider: provider);
      await controller.restore();
      for (final kind in LocationFailureKind.values) {
        provider.failure = LocationFailure(kind);
        await expectLater(
          controller.useCurrentLocation(),
          throwsA(isA<LocationFailure>().having((f) => f.kind, 'kind', kind)),
        );
      }
      expect(controller.current, isNull);
    });

    test('a failed Ola lookup does not clobber the saved location', () async {
      final recorder = OlaRecorder();
      final controller = fakeLocationController(recorder: recorder);
      await controller.restore();
      await controller.usePin('743287');
      recorder.override = (_) => http.Response('', 500);
      await expectLater(
        controller.useCurrentLocation(),
        throwsA(isA<OlaFailure>()),
      );
      expect(controller.current!.pin, '743287');
    });

    test(
      'search is biased toward the saved area and choose() normalises it',
      () async {
        final recorder = OlaRecorder();
        final controller = fakeLocationController(recorder: recorder);
        await controller.restore();
        await controller.usePin('743287');
        recorder.requests.clear();
        final results = await controller.search('Salt Lake');
        expect(recorder.requests.single.queryParameters['location'], isNotNull);
        final chosen = await controller.choose(results.single);
        expect(chosen.source, LocationSource.search);
        expect(chosen.pin, '700012'); // normalised through reverse geocoding
      },
    );

    test(
      'a slow serviceability answer for an older location is ignored',
      () async {
        final slow = Completer<bool?>();
        final controller = fakeLocationController(
          serviceability: (pin) =>
              pin == '743287' ? slow.future : Future.value(false),
        );
        await controller.restore();
        final pending = controller.usePin('743287');
        await Future<void>.delayed(Duration.zero);
        await controller.useCurrentLocation(); // newer selection (PIN 700012)
        slow.complete(true);
        await pending;
        expect(controller.current!.pin, '700012');
        expect(controller.serviceable, isFalse);
      },
    );

    test('clear forgets the saved location', () async {
      final controller = fakeLocationController();
      await controller.restore();
      await controller.usePin('743287');
      await controller.clear();
      expect(controller.current, isNull);
      final again = fakeLocationController();
      await again.restore();
      expect(again.current, isNull);
    });
  });
}
