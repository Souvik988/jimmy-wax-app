import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_type.dart';
import '../theme/product_card_style.dart';
import '../theme/experience_theme.dart';
import 'app_motion.dart';
import 'gold_edge_shine.dart';

class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onTap,
    this.compact = false,
    this.expand = false,
    this.pill = false,
    this.outline = false,
    this.shine = false,
    this.cornerRadius,
    this.trailingIcon,
  });
  final String label;
  final VoidCallback? onTap;
  final bool compact;
  final bool expand;

  /// Full-height pill with a champagne-to-gold gradient, used on the mascot
  /// scene screens (matches the owner's mockups).
  final bool pill;

  /// Secondary weight: gold outline and label on a transparent fill. Used where
  /// several actions repeat (e.g. "Add" on every product card) so gold stays an
  /// accent (~10 % of the view) instead of a wall of filled buttons. A success
  /// state flips it to the filled style.
  final bool outline;

  /// Short champagne reflection for product add actions; it rests between
  /// passes and is disabled with the system's reduced-motion setting.
  final bool shine;
  final double? cornerRadius;
  final IconData? trailingIcon;

  static double minimumHeight(
    BuildContext context, {
    bool compact = false,
    bool pill = false,
  }) {
    final style = ExperienceThemeTokens.of(context).textStyle(
      'label',
      TextStyle(
        fontSize: compact ? AppType.bodySmall : AppType.body,
        height: 1.2,
      ),
    );
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        (style.height ?? 1.2);
    return (line + 24).clamp(
      pill
          ? 56.0
          : compact
          ? 48.0
          : 52.0,
      double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ExperienceThemeTokens.of(context);
    final button = _button(context);
    return PressFeedback(
      enabled: onTap != null,
      child: shine && onTap != null
          ? GoldEdgeShine(
              seed: label,
              radius: tokens.radius(
                pill ? 'pill' : 'control',
                fallback: cornerRadius ?? (pill ? 999 : 12),
              ),
              child: button,
            )
          : button,
    );
  }

  Widget _button(BuildContext context) {
    if (!pill) return _plain(context);
    final enabled = onTap != null;
    final tokens = ExperienceThemeTokens.of(context);
    final gold = tokens.role('accent.primary', fallback: AppColors.gold);
    var champagne = tokens.role('accent.soft', fallback: AppColors.champagne);
    final foreground =
        tokens.hasRole('accent.primary') || tokens.hasRole('text.onAccent')
        ? tokens.foregroundOn(gold, role: 'text.onAccent')
        : AppColors.espresso;
    if ((tokens.hasRole('accent.primary') || tokens.hasRole('accent.soft')) &&
        experienceContrastRatio(foreground, champagne) < 4.5) {
      // Opposite accent luminance must not erase the label halfway down a pill.
      champagne = gold;
    }
    final radius = tokens.radius('pill', fallback: cornerRadius ?? 999);
    return SizedBox(
      width: expand ? double.infinity : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: minimumHeight(context, pill: true),
        ),
        child: Opacity(
          opacity: enabled ? 1 : .55,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [champagne, gold],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(radius),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: gold.withValues(alpha: .35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                elevation: 0,
                foregroundColor: foreground,
                disabledForegroundColor: foreground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: cornerRadius != null || tokens.radii.containsKey('pill')
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(radius),
                      )
                    : const StadiumBorder(),
              ),
              child: _label(
                context,
                const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: AppType.body,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _plain(BuildContext context) {
    final tokens = ExperienceThemeTokens.of(context);
    final background = tokens.role(
      'bg.raised',
      fallback: ProductCardStyle.espresso,
    );
    final gold = tokens.role('accent.primary', fallback: AppColors.warmGold);
    final accentText = tokens.role(
      'accent.primary',
      fallback: ProductCardStyle.lightGold,
    );
    final outlineForeground =
        tokens.hasRole('accent.primary') || tokens.hasRole('bg.raised')
        ? accessibleExperienceColor(accentText, background)
        : ProductCardStyle.lightGold;
    final filledForeground =
        tokens.hasRole('accent.primary') || tokens.hasRole('text.onAccent')
        ? tokens.foregroundOn(gold, role: 'text.onAccent')
        : AppColors.espresso;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        tokens.radius('control', fallback: cornerRadius ?? 12),
      ),
    );
    final style = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: compact ? AppType.bodySmall : AppType.body,
    );
    final height = minimumHeight(context, compact: compact);
    return SizedBox(
      width: expand ? double.infinity : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: outline
            ? OutlinedButton(
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: outlineForeground,
                  disabledForegroundColor: AppColors.muted,
                  backgroundColor: background,
                  side: BorderSide(
                    color: onTap == null
                        ? AppColors.muted.withValues(alpha: .4)
                        : tokens.role(
                            'border.strong',
                            fallback: AppColors.gold.withValues(alpha: .75),
                          ),
                    width: 1.2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  minimumSize: Size(48, height),
                  shape: shape,
                ),
                child: _label(context, style),
              )
            : ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: filledForeground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  minimumSize: Size(48, height),
                  shape: shape,
                ),
                child: _label(context, style),
              ),
      ),
    );
  }

  Widget _label(BuildContext context, TextStyle style) => AnimatedSwitcher(
    duration: AppMotion.duration(context, milliseconds: 180),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: trailingIcon == null
        ? Text(
            label,
            key: ValueKey(label),
            textAlign: TextAlign.center,
            style: ExperienceThemeTokens.of(context).textStyle('label', style),
          )
        : Row(
            key: ValueKey(label),
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: ExperienceThemeTokens.of(
                    context,
                  ).textStyle('label', style),
                ),
              ),
              const SizedBox(width: 14),
              Icon(trailingIcon, size: 24),
            ],
          ),
  );
}
