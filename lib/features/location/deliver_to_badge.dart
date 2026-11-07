import 'package:flutter/material.dart';

import '../../core/location/location_controller.dart';
import '../../core/theme/app_colors.dart';
import 'location_sheet.dart';

/// Home header: "Deliver to <area>". Tapping it reopens the location pop-up so
/// the customer can change the area at any time.
class DeliverToBadge extends StatelessWidget {
  const DeliverToBadge({super.key, required this.controller});
  final LocationController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final location = controller.current;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final label = location?.label ?? 'Set your location';
      final serviceable = controller.serviceable;
      return Semantics(
        button: true,
        label: location == null
            ? 'Delivery location not set. Double tap to set it.'
            : 'Deliver to $label. Double tap to change.',
        child: ExcludeSemantics(
          child: InkWell(
            key: const ValueKey('deliver-to'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => showLocationSheet(context, controller),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: AppColors.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Deliver to',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        Row(
                          children: [
                            Flexible(
                              child: AnimatedSwitcher(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 250),
                                child: Text(
                                  label,
                                  key: ValueKey(label),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: location == null
                                        ? AppColors.champagne
                                        : AppColors.text,
                                  ),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down,
                              size: 18,
                              color: AppColors.muted,
                            ),
                            if (serviceable != null) ...[
                              const SizedBox(width: 4),
                              Container(
                                key: ValueKey(
                                  serviceable
                                      ? 'deliverable-dot'
                                      : 'not-deliverable-dot',
                                ),
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: serviceable
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
