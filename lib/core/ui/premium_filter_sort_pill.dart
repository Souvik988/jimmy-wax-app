import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_type.dart';
import 'app_motion.dart';

/// A compact catalog action with the blue enamel and gold rim of the listing.
///
/// The 48 dp minimum height preserves a comfortable touch target. Motion is
/// limited to press feedback and is disabled by the platform's reduced-motion
/// preference. The warm product-card styling intentionally does not bleed into
/// controls that sit directly on the blue page background.
class PremiumFilterSortPill extends StatefulWidget {
  const PremiumFilterSortPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.semanticsLabel,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected;
  final String? semanticsLabel;

  @override
  State<PremiumFilterSortPill> createState() => _PremiumFilterSortPillState();
}

class _PremiumFilterSortPillState extends State<PremiumFilterSortPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, milliseconds: 140);
    final borderColor = widget.selected
        ? AppColors.champagne
        : AppColors.gold.withValues(alpha: .82);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.semanticsLabel ?? widget.label,
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed && !MediaQuery.disableAnimationsOf(context) ? .975 : 1,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            borderRadius: AppRadius.pill,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.night, AppColors.blueReflection, .12)!,
                AppColors.night.withValues(alpha: .94),
                AppColors.ink.withValues(alpha: .94),
              ],
              stops: const [0, .42, 1],
            ),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(
                  alpha: _pressed || widget.selected ? .14 : .07,
                ),
                blurRadius: _pressed ? 13 : 9,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadius.pill,
            child: InkWell(
              onTap: widget.onPressed,
              onHighlightChanged: (pressed) {
                if (mounted && _pressed != pressed) {
                  setState(() => _pressed = pressed);
                }
              },
              excludeFromSemantics: true,
              borderRadius: AppRadius.pill,
              splashColor: AppColors.champagne.withValues(alpha: .12),
              highlightColor: AppColors.gold.withValues(alpha: .06),
              hoverColor: AppColors.gold.withValues(alpha: .05),
              focusColor: AppColors.gold.withValues(alpha: .10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, size: 18, color: AppColors.champagne),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: AppColors.champagne,
                        fontSize: AppType.bodySmall,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
