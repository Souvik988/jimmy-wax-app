import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'experience_theme.dart';

/// A shopping interaction can request one reflected-light pass.
class BackdropLightNotification extends Notification {
  const BackdropLightNotification();
}

class AppBackdropHost extends StatefulWidget {
  const AppBackdropHost({
    super.key,
    required this.child,
    this.active = true,
    this.backgroundImage,
  });
  final Widget child;
  final bool active;
  final Widget? backgroundImage;

  @override
  State<AppBackdropHost> createState() => _AppBackdropHostState();
}

class _AppBackdropHostState extends State<AppBackdropHost> {
  final _activity = ValueNotifier<int>(0);

  void _polish() => _activity.value++;

  @override
  void dispose() {
    _activity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<BackdropLightNotification>(
        onNotification: (_) {
          _polish();
          return false;
        },
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (notification) {
            if (notification.metrics.axis == Axis.vertical &&
                notification.dragDetails != null) {
              _polish();
            }
            return false;
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppBackdrop(
                active: widget.active,
                activity: _activity,
                backgroundImage: widget.backgroundImage,
              ),
              widget.child,
            ],
          ),
        ),
      );
}

/// Tactile ribbon-blue leather, feathered studio rays and a finite polish pass.
/// The static material is cached independently of the animated light painter.
class AppBackdrop extends StatefulWidget {
  const AppBackdrop({
    super.key,
    this.active = true,
    this.activity,
    this.backgroundImage,
  });
  final bool active;
  final Listenable? activity;
  final Widget? backgroundImage;

  static const materialAsset =
      'assets/runtime/backgrounds/jimmy_wax_blue_leather_light_v02.webp';
  static const polishDuration = Duration(milliseconds: 1800);
  static const canvasGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.canvasHighlight, AppColors.surface, AppColors.night],
    stops: [0, .42, 1],
  );

  // Filter the combined material and lighting, so overlapping reflections
  // cannot exceed RGB(22,65,123) or obscure small gold/cream/error text.
  static const materialFilter = ColorFilter.matrix([
    .065,
    0,
    0,
    0,
    5,
    0,
    .184,
    0,
    0,
    18,
    0,
    0,
    .294,
    0,
    48,
    0,
    0,
    0,
    1,
    0,
  ]);
  static const materialMaximum = Color(0xFF16417B);

  @override
  State<AppBackdrop> createState() => _AppBackdropState();
}

