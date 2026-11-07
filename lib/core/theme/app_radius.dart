import 'package:flutter/material.dart';

/// Corner radii: a 4-step scale (8 · 12 · 16 · 24) plus the pill.
///
/// Nesting rule: an inner radius is the outer radius minus the gap between them
/// (a 16 card with 8 of padding holds an 8 image), which keeps the corners
/// concentric instead of looking pinched. The legacy names map onto the scale.
abstract final class AppRadius {
  static const r8 = BorderRadius.all(Radius.circular(8));
  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(16));
  static const r24 = BorderRadius.all(Radius.circular(24));

  /// Inner corner for a child inset by [inset] inside a 16 card.
  static BorderRadius inner(double inset, {double outer = 16}) =>
      BorderRadius.circular((outer - inset).clamp(0, outer));

  // Legacy names (kept so existing screens compile): all land on the scale.
  static const small = r12;
  static const standard = r16;
  static const large = r24;
  static const hero = r24;
  static const pill = BorderRadius.all(Radius.circular(999));
}
