import 'package:flutter/material.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/theme/app_backdrop.dart';
import 'package:jimmy_wax_app/core/ui/loading_skeleton.dart';
import 'package:jimmy_wax_app/features/orders/order_success_view.dart';

/// Native visual QA entry point only. Uses production widgets with a labelled
/// fixture receipt; no authentication, order or payment requests are made.
/// The two actions preview collection/home loading respectively; Android Back
/// restores success. These fixture callbacks are not production navigation.
/// The production application never imports this file.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    builder: (context, child) => AppBackdropHost(active: false, child: child!),
    home: Builder(
      builder: (context) => OrderSuccessView(
        order: PurchaseOrder(
          id: 'JW-VISUAL-QA-0001',
          items: [sampleProducts.first, sampleProducts.first],
          payable: Money(63800),
          paymentMethod: 'Cash on Delivery',
          deliveryAddress: const {'name': 'Visual QA customer'},
        ),
        deliveryEstimate: '3–5 business days',
        onTrackOrder: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                const Scaffold(body: SafeArea(child: StorePageSkeleton())),
          ),
        ),
        onContinueShopping: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              body: SafeArea(child: StorePageSkeleton(home: true)),
            ),
          ),
        ),
      ),
    ),
  ),
);
