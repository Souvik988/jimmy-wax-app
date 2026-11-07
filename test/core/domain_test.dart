import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/app/config/app_config.dart';
import 'package:jimmy_wax_app/core/domain/cart.dart';
import 'package:jimmy_wax_app/core/domain/checkout_state.dart';
import 'package:jimmy_wax_app/core/errors/api_failure.dart';

CartLine line(String v, int q) =>
    CartLine(productId: 'p-$v', variantId: v, quantity: q);

void main() {
  group('mergeGuestCart', () {
    test('adds quantities per variant deterministically', () {
      final r = mergeGuestCart(
        guest: [line('a', 1), line('b', 2)],
        server: [line('b', 1), line('c', 1)],
        stockByVariant: const {'a': 9, 'b': 9, 'c': 9},
      );
      expect(r.lines.map((l) => '${l.variantId}x${l.quantity}'), [
        'bx3',
        'cx1',
        'ax1',
      ]);
      expect(r.conflicts, isEmpty);
    });

    test('caps at stock and explains the conflict', () {
      final r = mergeGuestCart(
        guest: [line('a', 5)],
        server: [line('a', 2)],
        stockByVariant: const {'a': 4},
      );
      expect(r.lines.single.quantity, 4);
      expect(r.conflicts.single.reason, CartConflictReason.quantityCapped);
      expect(r.conflicts.single.requested, 7);
    });

    test('keeps unavailable lines visible instead of dropping them', () {
      final r = mergeGuestCart(
        guest: [line('z', 1)],
        server: const [],
        stockByVariant: const {'z': 0},
      );
      expect(r.lines, hasLength(1));
      expect(r.conflicts.single.reason, CartConflictReason.unavailable);
    });

    test('applies the per-line limit when stock is unknown', () {
      final r = mergeGuestCart(
        guest: [line('a', 8)],
        server: [line('a', 8)],
        stockByVariant: const {},
      );
      expect(r.lines.single.quantity, 10);
    });
  });

  group('checkout state machine', () {
    test('uncertain submit goes to pending and cannot blindly resubmit', () {
      var s = CheckoutStage.editing;
      for (final e in [
        CheckoutEvent.requestQuote,
        CheckoutEvent.quoteReceived,
        CheckoutEvent.submit,
        CheckoutEvent.submitUncertain,
      ]) {
        s = nextCheckoutStage(s, e);
      }
      expect(s, CheckoutStage.paymentPending);
      expect(
        () => nextCheckoutStage(s, CheckoutEvent.submit),
        throwsStateError,
      );
    });

    test('SDK callback alone cannot confirm payment', () {
      var s = nextCheckoutStage(
        CheckoutStage.paymentRequired,
        CheckoutEvent.sdkCallback,
      );
      expect(s, CheckoutStage.paymentPending);
      expect(isTerminal(s), isFalse);
      s = nextCheckoutStage(s, CheckoutEvent.serverConfirmedPaid);
      expect(isTerminal(s), isTrue);
    });

    test('stale quote returns to quoting', () {
      expect(
        nextCheckoutStage(CheckoutStage.submitting, CheckoutEvent.quoteStale),
        CheckoutStage.quoting,
      );
    });
  });

  group('ApiFailure', () {
    test('maps stale quote and rate limit envelopes', () {
      final stale = ApiFailure.fromEnvelope({
        'error': {'code': 'quote_stale', 'message': 'Prices changed'},
      });
      expect(stale.kind, ApiFailureKind.staleQuote);
      final limited = ApiFailure.fromEnvelope({
        'error': {
          'code': 'rate_limited',
          'message': 'Slow down',
          'retryAfterSeconds': 7,
          'correlationId': 'c1',
        },
      });
      expect(limited.retryAfter, const Duration(seconds: 7));
      expect(limited.isRetryable, isTrue);
      expect(limited.correlationId, 'c1');
    });

    test('falls back to HTTP status when the code is unknown', () {
      expect(
        ApiFailure.fromEnvelope({'message': 'x'}, status: 401).kind,
        ApiFailureKind.unauthenticated,
      );
    });
  });

  group('AppConfig', () {
    test('never selects preview fixtures in production', () {
      final c = AppConfig.resolve(appEnv: 'production', previewCatalog: true);
      expect(c.dataSource, DataSource.unconfigured);
    });
    test('requires an https API origin outside development', () {
      expect(
        AppConfig.resolve(
          appEnv: 'staging',
          apiOrigin: 'http://api.example.com',
        ).dataSource,
        DataSource.unconfigured,
      );
      expect(
        AppConfig.resolve(
          appEnv: 'staging',
          apiOrigin: 'https://api.example.com',
        ).dataSource,
        DataSource.expressApi,
      );
    });
    test('allows plain http only in development (emulator/LAN backend)', () {
      expect(
        AppConfig.resolve(
          appEnv: 'development',
          apiOrigin: 'http://10.0.2.2:8080',
        ).dataSource,
        DataSource.expressApi,
      );
      expect(
        AppConfig.resolve(appEnv: 'production').dataSource,
        DataSource.unconfigured,
      );
    });
  });
}
