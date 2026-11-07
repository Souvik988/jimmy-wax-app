import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/otp_failure.dart';
import 'package:jimmy_wax_app/core/data/preview_store_repository.dart';
import 'package:jimmy_wax_app/core/location/location_controller.dart';
import 'package:jimmy_wax_app/core/location/location_provider.dart';
import 'package:jimmy_wax_app/core/location/ola_maps_client.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/auth/phone_sign_in_screen.dart';
import 'package:jimmy_wax_app/features/location/location_sheet.dart';
import 'package:jimmy_wax_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_location.dart';
import 'support/fake_store_repository.dart';
import 'support/splash_readiness.dart';

void phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Opens the pop-up from a plain button so the sheet is tested on its own.
Future<void> openSheet(
  WidgetTester tester,
  LocationController controller,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showLocationSheet(context, controller),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> startApp(
  WidgetTester tester, {
  required FakeStoreRepository repo,
  LocationController? location,
  bool demoHints = false,
}) async {
  await tester.pumpWidget(
    JimmyWaxApp(repository: repo, location: location, demoHints: demoHints),
  );
  await paintSplashArtwork(tester);
  // The cinematic opening plays, then Home appears.
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('location pop-up', () {
    testWidgets(
      'current location → delivering-to confirmation with serviceability',
      (tester) async {
        phoneViewport(tester);
        final controller = fakeLocationController(
          serviceability: (_) async => true,
        );
        await controller.restore();
        await openSheet(tester, controller);

        expect(find.text('Where should we deliver?'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('location-enter-manually')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('location-use-current')));
        await tester.pumpAndSettle();

        expect(find.text('Delivering to Kolkata, 700012'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('location-serviceability')),
          findsOneWidget,
        );
        expect(find.textContaining('we deliver to this area'), findsOneWidget);
        await tester.tap(find.text('Start browsing'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('location-sheet')), findsNothing);
        expect(controller.current!.pin, '700012');
      },
    );

    testWidgets('an area we do not serve is stated honestly', (tester) async {
      phoneViewport(tester);
      final controller = fakeLocationController(
        serviceability: (_) async => false,
      );
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-use-current')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('don’t deliver here just yet'),
        findsOneWidget,
      );
      await tester.tap(find.text('Start browsing'));
      await tester.pumpAndSettle();
    });

    testWidgets('declined permission offers a retry that then succeeds', (
      tester,
    ) async {
      phoneViewport(tester);
      final provider = FakeLocationProvider()
        ..failure = const LocationFailure(LocationFailureKind.denied);
      final controller = fakeLocationController(provider: provider);
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-use-current')));
      await tester.pumpAndSettle();
      expect(find.textContaining('permission was declined'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      provider.failure = null;
      await tester.tap(find.byKey(const ValueKey('location-recovery')));
      await tester.pumpAndSettle();
      expect(find.text('Delivering to Kolkata, 700012'), findsOneWidget);
      await tester.tap(find.text('Start browsing'));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'blocked permission opens system settings; off location opens location settings',
      (tester) async {
        phoneViewport(tester);
        final provider = FakeLocationProvider()
          ..failure = const LocationFailure(LocationFailureKind.deniedForever);
        final controller = fakeLocationController(provider: provider);
        await controller.restore();
        await openSheet(tester, controller);
        await tester.tap(find.byKey(const ValueKey('location-use-current')));
        await tester.pumpAndSettle();
        expect(find.text('Open settings'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('location-recovery')));
        await tester.pumpAndSettle();
        expect(provider.appSettingsOpened, 1);

        provider.failure = const LocationFailure(
          LocationFailureKind.serviceDisabled,
        );
        // Go back to the intro by reopening: the failure panel offers manual entry too.
        await tester.tap(find.text('Enter PIN or search area'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('location-use-current')));
        await tester.pumpAndSettle();
        expect(find.text('Turn on location'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('location-recovery')));
        await tester.pumpAndSettle();
        expect(provider.locationSettingsOpened, 1);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('location service outage falls back to manual entry', (
      tester,
    ) async {
      phoneViewport(tester);
      final recorder = OlaRecorder()..override = (_) => http.Response('', 401);
      final controller = fakeLocationController(recorder: recorder);
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-use-current')));
      await tester.pumpAndSettle();
      expect(find.textContaining('isn’t available right now'), findsOneWidget);
      // The only recovery is manual entry.
      await tester.tap(find.byKey(const ValueKey('location-recovery')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('location-search')), findsOneWidget);
    });

    testWidgets('a PIN code can be entered by hand', (tester) async {
      phoneViewport(tester);
      final controller = fakeLocationController();
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-enter-manually')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        '743287',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('location-use-pin')));
      await tester.pumpAndSettle();
      expect(find.text('Delivering to Gaighata, 743287'), findsOneWidget);
      await tester.tap(find.text('Start browsing'));
      await tester.pumpAndSettle();
    });

    testWidgets('area search is debounced and a result can be chosen', (
      tester,
    ) async {
      phoneViewport(tester);
      final recorder = OlaRecorder();
      final controller = fakeLocationController(recorder: recorder);
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-enter-manually')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        'Sal',
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        'Salt Lake',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      // Typing quickly produced a single autocomplete call.
      expect(
        recorder.requests.where((u) => u.path.endsWith('/autocomplete')).length,
        1,
      );
      expect(find.text('Salt Lake City'), findsOneWidget);

      await tester.tap(find.text('Salt Lake City'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Delivering to Kolkata'), findsOneWidget);
      await tester.tap(find.text('Start browsing'));
      await tester.pumpAndSettle();
    });

    testWidgets('clearing area search discards an in-flight Ola response', (
      tester,
    ) async {
      phoneViewport(tester);
      final response = Completer<http.Response>();
      var requests = 0;
      final controller = LocationController(
        provider: FakeLocationProvider(),
        ola: OlaMapsClient(
          apiKey: 'test-key',
          client: MockClient((_) {
            requests++;
            return response.future;
          }),
        ),
      );
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-enter-manually')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        'Salt Lake',
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(requests, 1);
      await tester.enterText(find.byKey(const ValueKey('location-search')), '');
      response.complete(http.Response(jsonEncode(autocompleteBody()), 200));
      await tester.pumpAndSettle();
      expect(find.text('Salt Lake City'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('unknown PIN and search errors are readable', (tester) async {
      phoneViewport(tester);
      final recorder = OlaRecorder();
      final controller = fakeLocationController(recorder: recorder);
      await controller.restore();
      await openSheet(tester, controller);
      await tester.tap(find.byKey(const ValueKey('location-enter-manually')));
      await tester.pumpAndSettle();

      recorder.override = (_) => http.Response('{"geocodingResults":[]}', 200);
      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        '999999',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('location-use-pin')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('location-search-error')),
        findsOneWidget,
      );
      expect(find.textContaining('couldn’t find that PIN'), findsOneWidget);

      recorder.override = (_) => http.Response('', 429);
      await tester.enterText(
        find.byKey(const ValueKey('location-search')),
        'Park Street',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('Too many searches'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
    });
  });

  group('startup and first run', () {
    testWidgets(
      'the cinematic opening plays first, then Home, then the location pop-up once',
      (tester) async {
        phoneViewport(tester);
        final controller = fakeLocationController();
        await tester.pumpWidget(
          JimmyWaxApp(repository: FakeStoreRepository(), location: controller),
        );
        // Immediately: the opening, not a spinner and not the store.
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await paintSplashArtwork(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('Best Sellers'), findsNothing);

        // The opening ends and Home appears...
        await tester.pump(const Duration(milliseconds: 1800));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(SplashScreen), findsNothing);
        expect(find.text('Best Sellers'), findsOneWidget);
        // ...and only then, a beat later, the location pop-up.
        expect(find.byKey(const ValueKey('location-sheet')), findsNothing);
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('location-sheet')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('location-not-now')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('location-sheet')), findsNothing);
        // Browsing is unblocked and the header invites the customer back.
        expect(find.text('Set your location'), findsOneWidget);
        expect(find.text('Best Sellers'), findsOneWidget);
      },
    );

    testWidgets(
      'choosing the current location fills the header and is remembered',
      (tester) async {
        phoneViewport(tester);
        final first = fakeLocationController(serviceability: (_) async => true);
        await startApp(tester, repo: FakeStoreRepository(), location: first);
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('location-use-current')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start browsing'));
        await tester.pumpAndSettle();
        expect(find.text('Kolkata, 700012'), findsOneWidget);
        expect(find.byKey(const ValueKey('deliverable-dot')), findsOneWidget);

        // Relaunch: the saved area is back, no pop-up.
        await tester.pumpWidget(const SizedBox());
        final second = fakeLocationController(
          serviceability: (_) async => true,
        );
        await startApp(tester, repo: FakeStoreRepository(), location: second);
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('location-sheet')), findsNothing);
        expect(find.text('Kolkata, 700012'), findsOneWidget);
      },
    );

    testWidgets('the header reopens the pop-up so the area can be changed', (
      tester,
    ) async {
      phoneViewport(tester);
      final controller = fakeLocationController();
      await startApp(tester, repo: FakeStoreRepository(), location: controller);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('location-not-now')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deliver-to')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('location-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('location-not-now')));
      await tester.pumpAndSettle();
    });

    testWidgets('without an Ola key there is no pop-up and no fake address', (
      tester,
    ) async {
      phoneViewport(tester);
      final controller = fakeLocationController(apiKey: '');
      await startApp(tester, repo: FakeStoreRepository(), location: controller);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('location-sheet')), findsNothing);
      expect(find.text('Deliver to'), findsNothing);
      expect(find.text('Kolkata, 700001'), findsNothing);
      expect(find.text('Best Sellers'), findsOneWidget);
    });

    testWidgets('reduced motion shows the opening without animation', (
      tester,
    ) async {
      phoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const SplashScreen(),
        ),
      );
      await paintSplashArtwork(tester);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('JIMMY WAX'), findsOneWidget);
    });
  });

  group('ordering needs a verified phone', () {
    Future<void> openFirstProduct(WidgetTester tester) async {
      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leather Polish'));
      await tester.pumpAndSettle();
      final productName = find.byKey(
        ValueKey('product-tile-${sampleProducts.first.id}'),
      );
      await tester.scrollUntilVisible(
        productName,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(productName.first);
      await tester.pumpAndSettle();
      await tester.tap(productName.first);
      await tester.pumpAndSettle();
    }

    Future<void> addFirstProductAsGuest(WidgetTester tester) async {
      await openFirstProduct(tester);
      await tester.tap(find.textContaining('Add to Cart'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    testWidgets(
      'guests browse and add to cart freely; checkout asks for phone + OTP, then continues',
      (tester) async {
        phoneViewport(tester);
        final repo = FakeStoreRepository(signedIn: false);
        await startApp(tester, repo: repo, demoHints: true);
        await tester.pumpAndSettle();
        await addFirstProductAsGuest(tester);

        await tester.tap(find.text('Cart'));
        await tester.pumpAndSettle();
        expect(find.text('My Cart (1)'), findsOneWidget);
        await tester.tap(find.text('Proceed to Checkout'));
        await tester.pumpAndSettle();

        // Sign-in appears at the moment of ordering, with the demo hint in dev.
        expect(find.byType(PhoneSignInScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('demo-hint')), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('phone-input')),
          '9800000001',
        );
        await tester.pump();
        await tester.tap(find.textContaining('Continue'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('otp-code-input')),
          FakeStoreRepository.validOtp,
        );
        await tester.pump();
        await tester.tap(find.textContaining('Verify'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('signed-in-title')), findsOneWidget);
        await tester.tap(find.textContaining('Start Shopping'));
        await tester.pumpAndSettle();

        // Straight on to checkout with the cart intact.
        expect(find.byType(PhoneSignInScreen), findsNothing);
        expect(find.text('Checkout'), findsOneWidget);
        expect(find.text('Delivery address'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'closing the sign-in leaves the guest in the cart, not in checkout',
      (tester) async {
        phoneViewport(tester);
        final repo = FakeStoreRepository(signedIn: false);
        await startApp(tester, repo: repo);
        await tester.pumpAndSettle();
        await addFirstProductAsGuest(tester);
        await tester.tap(find.text('Cart'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Proceed to Checkout'));
        await tester.pumpAndSettle();
        expect(find.byType(PhoneSignInScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey('demo-hint')),
          findsNothing,
        ); // never in production
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Checkout'), findsNothing);
        expect(find.text('My Cart (1)'), findsOneWidget);
      },
    );

    testWidgets('Buy now is gated the same way', (tester) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await startApp(tester, repo: repo);
      await tester.pumpAndSettle();
      await openFirstProduct(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('product-buy-now')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('product-buy-now')));
      await tester.pumpAndSettle();
      expect(find.byType(PhoneSignInScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Checkout'), findsNothing);
    });
  });

  group('checkout uses the chosen delivery area', () {
    testWidgets('city, state and PIN are prefilled but editable', (
      tester,
    ) async {
      phoneViewport(tester);
      final controller = fakeLocationController();
      await controller.restore();
      await controller.usePin('743287'); // customer chose this area earlier
      await startApp(tester, repo: FakeStoreRepository(), location: controller);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leather Polish'));
      await tester.pumpAndSettle();
      final productName = find.byKey(
        ValueKey('product-tile-${sampleProducts.first.id}'),
      );
      await tester.scrollUntilVisible(
        productName,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(productName.first);
      await tester.pumpAndSettle();
      await tester.tap(productName.first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Add to Cart'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proceed to Checkout'));
      await tester.pumpAndSettle();

      expect(find.text('Gaighata'), findsOneWidget);
      expect(find.text('West Bengal'), findsOneWidget);
      expect(find.text('743287'), findsOneWidget);
      // Still editable.
      await tester.ensureVisible(find.byKey(const ValueKey('address-pin')));
      await tester.enterText(
        find.byKey(const ValueKey('address-pin')),
        '700001',
      );
      await tester.pump();
      expect(find.text('700001'), findsOneWidget);
    });
  });

  group('demo account (preview build)', () {
    test('starts signed out and only the demo number + code sign in', () async {
      final repo = PreviewStoreRepository();
      expect(repo.isAuthenticated, isFalse);

      // Other numbers need an SMS provider, exactly like the real API.
      await expectLater(
        repo.requestPhoneOtp('+919876543210'),
        throwsA(
          isA<OtpFailure>().having(
            (f) => f.kind,
            'kind',
            OtpFailureKind.unavailable,
          ),
        ),
      );
      await repo.requestPhoneOtp('+919800000001');
      await expectLater(
        repo.verifyPhoneOtp('+919800000001', '000000'),
        throwsA(
          isA<OtpFailure>().having(
            (f) => f.kind,
            'kind',
            OtpFailureKind.invalidCode,
          ),
        ),
      );
      expect(repo.isAuthenticated, isFalse);

      final signedIn = repo.authChanges.first;
      await repo.verifyPhoneOtp('+919800000001', '123456');
      expect(await signedIn, isTrue);
      expect(repo.isAuthenticated, isTrue);
      expect(
        repo.currentEmail,
        '+91 ••••••0001',
      ); // masked, never the full number
    });
  });
}
