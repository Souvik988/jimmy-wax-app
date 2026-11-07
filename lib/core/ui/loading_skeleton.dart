import 'package:flutter/material.dart';

/// Loading shapes share one painter-driven shimmer per page. Cached/local
/// content never waits for a minimum skeleton duration.
class SkeletonScene extends StatefulWidget {
  const SkeletonScene({super.key, required this.child});
  final Widget child;
  @override
  State<SkeletonScene> createState() => _SkeletonSceneState();
}

class _SkeletonSceneState extends State<SkeletonScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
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
    _sync();
  }

  void _sync() {
    final animate =
        _foreground &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_light.isAnimating) {
      _light.repeat();
    } else if (!animate) {
      _light.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SkeletonLight(
    animation: _light,
    child: RepaintBoundary(child: widget.child),
  );
}

class _SkeletonLight extends InheritedWidget {
  const _SkeletonLight({required this.animation, required super.child});
  final Animation<double> animation;
  @override
  bool updateShouldNotify(_SkeletonLight oldWidget) =>
      oldWidget.animation != animation;
}

/// Outside a loading page, media placeholders stay calm and cost no ticker.
class SkeletonSurface extends StatelessWidget {
  const SkeletonSurface({super.key, this.width, this.height, this.radius = 12});
  final double? width;
  final double? height;
  final double radius;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          painter: _SkeletonPainter(
            context
                .dependOnInheritedWidgetOfExactType<_SkeletonLight>()
                ?.animation,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(this.animation) : super(repaint: animation);
  final Animation<double>? animation;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF17344D));
    final position = animation?.value ?? .5;
    final band = Rect.fromLTWH(
      -size.width + position * size.width * 3,
      0,
      size.width,
      size.height,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x0017344D), Color(0x334A6274), Color(0x0017344D)],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.animation != animation;
}

class StorePageSkeleton extends StatelessWidget {
  const StorePageSkeleton({super.key, this.home = false});
  final bool home;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading products',
    liveRegion: true,
    child: SkeletonScene(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (home) ...[
              const SkeletonSurface(height: 48, radius: 18),
              const SizedBox(height: 16),
              const AspectRatio(
                aspectRatio: 1.8,
                child: SkeletonSurface(radius: 24),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: SkeletonSurface(radius: 100),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            const SkeletonSurface(width: 170, height: 26),
            const SizedBox(height: 16),
            for (var row = 0; row < 2; row++) ...[
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _CardSkeleton()),
                  SizedBox(width: 12),
                  Expanded(child: _CardSkeleton()),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    ),
  );
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AspectRatio(aspectRatio: 1.22, child: SkeletonSurface(radius: 24)),
      const SizedBox(height: 12),
      const SkeletonSurface(height: 20),
      const SizedBox(height: 8),
      const FractionallySizedBox(
        widthFactor: .7,
        alignment: Alignment.centerLeft,
        child: SkeletonSurface(height: 14),
      ),
      const SizedBox(height: 12),
      const SkeletonSurface(height: 40, radius: 30),
    ],
  );
}
