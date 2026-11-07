import 'package:flutter/material.dart';
import '../theme/experience_theme.dart';

abstract final class AppMotion {
  static Duration duration(BuildContext context, {int milliseconds = 220}) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : ExperienceThemeTokens.of(context).duration(
          milliseconds <= 200
              ? 'fast'
              : milliseconds <= 400
              ? 'medium'
              : 'slow',
          fallback: Duration(milliseconds: milliseconds),
        );

  static Curve curve(
    BuildContext context, {
    Curve fallback = Curves.easeOutCubic,
  }) => ExperienceThemeTokens.of(context).curve('standard', fallback: fallback);
}

/// Reveals once when the section reaches its own scroll viewport.
///
/// Visibility is checked after every frame until the section has been revealed
/// (a post-frame callback does not itself request a frame, so an idle page
/// costs nothing). It deliberately does not listen to a ScrollPosition: Flutter
/// can replace the position object after the first layout, which silently
/// detached the old listener and left lower sections invisible forever.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({super.key, required this.child});
  final Widget child;
  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  bool _revealed = false;
  bool _watching = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.duration(context, milliseconds: 360);
    _curve.curve = AppMotion.curve(context);
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealed = true;
      _controller.value = 1;
      return;
    }
    _watch();
  }

  void _watch() {
    if (_revealed || _watching) return;
    _watching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _watching = false;
      if (!mounted || _revealed) return;
      if (TickerMode.valuesOf(context).enabled && _isInView()) {
        _revealed = true;
        _controller.forward();
        return;
      }
      // Not there yet (or on a hidden tab): look again after the next frame.
      _watch();
    });
  }

  bool _isInView() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final scrollable = Scrollable.maybeOf(context);
    final viewport = scrollable?.context.findRenderObject();
    final visible = viewport is RenderBox && viewport.hasSize
        ? MatrixUtils.transformRect(
            viewport.getTransformTo(null),
            Offset.zero & viewport.size,
          )
        : Offset.zero & MediaQuery.sizeOf(context);
    return rect.top < visible.bottom - 12 && rect.bottom > visible.top;
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    alwaysIncludeSemantics: true,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, .035),
        end: Offset.zero,
      ).animate(_curve),
      child: RepaintBoundary(child: widget.child),
    ),
  );
}

/// Feedback without taking over the child's tap or scrolling gestures.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  void _update(bool pressed) {
    if (mounted && _pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _update(true) : null,
    onPointerUp: (_) => _update(false),
    onPointerCancel: (_) => _update(false),
    onPointerMove: (_) => _update(false),
    child: AnimatedScale(
      scale:
          widget.enabled && _pressed && !MediaQuery.disableAnimationsOf(context)
          ? .975
          : 1,
      duration: AppMotion.duration(context, milliseconds: 130),
      curve: AppMotion.curve(context),
      child: widget.child,
    ),
  );
}