class _AppBackdropState extends State<AppBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _light = AnimationController(
    vsync: this,
    duration: AppBackdrop.polishDuration,
    value: 1,
  );
  bool _ready = false;
  bool _motionAllowed = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.activity?.addListener(_polish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = ExperienceThemeTokens.of(context);
    _light.duration =
        tokens.duration('slow', fallback: const Duration(milliseconds: 600)) *
        3;
    _motionAllowed =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        tokens.intensity != 'calm';
    if (!_motionAllowed) {
      _light.stop();
      _light.value = 1;
    }
  }

  @override
  void didUpdateWidget(AppBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity != widget.activity) {
      oldWidget.activity?.removeListener(_polish);
      widget.activity?.addListener(_polish);
    }
    if (!widget.active) {
      _light.stop();
      _light.value = 1;
    } else if (!oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _polish());
    }
  }

  void _materialReady() {
    if (_ready) return;
    _ready = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _polish());
  }

  void _polish() {
    if (!mounted ||
        !_ready ||
        !widget.active ||
        !_motionAllowed ||
        !_foreground ||
        _light.isAnimating) {
      return;
    }
    _light.forward(from: 0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _light.stop();
      _light.value = 1;
    }
  }

  @override
  void dispose() {
    widget.activity?.removeListener(_polish);
    WidgetsBinding.instance.removeObserver(this);
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ExperienceThemeTokens.of(context);
    final backdrop = tokens.surfaces['backdrop'];
    final configured = backdrop is Map ? backdrop : const <String, dynamic>{};
    final hasCanvas =
        tokens.hasRole('bg.base') ||
        tokens.hasRole('bg.deep') ||
        configured.isNotEmpty ||
        widget.backgroundImage != null;
    if (hasCanvas) {
      _materialReady();
      final base = tokens.role('bg.base');
      final deep = tokens.role('bg.deep', fallback: base);
      final tint = parseExperienceColor(configured['tint']);
      final opacity = configured['tintOpacity'];
      final grainConfig = tokens.surfaces['grain'];
      final grain = grainConfig is Map ? grainConfig : const {};
      final grainOpacity = grain['opacity'];
      return ExcludeSemantics(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: configured['kind'] == 'solid' ? base : null,
                    gradient: configured['kind'] == 'solid'
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [base, deep],
                          ),
                  ),
                ),
                if (widget.backgroundImage != null) widget.backgroundImage!,
                if (tint != null)
                  ColoredBox(
                    color: tint.withValues(
                      alpha: opacity is num && opacity.isFinite
                          ? opacity.toDouble().clamp(0, 1)
                          : 1,
                    ),
                  ),
                if (configured['kind'] != 'solid')
                  const CustomPaint(painter: _StudioRaysPainter()),
                if (grain['enabled'] == true)
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _TokenGrainPainter(
                        grainOpacity is num && grainOpacity.isFinite
                            ? grainOpacity.toDouble().clamp(0, .5)
                            : .06,
                      ),
                    ),
                  ),
                if (configured['kind'] != 'solid')
                  CustomPaint(painter: _PolishLightPainter(_light)),
              ],
            ),
          ),
        ),
      );
    }
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ColorFiltered(
            colorFilter: AppBackdrop.materialFilter,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppBackdrop.canvasGradient,
                        ),
                      ),
                      Image.asset(
                        AppBackdrop.materialAsset,
                        cacheWidth: 720,
                        fit: BoxFit.cover,
                        alignment: Alignment.topLeft,
                        excludeFromSemantics: true,
                        frameBuilder: (_, child, frame, _) {
                          if (frame != null) _materialReady();
                          return child;
                        },
                        errorBuilder: (_, _, _) {
                          _materialReady();
                          return const SizedBox.expand();
                        },
                      ),
                      const CustomPaint(painter: _StudioRaysPainter()),
                    ],
                  ),
                ),
                CustomPaint(painter: _PolishLightPainter(_light)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cached separately from light; operator-enabled grain never starts a ticker.
class _TokenGrainPainter extends CustomPainter {
  const _TokenGrainPainter(this.opacity);
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final random = math.Random(19);
    final light = Path();
    final dark = Path();
    final count = (size.width * size.height / 64).ceil();
    for (var i = 0; i < count; i++) {
      final position = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      (i.isEven ? light : dark).addOval(
        Rect.fromCircle(center: position, radius: .55),
      );
    }
    canvas.drawPath(
      light,
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
    canvas.drawPath(
      dark,
      Paint()..color = Colors.black.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(_TokenGrainPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}

class _StudioRaysPainter extends CustomPainter {
  const _StudioRaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(-size.width * .24, -size.height * .08);
    for (final (x, y, spread, strength) in [
      (.38, .95, .21, .15),
      (1.08, .73, .20, .12),
      (1.28, .32, .16, .08),
    ]) {
      final end = Offset(size.width * x, size.height * y);
      final vector = end - origin;
      final normal = Offset(-vector.dy, vector.dx) / vector.distance;
      final halfWidth = size.width * spread;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo((end - normal * halfWidth).dx, (end - normal * halfWidth).dy)
        ..lineTo((end + normal * halfWidth).dx, (end + normal * halfWidth).dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .035)
          ..shader = ui.Gradient.linear(
            end - normal * halfWidth,
            end + normal * halfWidth,
            [
              Colors.transparent,
              Colors.white.withValues(alpha: strength),
              Colors.white.withValues(alpha: strength * .8),
              Colors.transparent,
            ],
            [0, .38, .58, 1],
          ),
      );
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, size.height),
          [Colors.transparent, Colors.black.withValues(alpha: .24)],
          [0, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_StudioRaysPainter oldDelegate) => false;
}

class _PolishLightPainter extends CustomPainter {
  _PolishLightPainter(this.progress) : super(repaint: progress);
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final envelope = math.pow(math.sin(math.pi * t), 2).toDouble();
    final rect = Offset.zero & size;
    final center = -.5 + Curves.easeInOutSine.transform(t) * 1.7;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(center - .42, -1),
          end: Alignment(center + .42, 1),
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: .12 * envelope),
            Colors.white.withValues(alpha: .25 * envelope),
            Colors.white.withValues(alpha: .08 * envelope),
            Colors.transparent,
          ],
          stops: const [0, .35, .48, .62, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_PolishLightPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
