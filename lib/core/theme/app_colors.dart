import 'package:flutter/material.dart';

/// Ribbon-blue colour roles derived from the owner's DSC06311 photograph.
/// Gold remains the action colour; blue reflections belong to the material.
abstract final class AppColors {
  static const ink = Color(0xFF041932);
  // Existing components use this role for dark ink on gold/cream controls.
  static const espresso = ink;
  static const night = Color(0xFF062A52);
  static const surface = Color(0xFF0B2E57);
  static const elevated = Color(0xFF10365F);
  static const softSurface = Color(0xFF163D67);
  static const ribbonBlue = Color(0xFF033578);
  static const cobalt = Color(0xFF064D99);
  static const blueReflection = Color(0xFF4E93DF);
  static const canvasHighlight = Color(0xFF124378);
  static const gold = Color(0xFFE7B54A);
  static const warmGold = Color(0xFFF5C968);
  static const champagne = Color(0xFFF6D98B);
  static const cognac = Color(0xFF8A431F);
  static const mahogany = Color(0xFF4A1F12);
  static const cream = Color(0xFFFFF6E8);
  static const text = Color(0xFFFFF9F1);
  static const muted = Color(0xFFC4CCD7);
  static const subtle = Color(0xFFB1C3D6);
  // A separate secondary ink for cream search/input surfaces.
  static const onCreamSecondary = Color(0xFF625244);
  // Same status hues, lifted for readable text on the blue surface tiers.
  static const success = Color(0xFF85D69B);
  static const error = Color(0xFFFF9690);
}
