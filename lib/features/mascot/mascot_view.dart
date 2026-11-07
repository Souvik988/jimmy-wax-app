import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/ui/gold_button.dart';
import '../experience/experience_scope.dart';

/// The owner-supplied mascot artwork used as a full-screen backdrop, shown as
/// supplied (only converted to an app-sized JPEG) with native UI on top, laid
/// out like the owner's mockups.
///
/// Every scene is a 941×1672 portrait image. It is scaled to the screen width,
/// aligned to the top, and a warm near-black scrim fades in from [scrimStart] (a
/// fraction of the image height) so native headings, fields and buttons sit on
/// a calm surface below the scene. Copy baked into the image that would be
/// wrong or duplicated (code numbers, order data, titles that become native)
/// stays under the scrim.
enum MascotSceneArt {
  welcome(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_welcome_v01.jpg',
    label:
        'JIMMY WAX mascot giving a thumbs up beside Twinkle Shine leather polish and brown shoes. Shine brighter every step.',
    scrimStart: .67,
    scrimMax: 1.0,
    edgeColor: Color(0xFF401D08),
  ),
  otp(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_otp_v01.jpg',
    label:
        'JIMMY WAX mascot pointing at a one-time code card. Secure steps for a brighter tomorrow.',
    scrimStart: .70,
    scrimMax: 1.0,
    edgeColor: Color(0xFF3C220F),
  ),
  signedIn(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_signed_in_v01.jpg',
    label:
        'You’re in! Welcome back to Jimmy Wax. Premium shoe care for shoes that go further with you. The JIMMY WAX mascot gives a thumbs up.',
    scrimStart: .65,
    scrimMax: 1.0,
    edgeColor: Color(0xFF351403),
  ),
  orderPlaced(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_order_placed_v01.jpg',
    label:
        'JIMMY WAX mascot cheering with both fists raised beside a glowing gold check mark.',
    scrimStart: .58,
    scrimMax: 1.0,
    edgeColor: Color(0xFF281003),
  ),
  emptyCart(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_empty_cart_v01.jpg',
    label:
        'JIMMY WAX mascot standing beside an empty golden shopping cart and gesturing toward the shop.',
    scrimStart: .72,
    scrimMax: 1.0,
    edgeColor: Color(0xFF351503),
  ),
  emptyOrders(
    asset: 'assets/runtime/mascot/jimmy_wax_mascot_scene_empty_orders_v01.jpg',
    label:
        'JIMMY WAX mascot giving a thumbs up beside a gold-ribboned gift box.',
    scrimStart: .69,
    scrimMax: 1.0,
    edgeColor: Color(0xFF1A0900),
  );

  const MascotSceneArt({
    required this.asset,
    required this.label,
    required this.scrimStart,
    required this.scrimMax,
    required this.edgeColor,
  });
  final String asset;
  final String label;

  /// Where (fraction of the scaled image height) the scrim begins to fade in.
  final double scrimStart;

  /// Opacity the scrim reaches at the first fade stop. The screen's bottom
  /// always reaches the opaque brand canvas.
  final double scrimMax;

  /// Original artwork edge sample; the scene fades into a darker version so
  /// its shopping actions belong to the photography rather than a blue panel.
  final Color edgeColor;

  static const aspect = 941 / 1672;
  Color get scrimColor => Color.lerp(edgeColor, const Color(0xFF090604), .5)!;
}

/// Full-bleed scene backdrop. Lays out its [child] over the artwork; the
/// artwork never resizes with the keyboard (it is dimmed instead, so inputs
/// stay readable).
class MascotScene extends StatelessWidget {
  const MascotScene({
    super.key,
    required this.art,
    required this.child,
    this.artKey,
  });

  final MascotSceneArt art;
  final Widget child;
  final Key? artKey;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final artHeight = width / MascotSceneArt.aspect;
        // Sign-in has no fields or native headline to protect. Its clean table
        // is part of the approved photograph, so keep it visible and fade only
        // at the lower edge. The earlier .62 viewport cap hid the products and
        // left an unnecessarily large, flat brown area above the action.
        final preservePhoto = art == MascotSceneArt.signedIn;
        final scrimTop = preservePhoto
            ? (artHeight * .94).clamp(0.0, height * .9)
            : (artHeight * art.scrimStart).clamp(0.0, height * .62);
        final fade = preservePhoto ? artHeight * .09 : artHeight * .08;
        final opaqueStop = preservePhoto
            ? ((artHeight - scrimTop + fade) / (height - scrimTop + fade))
                  .clamp(.05, 1.0)
            : (fade * 1.4 / (height - scrimTop + fade)).clamp(.05, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: art.scrimColor),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: artHeight,
              child: Semantics(
                image: true,
                label: art.label,
                child: StudioBrandSlot(
                  slot: _slot(context),
                  fit: BoxFit.fitWidth,
                  fallback: Image.asset(
                    art.asset,
                    key: artKey,
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    excludeFromSemantics: true,
                    // Art-free fallback: the screen's native UI still works.
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Positioned(
              top: scrimTop - fade,
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      art.scrimColor.withValues(alpha: 0),
                      art.scrimColor.withValues(alpha: art.scrimMax),
                      art.scrimColor,
                    ],
                    stops: [0, opaqueStop, 1],
                  ),
                ),
              ),
            ),
            // With the keyboard up the content slides over the scene, so dim
            // the whole artwork for legibility.
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: keyboardOpen ? 1 : 0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                child: ColoredBox(color: art.scrimColor.withValues(alpha: .93)),
              ),
            ),
            child,
          ],
        );
      },
    );
  }

  String _slot(BuildContext context) {
    final bundle = ExperienceScope.maybeOf(context);
    final primary = switch (art) {
      MascotSceneArt.orderPlaced => 'backdrop.order_success',
      MascotSceneArt.emptyCart => 'state.empty_cart',
      MascotSceneArt.emptyOrders => 'state.no_orders',
      _ => null,
    };
    if (primary != null && bundle?.brandSlot(primary) != null) return primary;
    return switch (art) {
      MascotSceneArt.welcome => 'mascot.welcome',
      MascotSceneArt.otp => 'mascot.otp',
      MascotSceneArt.signedIn => 'mascot.signed_in',
      MascotSceneArt.orderPlaced => 'mascot.order_placed',
      MascotSceneArt.emptyCart => 'mascot.empty_cart',
      MascotSceneArt.emptyOrders => 'mascot.empty_orders',
    };
  }
}

