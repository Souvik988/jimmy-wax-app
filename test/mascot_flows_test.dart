import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/otp_failure.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/auth/otp_verification_screen.dart';
import 'package:jimmy_wax_app/features/auth/phone_sign_in_screen.dart';
import 'package:jimmy_wax_app/features/mascot/mascot_view.dart';
import 'package:jimmy_wax_app/main.dart';

import 'support/fake_store_repository.dart';
import 'support/splash_readiness.dart';

void phoneViewport(WidgetTester tester, {Size size = const Size(360, 800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpPhoneScreen(
  WidgetTester tester,
  FakeStoreRepository repo, {
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: PhoneSignInScreen(
        repository: repo,
        openPolicy: (_, _) {},
        onEmailInstead: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> enterPhone(WidgetTester tester, String number) async {
  await tester.enterText(find.byKey(const ValueKey('phone-input')), number);
  await tester.pump();
}

Future<void> tapContinue(WidgetTester tester) async {
  await tester.tap(find.textContaining('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  group('mobile number screen', () {
    testWidgets('validates, formats and sends to the server', (tester) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await pumpPhoneScreen(tester, repo);

      // Nothing prefilled, no fake customer number.
      expect(find.text('98765 43210'), findsOneWidget); // placeholder only
      expect(find.text('+91'), findsOneWidget);

      await enterPhone(tester, '12345');
      await tapContinue(tester);
      expect(find.byKey(const ValueKey('phone-error')), findsOneWidget);
      expect(repo.requestedPhones, isEmpty);

      await enterPhone(tester, '9876543210');
      expect(find.text('98765 43210'), findsWidgets); // grouped
      await tapContinue(tester);
      expect(repo.requestedPhones, ['+919876543210']);
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('masked-phone')), findsOneWidget);
      // Never shows the full number.
      expect(find.textContaining('98765'), findsNothing);
      expect(find.text('+91 ••••••3210'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pasted country-code numbers keep the 10 national digits', (
      tester,
    ) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await pumpPhoneScreen(tester, repo);
      await enterPhone(tester, '+91 98765 43210');
      await tapContinue(tester);
      expect(repo.requestedPhones, ['+919876543210']);
    });

    testWidgets('a full number ignores extra digits instead of shifting', (
      tester,
    ) async {
      phoneViewport(tester);
      await pumpPhoneScreen(tester, FakeStoreRepository(signedIn: false));
      await enterPhone(tester, '9876543210');
      await enterPhone(tester, '98765 432101');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('phone-input')))
            .controller!
            .text,
        '98765 43210',
      );
    });

    testWidgets('shows a pending state and does not double send', (
      tester,
    ) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false)
        ..requestGate = Completer<void>();
      await pumpPhoneScreen(tester, repo);
      await enterPhone(tester, '9876543210');
      await tester.tap(find.textContaining('Continue'));
      await tester.pump();
      expect(find.text('Sending code…'), findsOneWidget);
      // The button is disabled while the request is pending.
      await tester.tap(find.text('Sending code…'));
      await tester.pump();
      expect(repo.requestedPhones.length, 1);
      // No claim that a code was sent before the server confirmed it.
      expect(find.byType(OtpVerificationScreen), findsNothing);
      repo.requestGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
    });

    testWidgets('server errors stay on the screen and are readable', (
      tester,
    ) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await pumpPhoneScreen(tester, repo);
      await enterPhone(tester, '9876543210');

      repo.requestFailure = const OtpFailure(OtpFailureKind.rateLimited);
      await tapContinue(tester);
      expect(find.textContaining('Too many attempts'), findsOneWidget);
      expect(find.byType(OtpVerificationScreen), findsNothing);

      repo.requestFailure = const OtpFailure(OtpFailureKind.network);
      await tapContinue(tester);
      expect(find.textContaining('Check your connection'), findsOneWidget);

      repo.requestFailure = const OtpFailure(OtpFailureKind.unavailable);
      await tapContinue(tester);
      expect(find.textContaining('use email instead'), findsWidgets);
    });

    testWidgets('large text, narrow phone and reduced motion do not break', (
      tester,
    ) async {
      phoneViewport(tester, size: const Size(320, 640));
      final repo = FakeStoreRepository(signedIn: false);
      await pumpPhoneScreen(tester, repo, textScale: 2, reduceMotion: true);
      expect(tester.takeException(), isNull);
      // Controls keep a minimum 48 dp touch target.
      expect(
        tester.getSize(find.byKey(const ValueKey('country-selector'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.textContaining('Continue')).height,
        greaterThan(0),
      );
      // The mascot is announced to screen readers.
      expect(
        find.bySemanticsLabel(
          RegExp('JIMMY WAX mascot giving a thumbs up beside Twinkle'),
        ),
        findsOneWidget,
      );
    });
  });

  group('otp verification', () {
    Future<FakeStoreRepository> openOtp(
      WidgetTester tester, {
      int resendSeconds = 30,
    }) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OtpVerificationScreen(
            repository: repo,
            e164Phone: '+919876543210',
            resendSeconds: resendSeconds,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    Future<void> enterCode(WidgetTester tester, String code) async {
      await tester.enterText(
        find.byKey(const ValueKey('otp-code-input')),
        code,
      );
      await tester.pump();
    }

    testWidgets('accepts only digits, caps at six and exposes semantics', (
      tester,
    ) async {
      await openOtp(tester);
      await enterCode(tester, '12ab 34-5678');
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('otp-code-input')),
      );
      expect(field.controller!.text, '123456'); // pasted text is sanitised
      expect(field.autofillHints, contains(AutofillHints.oneTimeCode));
      expect(
        find.bySemanticsLabel('Verification code, 6 digits'),
        findsOneWidget,
      );
      // Six drawn boxes show the digits.
      for (final d in '123456'.split('')) {
        expect(find.text(d), findsOneWidget);
      }
    });

    testWidgets('incomplete code is rejected without calling the server', (
      tester,
    ) async {
      final repo = await openOtp(tester);
      await enterCode(tester, '123');
      await tester.tap(find.textContaining('Verify'));
      await tester.pump();
      expect(find.text('Enter all 6 digits of your code.'), findsOneWidget);
      expect(repo.verifiedCodes, isEmpty);
    });

    testWidgets('wrong, expired, rate-limited and offline codes recover', (
      tester,
    ) async {
      final repo = await openOtp(tester);

      await enterCode(tester, '000000');
      await tester.tap(find.textContaining('Verify'));
      await tester.pumpAndSettle();
      expect(find.textContaining('isn’t right'), findsOneWidget);
      // The field was cleared so the customer can retype immediately.
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('otp-code-input')))
            .controller!
            .text,
        isEmpty,
      );

      repo.verifyFailure = const OtpFailure(OtpFailureKind.expired);
      await enterCode(tester, '123456');
      await tester.tap(find.textContaining('Verify'));
      await tester.pumpAndSettle();
      expect(find.textContaining('has expired'), findsOneWidget);

      repo.verifyFailure = const OtpFailure(OtpFailureKind.rateLimited);
      await enterCode(tester, '123456');
      await tester.tap(find.textContaining('Verify'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Too many attempts'), findsOneWidget);

      repo.verifyFailure = const OtpFailure(OtpFailureKind.network);
      await enterCode(tester, '123456');
      await tester.tap(find.textContaining('Verify'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Check your connection'), findsOneWidget);
      // Offline errors keep the typed code so a retry is one tap.
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('otp-code-input')))
            .controller!
            .text,
        '123456',
      );

      repo.verifyFailure = null;
      await tester.tap(find.textContaining('Verify'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('signed-in-title')), findsOneWidget);
    });

    testWidgets('resend countdown, availability, rate limit and success', (
      tester,
    ) async {
      final repo = await openOtp(tester, resendSeconds: 3);
      expect(find.byKey(const ValueKey('resend-countdown')), findsOneWidget);
      expect(find.textContaining('00:03'), findsOneWidget);
      expect(find.byKey(const ValueKey('resend-code')), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('00:02'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('resend-countdown')), findsNothing);
      expect(find.byKey(const ValueKey('resend-code')), findsOneWidget);

      // Server throttles the resend: error shown, the button stays available.
      repo.requestFailure = const OtpFailure(OtpFailureKind.rateLimited);
      await tester.tap(find.byKey(const ValueKey('resend-code')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Too many attempts'), findsOneWidget);
      expect(find.byKey(const ValueKey('resend-code')), findsOneWidget);

      repo.requestFailure = null;
      await tester.tap(find.byKey(const ValueKey('resend-code')));
      await tester.pumpAndSettle();
      expect(repo.requestedPhones, ['+919876543210', '+919876543210']);
      expect(find.text('We sent you a new code.'), findsOneWidget);
      // The cooldown restarts.
      expect(find.byKey(const ValueKey('resend-countdown')), findsOneWidget);
      // Dispose the screen so its ticker is cancelled before the test ends.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('edit phone number goes back', (tester) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await pumpPhoneScreen(tester, repo);
      await enterPhone(tester, '9876543210');
      await tapContinue(tester);
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('edit-phone')));
      await tester.pumpAndSettle();
      expect(find.byType(PhoneSignInScreen), findsOneWidget);
      // The number the customer typed is still there to correct.
      expect(find.text('98765 43210'), findsWidgets);
    });
  });

  group('mascot component', () {
    testWidgets('is labelled, static under reduced motion, falls back', (
      tester,
    ) async {
      phoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const Scaffold(
              body: MascotView(pose: MascotPose.cheer, sparkle: true),
            ),
          ),
        ),
      );
      // No animation is scheduled when motion is reduced.
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        find.bySemanticsLabel(
          'JIMMY WAX mascot cheering with both fists raised',
        ),
        findsOneWidget,
      );
    });

    testWidgets('sparkle is limited and settles on its own', (tester) async {
      phoneViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: MascotView(pose: MascotPose.cheer, sparkle: true),
          ),
        ),
      );
      await tester.pumpAndSettle(); // would time out if it looped forever
      expect(tester.takeException(), isNull);
    });

    testWidgets('every pose points at a registered runtime asset', (
      tester,
    ) async {
      for (final pose in MascotPose.values) {
        expect(pose.asset.startsWith('assets/runtime/mascot/'), isTrue);
        expect(pose.asset.contains('assets/design'), isFalse);
      }
    });
  });

  group('app integration', () {
    testWidgets('signing in returns to the store shell', (tester) async {
      phoneViewport(tester);
      final repo = FakeStoreRepository(signedIn: false);
      await tester.pumpWidget(JimmyWaxApp(repository: repo));
      await paintSplashArtwork(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(PhoneSignInScreen), findsOneWidget);

      await enterPhone(tester, '9876543210');
      await tapContinue(tester);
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
      expect(find.byType(PhoneSignInScreen), findsNothing);
      expect(find.byType(OtpVerificationScreen), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('empty cart shows the mascot only when the cart is empty', (
      tester,
    ) async {
      phoneViewport(tester);
      await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
      await paintSplashArtwork(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cart'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('empty-cart-art')), findsOneWidget);
      expect(find.text('Your Cart is Empty'), findsOneWidget);
      await tester.tap(find.text('Start Shopping'));
      await tester.pumpAndSettle();
      expect(find.text('Best Sellers'), findsOneWidget);
    });
  });
}
