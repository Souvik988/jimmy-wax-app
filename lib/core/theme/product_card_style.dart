import 'package:flutter/material.dart';

import 'experience_theme.dart';

/// Warm commerce surfaces sit over the shared ribbon-blue canvas. Product,
/// category, care-story and review cards use the same espresso/gold material.
abstract final class ProductCardStyle {
  static const espresso = Color(0xFF2A170D);
  static const bronze = Color(0xFF5B341A);
  static const warmHighlight = Color(0xFF7A4A23);
  static const ivory = Color(0xFFF7F1E8);
  // 4.65:1 even over the lightest bronze stop in this card gradient.
  static const secondary = Color(0xFFDCCAB5);
  static const muted = Color(0xFFBDAA93);
  static const rimGold = Color(0xFFD8A63C);
  static const lightGold = Color(0xFFF3D57A);
  static const radius = BorderRadius.all(Radius.circular(24));

  static BoxDecoration get decoration => decorationFor();

  /// Native commerce cards keep today's espresso material until the operator
  /// explicitly publishes surface/border roles. Partial documents do not erase
  /// the image treatment or introduce a second layout.
  static BoxDecoration decorationForContext(
    BuildContext context, {
    BorderRadius? radius,
    bool selected = false,
    bool quiet = false,
  }) {
    final tokens = ExperienceThemeTokens.of(context);
    final publishedRadius = tokens.radii['card'];
    final shape =
        radius ??
        (publishedRadius == null
            ? ProductCardStyle.radius
            : BorderRadius.circular(publishedRadius));
    final original = decorationFor(
      radius: shape,
      selected: selected,
      quiet: quiet,
    );
    final base = tokens.roles['bg.raised'];
    final edge = tokens.roles['border.strong'];
    return original.copyWith(
      gradient: base == null
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(base, Colors.white, quiet ? .03 : .08)!,
                base,
                Color.lerp(base, Colors.black, .15)!,
              ],
              stops: const [0, .32, 1],
            ),
      border: edge == null
          ? null
          : Border.all(color: edge, width: selected ? 1.5 : 1.1),
    );
  }

  static Color backgroundFor(BuildContext context) =>
      ExperienceThemeTokens.of(context).role('bg.raised', fallback: espresso);

  static Color edgeFor(BuildContext context) => ExperienceThemeTokens.of(
    context,
  ).role('border.strong', fallback: rimGold);

  static TextStyle _textFor(
    BuildContext context,
    TextStyle fallback,
    String type,
    String color,
  ) {
    final tokens = ExperienceThemeTokens.of(context);
    var style = tokens.textStyle(type, fallback);
    if (tokens.hasRole(color) || tokens.hasRole('bg.raised')) {
      final base = backgroundFor(context);
      final top = tokens.hasRole('bg.raised')
          ? Color.lerp(base, Colors.white, .08)!
          : warmHighlight;
      style = style.copyWith(
        color: accessibleExperienceColor(
          tokens.role(color, fallback: fallback.color),
          top,
        ),
      );
    }
    return style;
  }

  static TextStyle titleFor(BuildContext context) =>
      _textFor(context, title, 'h3', 'text.primary');
  static TextStyle subtitleFor(BuildContext context) =>
      _textFor(context, subtitle, 'small', 'text.secondary');
  static TextStyle priceFor(BuildContext context) =>
      _textFor(context, price, 'h3', 'text.primary');
  static TextStyle oldPriceFor(BuildContext context) =>
      _textFor(context, oldPrice, 'small', 'text.secondary');

  static BoxDecoration decorationFor({
    BorderRadius radius = ProductCardStyle.radius,
    bool selected = false,
    bool quiet = false,
  }) => BoxDecoration(
    borderRadius: radius,
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: quiet
          ? const [Color(0xFF482B19), Color(0xFF321C11), espresso]
          : const [warmHighlight, bronze, Color(0xFF3A2112), espresso],
      stops: quiet ? const [0, .46, 1] : const [0, .19, .62, 1],
    ),
    border: Border.all(
      color: rimGold.withValues(
        alpha: selected
            ? 1
            : quiet
            ? .58
            : .88,
      ),
      width: selected ? 1.5 : 1.1,
    ),
    boxShadow: [
      BoxShadow(
        color: rimGold.withValues(
          alpha: selected
              ? .19
              : quiet
              ? .08
              : .13,
        ),
        blurRadius: selected ? 18 : 14,
        spreadRadius: -3,
      ),
      const BoxShadow(
        color: Color(0x66000000),
        blurRadius: 20,
        offset: Offset(0, 8),
      ),
    ],
  );

  static const title = TextStyle(
    fontFamily: 'JimmyEditorial',
    fontSize: 16,
    height: 1.18,
    fontWeight: FontWeight.w700,
    color: ivory,
  );

  static const subtitle = TextStyle(
    fontSize: 13,
    height: 1.25,
    color: secondary,
  );

  static const price = TextStyle(
    fontSize: 18,
    height: 1.15,
    fontWeight: FontWeight.w700,
    color: ivory,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const oldPrice = TextStyle(
    fontSize: 13,
    height: 1.15,
    color: secondary,
    decoration: TextDecoration.lineThrough,
    decorationColor: secondary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
