import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../theme/product_card_style.dart';
import '../theme/experience_theme.dart';

/// Reusable, short-lived edge reflection for a primary add action. A pause
/// between passes keeps the interface calm and avoids a permanent ticker.
class GoldEdgeShine extends StatefulWidget {
  const GoldEdgeShine({
    super.key,
    required this.child,
    required this.seed,
    this.radius = 20,
    this.enabled = true,
  });

  final Widget child;
  final String seed;
  final double radius;
  final bool enabled;

  @override
  State<GoldEdgeShine> createState() => _GoldEdgeShineState();
}

class _GoldEdgeShineState extends State<GoldEdgeShine>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addStatusListener(_onStatus);
  Timer? _next;
  bool _foreground = true;
  bool _motionAllowed = false;

  bool get _canShine =>
      mounted && widget.enabled && _foreground && _motionAllowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = ExperienceThemeTokens.of(context);
    _shine.duration =
        tokens.duration('slow', fallback: const Duration(milliseconds: 600)) *
        4;
    _motionAllowed =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        tokens.intensity != 'calm';
    _sync();
  }

  @override
  void didUpdateWidget(covariant GoldEdgeShine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled || oldWidget.seed != widget.seed) {
      _sync();
    }
  }

  void _sync() {
    if (!_canShine) {
      _next?.cancel();
      _next = null;
      _shine.stop();
      _shine.value = 0;
      return;
    }
    if (_next != null || _shine.isAnimating) return;
    final phase = widget.seed.codeUnits.fold<int>(0, (a, b) => a + b) % 6;
    _schedule(Duration(milliseconds: 350 + phase * 130));
  }

  void _schedule(Duration delay) {
    _next?.cancel();
    _next = Timer(delay, () {
      _next = null;
      if (!_canShine) return;
      if (!_isInView()) {
        _schedule(const Duration(milliseconds: 2300));
        return;
      }
      _shine.forward(from: 0);
    });
  }

  bool _isInView() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final bounds = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    final visible = viewport is RenderBox && viewport.hasSize
        ? MatrixUtils.transformRect(
            viewport.getTransformTo(null),
            Offset.zero & viewport.size,
          )
        : Offset.zero & MediaQuery.sizeOf(context);
    return bounds.overlaps(visible);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _canShine) {
      _schedule(const Duration(milliseconds: 2300));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    _next?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: GoldEdgePainter(
                shine: _shine,
                animate: widget.enabled,
                radius: widget.radius,
                borderColor: ExperienceThemeTokens.of(
                  context,
                ).role('border.strong', fallback: ProductCardStyle.rimGold),
                highlightColor: ExperienceThemeTokens.of(
                  context,
                ).role('accent.hover', fallback: ProductCardStyle.lightGold),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// A segmented champagne reflection travels along a rounded button outline.
class GoldEdgePainter extends CustomPainter {
  GoldEdgePainter({
    required this.shine,
    required this.animate,
    this.radius = 20,
    this.borderColor = ProductCardStyle.rimGold,
    this.highlightColor = ProductCardStyle.lightGold,
  }) : super(repaint: shine);

  final Animation<double> shine;
  final bool animate;
  final double radius;
  final Color borderColor;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 3 || size.height <= 3) return;
    final bounds = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    final rounded = Radius.circular(math.min(radius, size.height / 2 - 1.5));
    final outline = RRect.fromRectAndRadius(bounds, rounded);
    canvas.drawRRect(
      outline,
      Paint()
        ..color = borderColor.withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    if (!animate || shine.value <= 0 || shine.value >= 1) return;

    final metric = (Path()..addRRect(outline)).computeMetrics().first;
    final length = metric.length;
    final head = length * shine.value;
    final tail = length * .13;
    const segments = 8;
    for (var i = 0; i < segments; i++) {
      final start = head - tail + tail * i / segments;
      final end = head - tail + tail * (i + 1) / segments;
      final intensity = (i + 1) / segments;
      final paint = Paint()
        ..color = highlightColor.withValues(
          alpha: .08 + .82 * intensity * intensity,
        )
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = i >= 6 ? 2.4 : 1.9;
      _drawWrapped(canvas, metric, start, end, paint);
    }
    final glint = metric.getTangentForOffset(head % length)?.position;
    if (glint != null) {
      canvas.drawCircle(
        glint,
        3.4,
        Paint()
          ..color = highlightColor.withValues(alpha: .4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.drawCircle(glint, 1.35, Paint()..color = const Color(0xFFFFF2C6));
    }
  }

  void _drawWrapped(
    Canvas canvas,
    PathMetric metric,
    double start,
    double end,
    Paint paint,
  ) {
    final length = metric.length;
    if (end <= 0) {
      canvas.drawPath(metric.extractPath(length + start, length + end), paint);
    } else if (start < 0) {
      canvas.drawPath(metric.extractPath(length + start, length), paint);
      canvas.drawPath(metric.extractPath(0, end), paint);
    } else if (end > length) {
      canvas.drawPath(metric.extractPath(start, length), paint);
      canvas.drawPath(metric.extractPath(0, end - length), paint);
    } else {
      canvas.drawPath(metric.extractPath(start, end), paint);
    }
  }

  @override
  bool shouldRepaint(GoldEdgePainter oldDelegate) =>
      oldDelegate.animate != animate ||
      oldDelegate.shine != shine ||
      oldDelegate.radius != radius ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.highlightColor != highlightColor;
}
