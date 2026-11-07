import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'experience_theme.dart';

/// Shared satin-blue surfaces, lit from the upper left like the brand ribbon.
/// A quiet cobalt reflection, fine edge and contact shadow provide depth.
enum SurfaceTier {
  /// Cards, list rows and inputs.
  raised,

  /// Sitting above cards: sheets, dialogs, pinned bars.
  overlay,
}

abstract final class AppSurface {
  static BoxDecoration decoration({
    BuildContext? context,
    SurfaceTier tier = SurfaceTier.raised,
    BorderRadius radius = AppRadius.standard,
    Color? tint,
    bool selected = false,
  }) {
    final tokens = context == null
        ? const ExperienceThemeTokens()
        : ExperienceThemeTokens.of(context);
    final publishedSurface =
        tokens.roles[tier == SurfaceTier.raised ? 'bg.raised' : 'bg.elevated'];
    final base =
        tint ??
        publishedSurface ??
        (tier == SurfaceTier.raised
            ? AppColors.elevated
            : AppColors.softSurface);
    final reflection = publishedSurface == null
        ? AppColors.blueReflection
        : Colors.white;
    final top = Color.lerp(base, reflection, .09)!;
    final shadowAlpha = tier == SurfaceTier.raised ? .34 : .5;
    return BoxDecoration(
      borderRadius: tokens.radii['card'] == null
          ? radius
          : BorderRadius.circular(tokens.radius('card')),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(base, reflection, .065)!,
          base,
          top,
          base,
          Color.lerp(
            base,
            publishedSurface == null ? AppColors.ink : Colors.black,
            .08,
          )!,
        ],
        stops: const [0, .27, .38, .55, 1],
      ),
      border: Border.all(
        color: selected
            ? tokens.role(
                'border.strong',
                fallback: AppColors.gold.withValues(alpha: .7),
              )
            : tokens.role(
                'border.subtle',
                fallback: AppColors.blueReflection.withValues(alpha: .28),
              ),
      ),
      boxShadow: [
        // Contact shadow: tight, dark, directly under the edge.
        BoxShadow(
          color: Colors.black.withValues(alpha: shadowAlpha + .1),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
        // Ambient shadow: wide, soft, falls away from the light.
        BoxShadow(
          color: Colors.black.withValues(alpha: shadowAlpha),
          blurRadius: tier == SurfaceTier.raised ? 18 : 28,
          offset: Offset(0, tier == SurfaceTier.raised ? 8 : 12),
        ),
      ],
    );
  }
}