/// Bottom-anchored, keyboard-aware native content for a [MascotScene]. Short
/// content sits at the bottom of the screen; tall content (large text, small
/// phones, keyboard open) scrolls.
class SceneContent extends StatelessWidget {
  const SceneContent({
    super.key,
    required this.children,
    this.pinned,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// Scrolling content, laid out bottom-aligned.
  final List<Widget> children;

  /// Always-visible footer under the scrolling content (primary buttons).
  final Widget? pinned;
  final CrossAxisAlignment crossAxisAlignment;

  /// Horizontal screen margin shared by every scene.
  static const sideMargin = 24.0;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: insets > 0 ? insets : 0),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: sideMargin),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: crossAxisAlignment,
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
            if (pinned != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  sideMargin,
                  AppSpacing.sm,
                  sideMargin,
                  AppSpacing.md,
                ),
                child: pinned,
              ),
          ],
        ),
      ),
    );
  }
}

/// A mascot pose used as a cut-out inside a card (care-guide milestone). The
/// full-screen scenes above use the supplied art as-is.
enum MascotPose {
  cheer(
    'assets/runtime/mascot/jimmy_wax_mascot_cheer_cutout_v02.png',
    'JIMMY WAX mascot cheering with both fists raised',
  );

  const MascotPose(this.asset, this.defaultLabel);
  final String asset;
  final String defaultLabel;
}

/// Small mascot illustration. Fades/rises in over ~220 ms and can play three
/// short gold sparkle pulses. Both are skipped when the platform asks for
/// reduced motion ([MediaQuery.disableAnimations]).
class MascotView extends StatefulWidget {
  const MascotView({
    super.key,
    required this.pose,
    this.height = 240,
    this.semanticLabel,
    this.sparkle = false,
  });

  final MascotPose pose;
  final double height;
  final String? semanticLabel;
  final bool sparkle;

  @override
  State<MascotView> createState() => _MascotViewState();
}

class _MascotViewState extends State<MascotView> with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _started = false;
  bool _disposed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
      return;
    }
    _enter.forward();
    if (widget.sparkle) unawaited(_playSparkle());
  }

  Future<void> _playSparkle() async {
    for (var i = 0; i < 3 && !_disposed; i++) {
      await _pulse.forward(from: 0);
      if (_disposed) return;
      await _pulse.reverse();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final label = widget.semanticLabel ?? widget.pose.defaultLabel;
    final image = Image.asset(
      widget.pose.asset,
      height: widget.height,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox(
        height: widget.height,
        child: const Center(
          child: Icon(Icons.auto_awesome, size: 56, color: AppColors.gold),
        ),
      ),
    );
    final publishedImage = StudioBrandSlot(
      slot: 'mascot.cheer',
      fit: BoxFit.contain,
      fallback: image,
    );
    Widget art = publishedImage;
    if (widget.sparkle && !reduceMotion) {
      art = Stack(
        alignment: Alignment.center,
        children: [
          publishedImage,
          ExcludeSemantics(
            child: FadeTransition(
              opacity: _pulse,
              child: SizedBox(
                height: widget.height,
                width: widget.height * .8,
                child: const Stack(
                  children: [
                    Positioned(
                      top: 6,
                      right: 4,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 26,
                        color: AppColors.warmGold,
                      ),
                    ),
                    Positioned(
                      top: 54,
                      left: 0,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: AppColors.champagne,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Semantics(
      image: true,
      label: label,
      child: reduceMotion
          ? art
          : FadeTransition(
              opacity: _enter,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, .03),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: _enter, curve: Curves.easeOut),
                    ),
                child: art,
              ),
            ),
    );
  }
}

/// Empty-state scene (cart, orders): the supplied artwork full-bleed with a
/// native title, body and actions below it. Only used when the underlying
/// data really is empty.
class MascotEmptyState extends StatelessWidget {
  const MascotEmptyState({
    super.key,
    required this.art,
    required this.artKey,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final MascotSceneArt art;
  final String artKey;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => MascotScene(
    art: art,
    artKey: ValueKey(artKey),
    child: SceneContent(
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.lg),
        GoldButton(
          pill: true,
          shine: true,
          label: actionLabel,
          onTap: onAction,
          expand: true,
        ),
        if (secondaryLabel != null && onSecondary != null)
          TextButton(
            onPressed: onSecondary,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(secondaryLabel!),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ),
  );
}
