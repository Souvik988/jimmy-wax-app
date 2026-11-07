import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/store_repository.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/features/checkout/online_payment_screen.dart';
import 'package:jimmy_wax_app/core/ui/loading_skeleton.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';

class _FakePayments implements OnlinePayments {
  _FakePayments(this.statuses);
  final List<OnlinePaymentStatus> statuses;
  int links = 0;
  int checks = 0;

  @override
  Future<Uri> createPaymentLink(String orderId) async {
    links += 1;
    return Uri.parse('https://api.example.test/v1/payments/razorpay/start?t=x');
  }

  @override
  Future<OnlinePaymentStatus> paymentStatus(String orderId) async {
    final i = checks < statuses.length ? checks : statuses.length - 1;
    checks += 1;
    return statuses[i];
  }
}

class _DelayedPayments extends _FakePayments {
  _DelayedPayments() : super([OnlinePaymentStatus.pending]);
  final link = Completer<Uri>();
  @override
  Future<Uri> createPaymentLink(String orderId) => link.future;
}

class _RetryLinkFailurePayments extends _FakePayments {
  _RetryLinkFailurePayments() : super([OnlinePaymentStatus.pending]);
  @override
  Future<Uri> createPaymentLink(String orderId) async {
    final link = await super.createPaymentLink(orderId);
    if (links > 1) throw StateError('Offline test fixture');
    return link;
  }
}

const _order = PurchaseOrder(
  id: 'JW-1001',
  serverId: '11111111-1111-4111-8111-111111111111',
  paymentPending: true,
  items: [],
  payable: Money(29900),
  paymentMethod: kPayOnline,
  deliveryAddress: {'name': 'Test'},
);

Future<bool?> _run(
  WidgetTester tester,
  _FakePayments payments,
  List<Uri> opened,
) async {
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => OnlinePaymentScreen(
                  payments: payments,
                  order: _order,
                  pollEvery: const Duration(milliseconds: 50),
                  openLink: (uri) async {
                    opened.add(uri);
                    return true;
                  },
                ),
              ),
            );
          },
          child: const Text('go'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('go'));
  await tester.pump();
  return result;
}

void main() {
  testWidgets('a queued status tap after payment cannot pop the next page', (
    tester,
  ) async {
    final payments = _FakePayments([OnlinePaymentStatus.paid]);
    await _run(tester, payments, <Uri>[]);
    await tester.pump(const Duration(milliseconds: 20));
    final checkAgain = tester
        .widget<GoldButton>(
          find.widgetWithText(GoldButton, 'I have paid — check status'),
        )
        .onTap!;
    await tester.pump(const Duration(milliseconds: 60));
    expect(payments.checks, 1);
    checkAgain();
    await tester.pump();
    expect(payments.checks, 1);
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a failed browser retry keeps checking the existing payment', (
    tester,
  ) async {
    final payments = _RetryLinkFailurePayments();
    await _run(tester, payments, <Uri>[]);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Open payment page again'));
    await tester.pump();
    final checked = payments.checks;
    await tester.pump(const Duration(milliseconds: 200));
    expect(payments.checks, greaterThan(checked));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'slow payment request shows skeleton and cannot open after leaving',
    (tester) async {
      final payments = _DelayedPayments();
      final opened = <Uri>[];
      await _run(tester, payments, opened);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SkeletonSurface), findsWidgets);
      expect(opened, isEmpty);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      payments.link.complete(Uri.parse('https://api.example.test/payment'));
      await tester.pump();
      expect(opened, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('payment polling pauses in the browser and checks on resume', (
    tester,
  ) async {
    final payments = _FakePayments([OnlinePaymentStatus.pending]);
    await _run(tester, payments, <Uri>[]);
    await tester.pump(const Duration(milliseconds: 20));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final checks = payments.checks;
    await tester.pump(const Duration(seconds: 1));
    expect(payments.checks, checks);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(payments.checks, greaterThan(checks));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
  });

  testWidgets('payment instructions scroll on a small phone with large text', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    final payments = _FakePayments([OnlinePaymentStatus.pending]);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: OnlinePaymentScreen(
          payments: payments,
          order: _order,
          openLink: (_) async => true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Not now'), 200);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'opens the signed link, waits, and pops true only when the server says paid',
    (tester) async {
      final payments = _FakePayments([
        OnlinePaymentStatus.pending,
        OnlinePaymentStatus.pending,
        OnlinePaymentStatus.paid,
      ]);
      final opened = <Uri>[];
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => OnlinePaymentScreen(
                    payments: payments,
                    order: _order,
                    pollEvery: const Duration(milliseconds: 50),
                    openLink: (uri) async {
                      opened.add(uri);
                      return true;
                    },
                  ),
                ),
              ),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 10));
      expect(opened.single.path, '/v1/payments/razorpay/start');
      expect(find.text('Waiting for your payment'), findsOneWidget);
      expect(
        result,
        isNull,
        reason: 'a browser return alone must not complete the order',
      );

      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(payments.links, 1);
    },
  );

  testWidgets('a failed attempt offers a retry and Not now leaves unpaid', (
    tester,
  ) async {
    final payments = _FakePayments([OnlinePaymentStatus.failed]);
    final opened = <Uri>[];
    await _run(tester, payments, opened);
    await tester.pumpAndSettle(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(find.text('Payment was not completed'), findsOneWidget);
    expect(find.text('Open payment page again'), findsOneWidget);
    await tester.tap(find.text('Open payment page again'));
    await tester.pump();
    expect(payments.links, 2);
    expect(opened.length, 2);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('a closed order shows that it is no longer payable', (
    tester,
  ) async {
    final payments = _FakePayments([OnlinePaymentStatus.closed]);
    await _run(tester, payments, <Uri>[]);
    await tester.pumpAndSettle(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(
      find.text('This order is no longer open for payment'),
      findsOneWidget,
    );
    expect(find.text('Pay now'), findsNothing);
  });
}
