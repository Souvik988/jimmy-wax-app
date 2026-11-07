import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/theme/app_type.dart';

/// Present only while the real order request is pending.
///
/// Wrap the checkout scaffold and pass its existing submission flag. There is
/// no animation completion callback, simulated percentage or minimum delay:
/// the overlay disappears in the same rebuild that completes the request.
class OrderSubmissionOverlay extends StatelessWidget {
  const OrderSubmissionOverlay({
    super.key,
    required this.submitting,
    required this.child,
  });

  final bool submitting;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(excluding: submitting, child: child),
      if (submitting)
        Positioned.fill(
          child: BlockSemantics(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ModalBarrier(
                  dismissible: false,
                  color: ProductCardStyle.espresso.withValues(alpha: .96),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0.0,
                            constraints.maxHeight - AppSpacing.xl * 2,
                          ),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: const _OrderPendingPanel(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _OrderPendingPanel extends StatefulWidget {
  const _OrderPendingPanel();

  @override
  State<_OrderPendingPanel> createState() => _OrderPendingPanelState();
}

class _OrderPendingPanelState extends State<_OrderPendingPanel>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
      _controller.value = .5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('order-submission-pending'),
    container: true,
    liveRegion: true,
    label:
        'Placing your order. Please wait for confirmation. '
        'We will confirm once your order is accepted.',
    child: ExcludeSemantics(
      child: DecoratedBox(
        decoration: ProductCardStyle.decorationFor(
          quiet: true,
          radius: AppRadius.large,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'JIMMY WAX',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.champagne,
                  fontSize: AppType.caption,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('order-submission-visual'),
                  size: const Size(176, 166),
                  painter: _ParcelShinePainter(_controller),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Placing your order',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontFamily: 'JimmyEditorial',
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'We’ll confirm once your order is accepted.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ProductCardStyle.secondary,
                  fontSize: AppType.bodySmall,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A quiet shine crosses a native parcel illustration and an indeterminate
/// gold track. Both share one ticker and only repaint this small canvas.
/// This is waiting feedback, rather than a claim that shipping has started.
class _ParcelShinePainter extends CustomPainter {
  _ParcelShinePainter(this.phase) : super(repaint: phase);

  final Animation<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 176, size.height / 166);

    final silhouette = Path()
      ..moveTo(88, 8)
      ..lineTo(144, 36)
      ..lineTo(144, 98)
      ..lineTo(88, 126)
      ..lineTo(32, 98)
      ..lineTo(32, 36)
      ..close();
    final top = Path()
      ..moveTo(88, 8)
      ..lineTo(144, 36)
      ..lineTo(88, 64)
      ..lineTo(32, 36)
      ..close();
    final left = Path()
      ..moveTo(32, 36)
      ..lineTo(88, 64)
      ..lineTo(88, 126)
      ..lineTo(32, 98)
      ..close();
    final right = Path()
      ..moveTo(88, 64)
      ..lineTo(144, 36)
      ..lineTo(144, 98)
      ..lineTo(88, 126)
      ..close();

    canvas.drawPath(
      top,
      Paint()..color = AppColors.champagne.withValues(alpha: .15),
    );
    canvas.drawPath(
      left,
      Paint()..color = AppColors.gold.withValues(alpha: .07),
    );
    canvas.drawPath(
      right,
      Paint()..color = AppColors.gold.withValues(alpha: .12),
    );

    final stroke = Paint()
      ..color = AppColors.champagne.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(silhouette, stroke);
    canvas.drawLine(const Offset(32, 36), const Offset(88, 64), stroke);
    canvas.drawLine(const Offset(144, 36), const Offset(88, 64), stroke);
    canvas.drawLine(const Offset(88, 64), const Offset(88, 126), stroke);
    canvas.drawLine(const Offset(60, 22), const Offset(116, 50), stroke);
    canvas.drawLine(const Offset(116, 50), const Offset(116, 83), stroke);

    // The emblem stays still; only the light moves over the parcel.
    final seal = Paint()..color = AppColors.champagne;
    canvas.drawCircle(const Offset(60, 78), 10, seal);
    final emblem = Path()
      ..moveTo(60, 72)
      ..lineTo(62, 76)
      ..lineTo(66, 78)
      ..lineTo(62, 80)
      ..lineTo(60, 84)
      ..lineTo(58, 80)
      ..lineTo(54, 78)
      ..lineTo(58, 76)
      ..close();
    canvas.drawPath(emblem, Paint()..color = AppColors.espresso);

    final shineX = -32 + phase.value * 240;
    canvas.save();
    canvas.clipPath(silhouette);
    final shineRect = Rect.fromLTWH(shineX, 0, 32, 132);
    canvas.drawRect(
      shineRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.champagne.withValues(alpha: 0),
            AppColors.champagne.withValues(alpha: .12),
            AppColors.champagne.withValues(alpha: 0),
          ],
        ).createShader(shineRect),
    );
    canvas.restore();

    const track = Rect.fromLTWH(32, 157, 112, 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, const Radius.circular(2)),
      Paint()..color = AppColors.champagne.withValues(alpha: .12),
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(track, const Radius.circular(2)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(phase.value * 144, 157, 32, 3),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.champagne,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ParcelShinePainter oldDelegate) =>
      oldDelegate.phase != phase;
}
