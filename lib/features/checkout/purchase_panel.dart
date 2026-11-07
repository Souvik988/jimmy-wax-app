import 'package:flutter/material.dart';

import '../../core/theme/product_card_style.dart';

/// Shared receipt material for the delivery, payment and review journey.
class PurchasePanel extends StatelessWidget {
  const PurchasePanel({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.action,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: ProductCardStyle.decorationFor(quiet: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: ProductCardStyle.lightGold),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: ProductCardStyle.ivory,
                ),
              ),
            ),
            ?action,
          ],
        ),
        const SizedBox(height: 10),
        DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 16,
            height: 1.4,
            color: ProductCardStyle.secondary,
          ),
          child: child,
        ),
      ],
    ),
  );
}

/// Combines address fragments without wasting one line on every field.
String compactDeliveryAddress(Map<String, String> address) {
  String combine(List<String> keys) => keys
      .map((key) => address[key]?.trim() ?? '')
      .where((value) => value.isNotEmpty)
      .toSet()
      .join(', ');
  return [
    combine(['address', 'landmark']),
    combine(['city', 'state', 'pin']),
  ].where((value) => value.isNotEmpty).join('\n');
}
