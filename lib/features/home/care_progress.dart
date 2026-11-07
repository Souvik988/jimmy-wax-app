import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_motion.dart';

/// Progress is derived entirely from the existing guide's checked steps.
class CareProgress extends StatelessWidget {
  const CareProgress({
    super.key,
    required this.completed,
    required this.total,
    required this.nextStep,
  });
  final int completed;
  final int total;
  final String? nextStep;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$completed of $total steps done',
          key: const ValueKey('care-guide-progress'),
          style: const TextStyle(
            color: AppColors.champagne,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          duration: AppMotion.duration(context, milliseconds: 280),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0, end: total == 0 ? 0 : completed / total),
          builder: (context, value, _) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 4,
              backgroundColor: AppColors.champagne.withValues(alpha: .12),
              color: AppColors.gold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          nextStep == null
              ? 'Your care ritual is complete.'
              : 'Next: $nextStep',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
}
