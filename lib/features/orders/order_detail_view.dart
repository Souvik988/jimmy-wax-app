import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/data/catalog.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/app_motion.dart';

/// These stages are supplied explicitly by the order source. The current
/// repository confirms placement only; it must not imply later fulfilment.
enum OrderJourneyStatus {
  placed,
  processing,
  shipped,
  outForDelivery,
  delivered,
}

/// A receipt and fulfilment journey for the existing order model. Keep this
/// inside the route's Scaffold so its blue canvas and navigation stay shared.
class OrderDetailView extends StatelessWidget {
  const OrderDetailView({
    super.key,
    required this.order,
    this.status = OrderJourneyStatus.placed,
    this.extra = const [],
  });

  final PurchaseOrder order;
  final OrderJourneyStatus status;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('order-detail-scroll'),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.xl,
    ),
    children: [
      ScrollReveal(
        child: _OrderSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    color: ProductCardStyle.lightGold,
                    size: 22,
                  ),
                  Text(
                    switch (order.status) {
                      'cancelled' => 'Order cancelled',
                      'expired' => 'Order expired',
                      'returned' => 'Order returned',
                      'pending_payment' => 'Awaiting payment',
                      _ => _stageTitles[status.index],
                    },
                    style: const TextStyle(
                      color: ProductCardStyle.lightGold,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('ORDER NUMBER', style: _eyebrowStyle),
              const SizedBox(height: 4),
              SelectableText(
                order.id,
                key: const ValueKey('order-detail-id'),
                style: const TextStyle(
                  color: ProductCardStyle.ivory,
                  fontSize: 18,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _ReceiptRow(
                label: 'Order total',
                value: '${order.payable}',
                strong: true,
              ),
              const SizedBox(height: 4),
              Text(order.paymentMethod, style: _detailStyle),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (![
        'cancelled',
        'expired',
        'returned',
        'pending_payment',
      ].contains(order.status))
        ScrollReveal(child: OrderJourneyTimeline(status: status)),
      const SizedBox(height: 12),
      ScrollReveal(child: OrderItemsSection(items: order.items)),
      const SizedBox(height: 12),
      ScrollReveal(child: _DeliverySection(address: order.deliveryAddress)),
      const SizedBox(height: 12),
      ScrollReveal(child: _PaymentSection(order: order)),
      ...extra,
      const SizedBox(height: 12),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          'Keep your order number handy if you need help with your delivery.',
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: ProductCardStyle.ivory,
          ),
        ),
      ),
    ],
  );
}

const _stageTitles = <String>[
  'Order placed',
  'Processing',
  'Shipped',
  'Out for delivery',
  'Delivered',
];
const _stageDescriptions = <String>[
  'Your order is confirmed. Awaiting processing.',
  'Your care essentials are being prepared.',
  'Your parcel has been dispatched.',
  'Your parcel is on its final journey to you.',
  'Your care essentials have arrived.',
];
const _pendingDescriptions = <String>[
  '',
  'Awaiting preparation',
  'Awaiting dispatch',
  'Awaiting delivery journey',
  'Awaiting delivery confirmation',
];
const _detailStyle = TextStyle(
  fontSize: 14,
  height: 1.45,
  color: ProductCardStyle.secondary,
);
const _eyebrowStyle = TextStyle(
  fontSize: 12,
  height: 1.35,
  letterSpacing: 1.1,
  color: ProductCardStyle.secondary,
  fontWeight: FontWeight.w600,
);

/// Motion is confined to the actual current milestone. A golden reflection
/// gives its marker a gentle heartbeat without advancing the order status.
class OrderJourneyTimeline extends StatefulWidget {
  const OrderJourneyTimeline({super.key, required this.status});
  final OrderJourneyStatus status;

  @override
  State<OrderJourneyTimeline> createState() => _OrderJourneyTimelineState();
}

