import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_type.dart';
import '../theme/product_card_style.dart';
import '../theme/experience_theme.dart';
import 'app_motion.dart';
import 'gold_edge_shine.dart';
import 'gold_button.dart';

/// The visual control for a cart line. Quantity remains owned by the shared
/// cart; this widget never assumes an add succeeded before its caller updates.
class PremiumAnimatedAddButton extends StatefulWidget {
  const PremiumAnimatedAddButton({
    super.key,
    required this.quantity,
    required this.productName,
    required this.canAdd,
    required this.isAvailable,
    required this.onAdd,
    required this.onRemove,
    this.expand = true,
  }) : assert(quantity >= 0);

  final int quantity;
  final String productName;
  final bool canAdd;
  final bool isAvailable;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool expand;

  @override
  State<PremiumAnimatedAddButton> createState() =>
      _PremiumAnimatedAddButtonState();
}

class _PremiumAnimatedAddButtonState extends State<PremiumAnimatedAddButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addStatusListener(_onShineStatus);
  Timer? _nextShine;
  bool _foreground = true;
  bool _motionAllowed = false;
  bool _pressed = false;

  static const _shineInterval = Duration(milliseconds: 2300);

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
    _syncShine();
  }

  @override
  void didUpdateWidget(PremiumAnimatedAddButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity == 0 && widget.quantity > 0) _pressed = false;
    if (oldWidget.quantity != widget.quantity ||
        oldWidget.canAdd != widget.canAdd ||
        oldWidget.isAvailable != widget.isAvailable) {
      _syncShine();
    }
  }

  bool get _canShine =>
      mounted &&
      _foreground &&
      _motionAllowed &&
      widget.quantity == 0 &&
      widget.canAdd &&
      widget.isAvailable;

  void _syncShine() {
    if (!_canShine) {
      _nextShine?.cancel();
      _nextShine = null;
      _shine.stop();
      _shine.value = 0;
      return;
    }
    if (_nextShine != null || _shine.isAnimating) return;
    // A deterministic offset keeps neighbouring cards from glinting together.
    final phase =
        widget.productName.codeUnits.fold<int>(0, (a, b) => a + b) % 6;
    _schedule(Duration(milliseconds: 350 + phase * 130));
  }

  void _schedule(Duration delay) {
    _nextShine?.cancel();
    _nextShine = Timer(delay, () {
      _nextShine = null;
      if (!_canShine) return;
      if (!_isInView()) {
        _schedule(_shineInterval);
        return;
      }
      // Only the border painter repaints while the glint moves. Between short
      // glints there is no ticker, even though the control remains on screen.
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

  void _onShineStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _canShine) {
      _schedule(_shineInterval);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncShine();
  }

  @override
  void dispose() {
    _nextShine?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _shine.dispose();
    super.dispose();
  }

  void _add() {
    if (!widget.canAdd || !widget.isAvailable) return;
    widget.onAdd();
  }

  void _remove() {
    HapticFeedback.selectionClick();
    widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    final height = GoldButton.minimumHeight(context, compact: true);
    final tokens = ExperienceThemeTokens.of(context);
    final radiusValue = tokens.radius('control', fallback: 999);
    final radius = BorderRadius.circular(radiusValue);
    final publishedBackground = tokens.roles['bg.raised'];
    return SizedBox(
      width: widget.expand ? double.infinity : 144,
      height: height,
      child: AnimatedScale(
        scale: _pressed && !MediaQuery.disableAnimationsOf(context) ? .96 : 1,
        duration: AppMotion.duration(context, milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedSwitcher(
          duration: AppMotion.duration(context, milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: .96, end: 1).animate(animation),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: ClipRRect(
            key: ValueKey(widget.quantity == 0 ? 'add' : 'quantity'),
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: publishedBackground == null
                          ? const [
                              ProductCardStyle.warmHighlight,
                              ProductCardStyle.bronze,
                              ProductCardStyle.espresso,
                            ]
                          : [
                              Color.lerp(
                                publishedBackground,
                                Colors.white,
                                .08,
                              )!,
                              publishedBackground,
                              Color.lerp(
                                publishedBackground,
                                Colors.black,
                                .15,
                              )!,
                            ],
                      stops: const [0, .46, 1],
                    ),
                  ),
                ),
                widget.quantity == 0 ? _buildAdd() : _buildStepper(),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: GoldEdgePainter(
                          shine: _shine,
                          animate: widget.quantity == 0 && widget.canAdd,
                          radius: tokens.radii.containsKey('control')
                              ? radiusValue
                              : 20,
                          borderColor: tokens.role(
                            'border.strong',
                            fallback: ProductCardStyle.rimGold,
                          ),
                          highlightColor: tokens.role(
                            'accent.hover',
                            fallback: ProductCardStyle.lightGold,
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
      ),
    );
  }

  Widget _buildAdd() {
    final enabled = widget.canAdd && widget.isAvailable;
    return Semantics(
      button: true,
      enabled: enabled,
      label: enabled
          ? 'Add ${widget.productName} to cart'
          : widget.isAvailable
          ? 'Maximum available stock reached'
          : '${widget.productName} sold out',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? _add : null,
          onHighlightChanged: (pressed) {
            if (mounted && _pressed != pressed) {
              setState(() => _pressed = pressed);
            }
          },
          excludeFromSemantics: true,
          child: LayoutBuilder(
            builder: (context, _) {
              final tokens = ExperienceThemeTokens.of(context);
              var foreground = enabled
                  ? tokens.role(
                      'accent.primary',
                      fallback: ProductCardStyle.lightGold,
                    )
                  : tokens.role(
                      'text.secondary',
                      fallback: ProductCardStyle.secondary,
                    );
              if (tokens.hasRole('bg.raised') ||
                  tokens.hasRole('accent.primary')) {
                foreground = accessibleExperienceColor(
                  foreground,
                  tokens.hasRole('bg.raised')
                      ? Color.lerp(
                          ProductCardStyle.backgroundFor(context),
                          Colors.white,
                          .08,
                        )!
                      : ProductCardStyle.warmHighlight,
                );
              }
              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_cart_rounded,
                        size: 18,
                        color: foreground,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        widget.isAvailable ? 'Add to cart' : 'Sold out',
                        style: tokens.textStyle(
                          'label',
                          TextStyle(
                            color: foreground,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStepper() => Row(
    children: [
      IconButton(
        tooltip: 'Remove one ${widget.productName}',
        onPressed: _remove,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        visualDensity: VisualDensity.standard,
        padding: EdgeInsets.zero,
        color: ExperienceThemeTokens.of(
          context,
        ).role('accent.primary', fallback: ProductCardStyle.lightGold),
        iconSize: 20,
        icon: const Icon(Icons.remove),
      ),
      Expanded(
        child: Semantics(
          liveRegion: true,
          label: '${widget.quantity} ${widget.productName} in cart',
          child: ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: AppMotion.duration(context, milliseconds: 180),
              child: Text(
                '${widget.quantity}',
                key: ValueKey(widget.quantity),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: ExperienceThemeTokens.of(context).textStyle(
                  'label',
                  TextStyle(
                    color:
                        ExperienceThemeTokens.of(
                              context,
                            ).hasRole('text.primary') ||
                            ExperienceThemeTokens.of(
                              context,
                            ).hasRole('bg.raised')
                        ? ExperienceThemeTokens.of(context).foregroundOn(
                            ProductCardStyle.backgroundFor(context),
                          )
                        : ProductCardStyle.ivory,
                    fontSize: AppType.bodySmall,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: widget.canAdd
            ? 'Add one ${widget.productName}'
            : 'Maximum available stock reached',
        onPressed: widget.canAdd ? _add : null,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        visualDensity: VisualDensity.standard,
        padding: EdgeInsets.zero,
        color: ExperienceThemeTokens.of(
          context,
        ).role('accent.primary', fallback: ProductCardStyle.lightGold),
        disabledColor: ProductCardStyle.secondary,
        iconSize: 20,
        icon: const Icon(Icons.add),
      ),
    ],
  );
}
