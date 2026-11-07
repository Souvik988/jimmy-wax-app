import 'package:flutter/material.dart';

import 'app_colors.dart';

/// JIMMY WAX type scale.
///
/// Readable mobile roles: 14 · 16 · 18 · 20 · 22 · 26 · 34 sp.
/// Secondary copy remains readable alongside the larger 18 sp body.
/// Line height tightens as size grows
/// (body 1.5 → display 1.15) so paragraphs breathe and headlines stay compact.
/// The editorial serif is reserved for display/headline; everything operational
/// is the sans.
abstract final class AppType {
  static const caption = 14.0;
  static const bodySmall = 16.0;
  static const body = 18.0;
  static const subtitle = 20.0;
  static const title = 22.0;
  static const headline = 26.0;
  static const display = 34.0;

  /// The scale as a list, used to snap and to audit.
  static const scale = [
    caption,
    bodySmall,
    body,
    subtitle,
    title,
    headline,
    display,
  ];

  static TextStyle captionStyle({Color color = AppColors.muted}) =>
      TextStyle(fontSize: caption, height: 1.4, color: color);

  static TextStyle bodySmallStyle({Color color = AppColors.muted}) =>
      TextStyle(fontSize: bodySmall, height: 1.45, color: color);

  static TextStyle bodyStyle({Color color = AppColors.text}) =>
      TextStyle(fontSize: body, height: 1.5, color: color);

  /// Card/product title: 16 sp, semibold.
  static TextStyle cardTitle({Color color = AppColors.text}) => TextStyle(
    fontSize: bodySmall,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: color,
  );

  /// Price: 18 sp bold, tabular so columns of prices line up.
  static TextStyle price({Color color = AppColors.text}) => TextStyle(
    fontSize: body,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
