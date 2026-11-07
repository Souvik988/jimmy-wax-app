import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_type.dart';
import '../experience/experience_scope.dart';
import '../experience/experience_media.dart';

/// Portrait artwork fills the opening; branding and the drawing gold line
/// remain native. Everything plays once, and respects reduced motion.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onFinished, this.imageProvider});

  /// Called once, after the ready artwork has had its full opening animation.
  /// The parent owns navigation and can independently wait for store data.
  final VoidCallback? onFinished;

  /// Defaults to the approved portrait asset. An already resolved provider may
  /// be supplied by a host; tests can control when its first frame is ready.
  final ImageProvider<Object>? imageProvider;

  static const duration = Duration(milliseconds: 2600);
  static const artwork =
      'assets/runtime/backgrounds/jimmy_wax_splash_portrait_v02.webp';
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: SplashScreen.duration,
  );
  bool _imageReady = false;
  bool _startQueued = false;
  bool _started = false;
  bool _finishQueued = false;
  bool _finished = false;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onAnimationStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion) {
      _controller.stop();
      _controller.value = 1;
      if (_started) _queueFinish();
    } else if (!_started) {
      _controller.value = 0;
    }
    if (_imageReady) _queueStart();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _started) _queueFinish();
  }

  void _markImageReady() {
    if (!mounted || _imageReady) return;
    _imageReady = true;
    _queueStart();
  }

  void _queueStart() {
    if (!mounted || !_imageReady || _started || _startQueued) return;
    _startQueued = true;
    // frameBuilder runs while the Image is building. Start only after that
    // decoded first frame (or the native fallback) has actually been painted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startQueued = false;
      if (!mounted || _started) return;
      _started = true;
      if (_reducedMotion) {
        _controller.value = 1;
        _finish();
      } else {
        _controller.forward(from: 0);
      }
    });
  }

  void _queueFinish() {
    if (!mounted || !_imageReady || !_started || _finished || _finishQueued) {
      return;
    }
    _finishQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _finishQueued = false;
      _finish();
    });
  }

  void _finish() {
    if (!mounted || !_imageReady || !_started || _finished) return;
    _finished = true;
    widget.onFinished?.call();
  }

  double _phase(
    double start,
    double end, [
    Curve curve = Curves.easeOutCubic,
  ]) => curve.transform(
    ((_controller.value - start) / (end - start)).clamp(0, 1),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.espresso,
    body: LayoutBuilder(
      builder: (context, bounds) {
        final landscape = bounds.maxWidth > bounds.maxHeight;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final reveal = _phase(0, .52);
            final word = _phase(.04, .48);
            final line = _phase(.20, .88, Curves.easeInOutCubic);
            final fallbackPhoto = Image(
              image:
                  widget.imageProvider ??
                  ResizeImage.resizeIfNeeded(
                    1080,
                    null,
                    const AssetImage(SplashScreen.artwork),
                  ),
              key: const ValueKey('portrait-splash-art'),
              fit: landscape ? BoxFit.contain : BoxFit.cover,
              alignment: Alignment.centerRight,
              semanticLabel:
                  'Twinkle Shine bottle beside polished brown leather shoes',
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (frame != null) _markImageReady();
                return child;
              },
              errorBuilder: (context, error, stackTrace) {
                _markImageReady();
                return const DecoratedBox(
                  key: ValueKey('splash-art-fallback'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.espresso,
                        AppColors.cobalt,
                        AppColors.night,
                      ],
                    ),
                  ),
                  child: SizedBox.expand(),
                );
              },
            );
            final publishedSplash = ExperienceScope.maybeOf(
              context,
            )?.brandSlot('splash.scene');
            // The built-in first frame always starts the opening animation;
            // a remote Studio scene never delays access to the store.
            final photo = publishedSplash == null
                ? fallbackPhoto
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      fallbackPhoto,
                      ExperienceMedia(
                        media: publishedSplash,
                        fit: landscape ? BoxFit.contain : BoxFit.cover,
                        placeholder: fallbackPhoto,
                      ),
                    ],
                  );
            final branding = Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Opacity(
                opacity: word,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - word)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _SplashWordmark(line: line),
                  ),
                ),
              ),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: .72 + .28 * reveal,
                    child: landscape
                        ? Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              width: bounds.maxWidth * .52,
                              height: bounds.maxHeight,
                              child: photo,
                            ),
                          )
                        : photo,
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x220B0806),
                          Color(0x000B0806),
                          Color(0x140B0806),
                        ],
                        stops: [0, .42, 1],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Align(
                    alignment: landscape
                        ? const Alignment(-.88, 0)
                        : const Alignment(0, -.70),
                    child: SizedBox(
                      width: landscape
                          ? bounds.maxWidth * .44
                          : bounds.maxWidth,
                      height: landscape
                          ? bounds.maxHeight * .70
                          : bounds.maxHeight * .25,
                      child: branding,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _SplashWordmark extends StatelessWidget {
  const _SplashWordmark({required this.line});
  final double line;

  @override
  Widget build(BuildContext context) {
    final showWordmark =
        ExperienceScope.maybeOf(context)?.chrome['splash'] is Map
        ? (ExperienceScope.maybeOf(context)!.chrome['splash']
                  as Map)['wordmark'] !=
              false
        : true;
    if (!showWordmark) return const SizedBox.shrink();
    return SizedBox(
      width: 310,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ExperienceScope.maybeOf(context)?.brandSlot('logo.wordmark')
              case final logo?)
            SizedBox(
              height: 48,
              child: ExperienceMedia(media: logo, fit: BoxFit.contain),
            )
          else
            Text(
              'JIMMY WAX',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontSize: AppType.display,
                letterSpacing: 1.2,
                color: AppColors.cream,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 12)],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 2,
            width: 190,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: line,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0x00E7B54A),
                        AppColors.champagne,
                        AppColors.gold,
                        Color(0x00E7B54A),
                      ],
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'TWINKLE SHINE',
            style: TextStyle(
              fontSize: AppType.caption,
              letterSpacing: 2,
              fontWeight: FontWeight.w700,
              color: AppColors.champagne,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          const Text(
            'PREMIUM LEATHER POLISH',
            style: TextStyle(
              fontSize: AppType.caption,
              letterSpacing: 1.1,
              color: AppColors.cream,
            ),
          ),
        ],
      ),
    );
  }
}
