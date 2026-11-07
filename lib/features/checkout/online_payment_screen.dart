import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/data/catalog.dart';
import '../../core/data/store_repository.dart';
import '../../core/errors/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/ui/gold_button.dart';
import '../../core/ui/loading_skeleton.dart';

/// Opens the store's hosted payment page in the browser and waits for the SERVER to confirm the payment.
///
/// The browser outcome is never trusted: whenever the customer returns to the app (and every few seconds
/// meanwhile) the screen reads the order's payment state from the API. Pops `true` only once it says paid.
class OnlinePaymentScreen extends StatefulWidget {
  const OnlinePaymentScreen({
    super.key,
    required this.payments,
    required this.order,
    this.openLink = _openExternally,
    this.pollEvery = const Duration(seconds: 3),
  });

  final OnlinePayments payments;
  final PurchaseOrder order;

  /// Replaceable in tests; production opens the system browser.
  final Future<bool> Function(Uri link) openLink;
  final Duration pollEvery;

  static Future<bool> _openExternally(Uri link) =>
      launchUrl(link, mode: LaunchMode.externalApplication);

  @override
  State<OnlinePaymentScreen> createState() => _OnlinePaymentScreenState();
}

class _OnlinePaymentScreenState extends State<OnlinePaymentScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _opening = false;
  bool _checking = false;
  bool _launched = false;
  bool _foreground = true;
  OnlinePaymentStatus _status = OnlinePaymentStatus.pending;
  String? _error;

  String? get _orderId => widget.order.serverId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _timer?.cancel();
    if (_foreground &&
        _launched &&
        _status != OnlinePaymentStatus.closed &&
        _status != OnlinePaymentStatus.paid) {
      _startPolling();
      unawaited(_check());
    }
  }

  void _startPolling() {
    _timer?.cancel();
    if (_foreground) {
      _timer = Timer.periodic(widget.pollEvery, (_) => unawaited(_check()));
    }
  }

  Future<void> _open() async {
    if (_opening ||
        _status == OnlinePaymentStatus.paid ||
        _status == OnlinePaymentStatus.closed) {
      return;
    }
    final orderId = _orderId;
    if (orderId == null) {
      setState(() => _error = 'This order cannot be paid online.');
      return;
    }
    setState(() {
      _opening = true;
      _error = null;
      _status = OnlinePaymentStatus.pending;
    });
    // Keep an existing payment's status checks alive if preparing a retry
    // fails. A successful browser payment must still be picked up.
    try {
      final link = await widget.payments.createPaymentLink(orderId);
      // A slow API response must not open a browser after the user left.
      if (!mounted) return;
      final opened = await widget.openLink(link);
      if (!mounted) return;
      if (!opened) {
        setState(() => _error = 'Could not open the payment page.');
      } else {
        _launched = true;
        _startPolling();
      }
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _check() async {
    final orderId = _orderId;
    if (orderId == null ||
        _checking ||
        !_foreground ||
        !mounted ||
        _status == OnlinePaymentStatus.paid ||
        _status == OnlinePaymentStatus.closed) {
      return;
    }
    _checking = true;
    try {
      final status = await widget.payments.paymentStatus(orderId);
      if (!mounted) return;
      setState(() {
        _status = status;
        _error = null;
      });
      if (status == OnlinePaymentStatus.paid) {
        _timer?.cancel();
        Navigator.of(context).pop(true);
      } else if (status == OnlinePaymentStatus.closed) {
        _timer?.cancel();
      }
    } catch (_) {
      // A brief network failure must not look like a payment failure; the next poll retries.
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final closed = _status == OnlinePaymentStatus.closed;
    final failed = _status == OnlinePaymentStatus.failed;
    final headline = closed
        ? 'This order is no longer open for payment'
        : failed
        ? 'Payment was not completed'
        : _launched
        ? 'Waiting for your payment'
        : 'Opening the secure payment page';
    final detail = closed
        ? 'The payment window ended and the items were released. Please place the order again.'
        : failed
        ? 'You can try again. Your items stay reserved for a short time.'
        : _launched
        ? 'Finish paying in the browser, then return here. This screen updates by itself; please do not pay twice.'
        : 'You will be taken to Razorpay to pay ${widget.order.payable.format()} by UPI, card or netbanking.';
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pay online'),
          backgroundColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'Order ${widget.order.id}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                headline,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(detail),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.champagne),
                ),
              ],
              if (_opening) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  label: 'Preparing secure payment',
                  liveRegion: true,
                  child: const SkeletonScene(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SkeletonSurface(height: 80, radius: 24),
                        SizedBox(height: 12),
                        SkeletonSurface(height: 16, width: 180),
                      ],
                    ),
                  ),
                ),
              ] else if (_launched && !failed && !closed) ...[
                const SizedBox(height: AppSpacing.md),
                const Center(child: CircularProgressIndicator()),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (!closed)
                GoldButton(
                  expand: true,
                  label: _launched ? 'Open payment page again' : 'Pay now',
                  onTap: _opening ? null : () => unawaited(_open()),
                ),
              if (_launched && !closed) ...[
                const SizedBox(height: AppSpacing.sm),
                GoldButton(
                  expand: true,
                  outline: true,
                  label: 'I have paid — check status',
                  onTap: () => unawaited(_check()),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(closed ? 'Back' : 'Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Convenience for call sites that only hold a [StoreRepository].
OnlinePayments? onlinePaymentsOf(Object repository) =>
    repository is OnlinePayments ? repository : null;
