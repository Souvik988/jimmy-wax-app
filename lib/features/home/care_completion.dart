import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../mascot/mascot_view.dart';

/// A milestone on the page's canvas: the character has no photo frame or card.
class CareCompletion extends StatelessWidget {
  const CareCompletion({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 240,
                  height: 200,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        AppColors.gold.withValues(alpha: .12),
                        AppColors.gold.withValues(alpha: 0),
                      ],
                      stops: const [.1, 1],
                    ),
                  ),
                ),
              ),
              const MascotView(
                pose: MascotPose.cheer,
                height: 200,
                sparkle: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Icon(
            Icons.check_circle_outline,
            color: AppColors.champagne,
            size: 24,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Shine unlocked!',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: AppColors.champagne),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'You completed the full care ritual. Your shoes will thank you.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    ),
  );
}