class _OrderJourneyTimelineState extends State<OrderJourneyTimeline>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant OrderJourneyTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    final animate =
        _foreground &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        widget.status != OrderJourneyStatus.delivered;
    if (animate) {
      if (!_light.isAnimating) _light.repeat();
    } else {
      _light.stop();
      _light.value = 0;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _OrderSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          icon: Icons.route_outlined,
          label: 'Your order journey',
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _stageTitles.length; i++)
          _JourneyStep(
            index: i,
            current: widget.status.index,
            light: _light,
            last: i == _stageTitles.length - 1,
          ),
        if (widget.status == OrderJourneyStatus.placed)
          const Text(
            'Tracking updates will appear when available.',
            style: _detailStyle,
          ),
      ],
    ),
  );
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.index,
    required this.current,
    required this.light,
    required this.last,
  });
  final int index;
  final int current;
  final Animation<double> light;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final completed = index < current || current == _stageTitles.length - 1;
    final active = index == current && !completed;
    final reached = completed || active;
    return Semantics(
      key: ValueKey('order-journey-step-$index'),
      container: true,
      label:
          '${_stageTitles[index]}, ${active
              ? 'current status'
              : completed
              ? 'completed'
              : 'pending'}',
      child: Stack(
        children: [
          if (!last)
            Positioned(
              left: 17,
              top: 26,
              bottom: 0,
              child: Container(
                width: 1.5,
                color: index < current
                    ? ProductCardStyle.rimGold
                    : ProductCardStyle.rimGold.withValues(alpha: .22),
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: last ? 56 : 72),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: active
                          ? const ValueKey('order-current-light')
                          : null,
                      painter: _MilestoneLight(
                        progress: light,
                        active: active,
                        reached: reached,
                      ),
                      child: Center(
                        child: Icon(
                          completed || active
                              ? Icons.check_rounded
                              : Icons.circle_outlined,
                          size: completed || active ? 18 : 13,
                          color: reached
                              ? ProductCardStyle.lightGold
                              : ProductCardStyle.secondary.withValues(
                                  alpha: .65,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 5, bottom: last ? 10 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _stageTitles[index],
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.35,
                            fontWeight: reached
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: reached
                                ? ProductCardStyle.ivory
                                : ProductCardStyle.secondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          active || completed
                              ? _stageDescriptions[index]
                              : _pendingDescriptions[index],
                          style: _detailStyle,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneLight extends CustomPainter {
  _MilestoneLight({
    required this.progress,
    required this.active,
    required this.reached,
  }) : super(repaint: active ? progress : null);
  final Animation<double> progress;
  final bool active;
  final bool reached;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const radius = 13.5;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = reached
            ? ProductCardStyle.rimGold.withValues(alpha: .16)
            : ProductCardStyle.espresso,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = ProductCardStyle.rimGold.withValues(
          alpha: reached ? .9 : .32,
        ),
    );
    if (!active) return;
    final breathe = (math.sin(progress.value * math.pi * 2) + 1) / 2;
    canvas.drawCircle(
      center,
      radius + 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ProductCardStyle.lightGold.withValues(
          alpha: .08 + .16 * breathe,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      progress.value * math.pi * 2 - math.pi / 2,
      math.pi * .4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = ProductCardStyle.lightGold,
    );
  }

  @override
  bool shouldRepaint(_MilestoneLight oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.reached != reached ||
      oldDelegate.progress != progress;
}

/// Uses the repository's existing repeated-unit cart representation while
/// showing a single receipt line per genuine product variant.
class OrderItemsSection extends StatelessWidget {
  const OrderItemsSection({super.key, required this.items});
  final List<Product> items;

  @override
  Widget build(BuildContext context) {
    final groups = <(String, String), List<Product>>{};
    for (final item in items) {
      groups.putIfAbsent((item.id, item.variantId), () => []).add(item);
    }
    return _OrderSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            icon: Icons.shopping_bag_outlined,
            label: 'Your items (${items.length})',
          ),
          if (groups.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Item details will appear when available.',
                style: _detailStyle,
              ),
            ),
          for (final group in groups.values) ...[
            const SizedBox(height: 14),
            _OrderItem(
              product: group.first,
              quantity: group.length,
              lineTotal: Money.sum(group.map((item) => item.price)),
            ),
            if (group != groups.values.last) const _OrderDivider(),
          ],
        ],
      ),
    );
  }
}

class _OrderItem extends StatelessWidget {
  const _OrderItem({
    required this.product,
    required this.quantity,
    required this.lineTotal,
  });
  final Product product;
  final int quantity;
  final Money lineTotal;

  @override
  Widget build(BuildContext context) => Row(
    key: ValueKey('order-item-${product.id}-${product.variantId}'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: product.asset.startsWith('http')
            ? Image.network(
                product.asset,
                width: 58,
                height: 68,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const _MissingPhoto(),
              )
            : Image.asset(
                product.asset,
                width: 58,
                height: 68,
                fit: BoxFit.cover,
                cacheWidth: 180,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const _MissingPhoto(),
              ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 16,
                height: 1.3,
                color: ProductCardStyle.ivory,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text('Qty $quantity · ${product.price} each', style: _detailStyle),
            const SizedBox(height: 4),
            Text(
              '$lineTotal',
              style: const TextStyle(
                fontSize: 17,
                height: 1.3,
                color: ProductCardStyle.lightGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 58,
    height: 68,
    child: ColoredBox(
      color: ProductCardStyle.espresso,
      child: Icon(
        Icons.shopping_bag_outlined,
        color: ProductCardStyle.secondary,
      ),
    ),
  );
}

class _DeliverySection extends StatelessWidget {
  const _DeliverySection({required this.address});
  final Map<String, String> address;

  @override
  Widget build(BuildContext context) {
    String get(String key) => address[key]?.trim() ?? '';
    final name = get('name');
    final phone = get('phone');
    final street = [
      get('address'),
      get('landmark'),
    ].where((value) => value.isNotEmpty).join(', ');
    final locality = [
      get('city'),
      get('state'),
    ].where((value) => value.isNotEmpty).join(', ');
    final pin = get('pin');
    return _OrderSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.location_on_outlined,
            label: 'Delivery address',
          ),
          const SizedBox(height: 12),
          if (name.isNotEmpty)
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: ProductCardStyle.ivory,
              ),
            ),
          if (phone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(phone, style: _detailStyle),
            ),
          if (street.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(street, style: _detailStyle),
            ),
          if (locality.isNotEmpty || pin.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                [locality, pin].where((value) => value.isNotEmpty).join(' · '),
                style: _detailStyle,
              ),
            ),
          if ([
            name,
            phone,
            street,
            locality,
            pin,
          ].every((value) => value.isEmpty))
            const Text(
              'Address details are not available yet.',
              style: _detailStyle,
            ),
        ],
      ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    final subtotal = Money.sum(order.items.map((item) => item.price));
    final adjustments = order.payable - subtotal;
    return _OrderSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.receipt_long_outlined,
            label: 'Payment summary',
          ),
          const SizedBox(height: 12),
          _ReceiptRow(label: 'Items subtotal', value: '$subtotal'),
          if (!adjustments.isZero) ...[
            const SizedBox(height: 8),
            _ReceiptRow(label: 'Delivery & adjustments', value: '$adjustments'),
          ],
          const _OrderDivider(),
          _ReceiptRow(label: 'Total', value: '${order.payable}', strong: true),
          const SizedBox(height: 8),
          Text(
            order.paymentMethod.toLowerCase().contains('cash')
                ? 'Cash on Delivery · Pay when your parcel arrives'
                : order.paymentMethod,
            style: _detailStyle,
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 16,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: strong ? 17 : 14,
            height: 1.4,
            color: ProductCardStyle.secondary,
            fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: strong ? 21 : 16,
            height: 1.25,
            color: ProductCardStyle.ivory,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(icon, size: 22, color: ProductCardStyle.lightGold),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: ProductCardStyle.ivory,
          ),
        ),
      ),
    ],
  );
}

class _OrderDivider extends StatelessWidget {
  const _OrderDivider();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Divider(
      height: 1,
      color: ProductCardStyle.rimGold.withValues(alpha: .25),
    ),
  );
}

class _OrderSurface extends StatelessWidget {
  const _OrderSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ProductCardStyle.decorationFor(quiet: true),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}
