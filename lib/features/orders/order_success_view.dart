import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/data/catalog.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/gold_button.dart';
import '../../core/ui/loading_skeleton.dart';
import '../mascot/mascot_view.dart';

/// A completed purchase is a receipt, not text placed on top of a photograph.
/// The celebration artwork is clipped before its baked-in copy; native copy,
/// order facts and actions have their own calm espresso space underneath.
class OrderSuccessView extends StatefulWidget {
  const OrderSuccessView({
    super.key,
    required this.order,
    required this.onTrackOrder,
    required this.onContinueShopping,
    this.deliveryEstimate,
    this.celebrationImage,
  });

  final PurchaseOrder order;
  final VoidCallback onTrackOrder;
  final VoidCallback onContinueShopping;
  final String? deliveryEstimate;
  final ImageProvider<Object>? celebrationImage;

  @override
  State<OrderSuccessView> createState() => _OrderSuccessViewState();
}

class _OrderSuccessViewState extends State<OrderSuccessView>
    with TickerProviderStateMixin {
  static const _canvas = Color(0xFF140B06);
  late final _arrival = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  late final _artArrival = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _started = false;
  bool _artStarted = false;
  bool _artQueued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _arrival.stop();
      _artArrival.stop();
      _arrival.value = 1;
      _artArrival.value = 1;
      _artStarted = true;
    } else if (!_started) {
      _arrival.forward();
    }
    _started = true;
  }

  void _markArtworkReady() {
    if (_artStarted || _artQueued) return;
    _artQueued = true;
    // Image decoding cannot consume the visible light-pass duration. Copy
    // and actions appear independently, even on a slow cold image load.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _artQueued = false;
      if (!mounted || _artStarted) return;
      _artStarted = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _artArrival.value = 1;
      } else {
        _artArrival.forward();
      }
    });
  }

  @override
  void dispose() {
    _arrival.dispose();
    _artArrival.dispose();
    super.dispose();
  }

  Widget _reveal(Widget child, {double start = .1}) {
    final animation = _arrival.drive(
      CurveTween(curve: Interval(start, .65, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: animation,
      alwaysIncludeSemantics: true,
      child: SlideTransition(
        position: animation.drive(
          Tween<Offset>(begin: const Offset(0, .025), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, (Product, int)>{};
    for (final product in widget.order.items) {
      final key = '${product.id}:${product.variantId}';
      grouped.update(
        key,
        (line) => (line.$1, line.$2 + 1),
        ifAbsent: () => (product, 1),
      );
    }
    return Scaffold(
      backgroundColor: _canvas,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF30180C), _canvas, Color(0xFF100906)],
            stops: [0, .62, 1],
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('order-success-scroll'),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: LayoutBuilder(
                      builder: (context, bounds) => Stack(
                        children: [
                          _CelebrationHero(
                            arrival: _artArrival,
                            imageProvider: widget.celebrationImage,
                            onReady: _markArtworkReady,
                          ),
                          Padding(
                            padding: EdgeInsets.only(
                              top: bounds.maxWidth * 1.18 - 28,
                            ),
                            child: _ConfirmationSurface(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _reveal(
                                    Semantics(
                                      header: true,
                                      liveRegion: true,
                                      child: Text(
                                        'Order Placed\nSuccessfully!',
                                        key: const ValueKey(
                                          'order-success-title',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              color: ProductCardStyle.ivory,
                                              fontSize: 28,
                                              height: 1.14,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  _reveal(
                                    const Text(
                                      'Thank you for shopping with Jimmy Wax.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: ProductCardStyle.secondary,
                                        fontSize: 16,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  _reveal(
                                    _OrderReceipt(
                                      order: widget.order,
                                      deliveryEstimate: widget.deliveryEstimate,
                                    ),
                                    start: .18,
                                  ),
                                  if (grouped.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    _reveal(
                                      _ItemReceipt(
                                        lines: grouped.values.toList(),
                                      ),
                                      start: .25,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GoldButton(
                          key: const ValueKey('order-success-track'),
                          pill: true,
                          shine: true,
                          expand: true,
                          label: 'Track Order  →',
                          onTap: widget.onTrackOrder,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        GoldButton(
                          key: const ValueKey('order-success-continue'),
                          outline: true,
                          shine: true,
                          expand: true,
                          label: 'Continue Shopping',
                          onTap: widget.onContinueShopping,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CelebrationHero extends StatelessWidget {
  const _CelebrationHero({
    required this.arrival,
    required this.onReady,
    this.imageProvider,
  });
  final Animation<double> arrival;
  final VoidCallback onReady;
  final ImageProvider<Object>? imageProvider;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final artHeight = width / MascotSceneArt.aspect;
      final reveal = arrival.drive(
        CurveTween(curve: const Interval(0, .65, curve: Curves.easeOutCubic)),
      );
      return SizedBox(
        key: const ValueKey('order-success-hero'),
        // The supplied artwork's baked copy starts at 1.23 × width. Stop
        // before it, while preserving the mascot, products and tabletop.
        height: width * 1.18,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: artHeight,
                child: FadeTransition(
                  key: const ValueKey('order-success-art-reveal'),
                  opacity: reveal.drive(Tween<double>(begin: .7, end: 1)),
                  child: ScaleTransition(
                    scale: reveal.drive(Tween<double>(begin: 1.018, end: 1)),
                    alignment: Alignment.topCenter,
                    child: RepaintBoundary(
                      child: Image(
                        image:
                            imageProvider ??
                            ResizeImage.resizeIfNeeded(
                              (width * MediaQuery.devicePixelRatioOf(context))
                                  .round()
                                  .clamp(1, 1440),
                              null,
                              AssetImage(MascotSceneArt.orderPlaced.asset),
                            ),
                        key: const ValueKey('order-success-art'),
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        semanticLabel: MascotSceneArt.orderPlaced.label,
                        frameBuilder: (_, child, frame, synchronous) {
                          if (synchronous || frame != null) {
                            onReady();
                            return child;
                          }
                          return const SkeletonSurface(radius: 0);
                        },
                        errorBuilder: (_, _, _) {
                          onReady();
                          return const Center(
                            child: Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.champagne,
                              size: 80,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _CelebrationGlints(arrival)),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          _OrderSuccessViewState._canvas,
                        ],
                        stops: [0, .96, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The receipt overlaps only the decorative lower photo edge. Text remains
/// in normal layout, so large fonts and small phones grow and scroll safely.
class _ConfirmationSurface extends StatelessWidget {
  const _ConfirmationSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    key: const ValueKey('order-success-curved-surface'),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(42)),
    child: CustomPaint(
      foregroundPainter: const _ConfirmationRim(),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF24140B), _OrderSuccessViewState._canvas],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
          child: child,
        ),
      ),
    ),
  );
}

class _ConfirmationRim extends CustomPainter {
  const _ConfirmationRim();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(.7, 42)
      ..arcToPoint(const Offset(42, .7), radius: const Radius.circular(41.3))
      ..lineTo(size.width - 42, .7)
      ..arcToPoint(
        Offset(size.width - .7, 42),
        radius: const Radius.circular(41.3),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = const LinearGradient(
        colors: [Color(0x665E411D), Color(0xCCDDB86C), Color(0x665E411D)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 44));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ConfirmationRim oldDelegate) => false;
}

/// One finite light pass around the photographed medallion. Repaints this
/// small native overlay, not the image; no particles/timers remain running.
class _CelebrationGlints extends CustomPainter {
  _CelebrationGlints(this.arrival) : super(repaint: arrival);
  final Animation<double> arrival;
  @override
  void paint(Canvas canvas, Size size) {
    final progress = ((arrival.value - .12) / .88).clamp(0.0, 1.0);
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width * .70, size.width * .565);
    final angle = -.9 * math.pi + progress * math.pi * 1.75;
    final point =
        center + Offset(math.cos(angle), math.sin(angle)) * (size.width * .156);
    final intensity = math.sin(progress * math.pi);
    final gold = const Color(0xFFFFE4A0).withValues(alpha: intensity * .75);
    canvas.drawCircle(
      point,
      8,
      Paint()
        ..color = gold.withValues(alpha: intensity * .2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final star = Path()
      ..moveTo(point.dx, point.dy - 6)
      ..quadraticBezierTo(point.dx + 1, point.dy - 1, point.dx + 6, point.dy)
      ..quadraticBezierTo(point.dx + 1, point.dy + 1, point.dx, point.dy + 6)
      ..quadraticBezierTo(point.dx - 1, point.dy + 1, point.dx - 6, point.dy)
      ..quadraticBezierTo(point.dx - 1, point.dy - 1, point.dx, point.dy - 6)
      ..close();
    canvas.drawPath(star, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_CelebrationGlints oldDelegate) =>
      oldDelegate.arrival != arrival;
}

class _OrderReceipt extends StatelessWidget {
  const _OrderReceipt({required this.order, this.deliveryEstimate});
  final PurchaseOrder order;
  final String? deliveryEstimate;

  @override
  Widget build(BuildContext context) {
    final cod = order.paymentMethod.toLowerCase().contains('cash');
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ProductCardStyle.decorationFor(quiet: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR ORDER',
            style: TextStyle(
              color: ProductCardStyle.lightGold,
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            order.id,
            key: const ValueKey('success-order-id'),
            style: const TextStyle(
              fontSize: 16,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(
            height: 1,
            color: ProductCardStyle.rimGold.withValues(alpha: .25),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 4,
              children: [
                const Text(
                  'Order total',
                  style: TextStyle(
                    color: ProductCardStyle.secondary,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${order.payable}',
                  style: const TextStyle(
                    color: ProductCardStyle.ivory,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _ReceiptFact(
            icon: Icons.account_balance_wallet_outlined,
            text: cod
                ? '${order.paymentMethod} · pay on delivery'
                : order.paymentMethod,
          ),
          const SizedBox(height: AppSpacing.xs),
          _ReceiptFact(
            icon: Icons.local_shipping_outlined,
            text:
                'Estimated delivery · ${deliveryEstimate ?? 'Shared when shipped'}',
          ),
        ],
      ),
    );
  }
}

class _ReceiptFact extends StatelessWidget {
  const _ReceiptFact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: ProductCardStyle.lightGold),
      const SizedBox(width: AppSpacing.xs),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: ProductCardStyle.secondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}

class _ItemReceipt extends StatelessWidget {
  const _ItemReceipt({required this.lines});
  final List<(Product, int)> lines;

  @override
  Widget build(BuildContext context) {
    final quantity = lines.fold<int>(0, (sum, line) => sum + line.$2);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ProductCardStyle.decorationFor(quiet: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$quantity ${quantity == 1 ? 'item' : 'items'} in your order',
            style: const TextStyle(
              color: ProductCardStyle.lightGold,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          for (var index = 0; index < lines.length; index++) ...[
            const SizedBox(height: AppSpacing.sm),
            _ReceiptItem(product: lines[index].$1, quantity: lines[index].$2),
          ],
        ],
      ),
    );
  }
}

class _ReceiptItem extends StatelessWidget {
  const _ReceiptItem({required this.product, required this.quantity});
  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final image = product.asset.startsWith('http')
        ? Image.network(
            product.asset,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.inventory_2_outlined),
          )
        : Image.asset(
            product.asset,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.inventory_2_outlined),
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: image,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$quantity × ${product.price}',
                style: const TextStyle(
                  color: ProductCardStyle.secondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
