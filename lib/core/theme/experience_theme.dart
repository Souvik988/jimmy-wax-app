import 'package:flutter/material.dart';

import 'app_colors.dart';

/// CSS hex colours use trailing alpha (#RRGGBBAA), whereas Flutter uses ARGB.
/// Invalid or unsupported values never replace the hand-tuned theme.
Color? parseExperienceColor(Object? value) {
  if (value is! String ||
      !RegExp(r'^#(?:[\da-fA-F]{6}|[\da-fA-F]{8})$').hasMatch(value)) {
    return null;
  }
  final digits = value.substring(1);
  final rgb = int.parse(digits.substring(0, 6), radix: 16);
  final alpha = digits.length == 8
      ? int.parse(digits.substring(6), radix: 16)
      : 255;
  return Color((alpha << 24) | rgb);
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? value.map((key, item) => MapEntry('$key', item)) : const {};

/// Runtime design tokens. Widgets retain their own defaults unless a published
/// value exists; this extension never mutates the build-time AppColors constants.
@immutable
class ExperienceThemeTokens extends ThemeExtension<ExperienceThemeTokens> {
  const ExperienceThemeTokens({
    this.roles = const {},
    this.palette = const {},
    this.radii = const {},
    this.durations = const {},
    this.easings = const {},
    this.scale = const {},
    this.families = const {},
    this.surfaces = const {},
    this.intensity,
  });

  final Map<String, Color> roles;
  final Map<String, Color> palette;
  final Map<String, double> radii;
  final Map<String, Duration> durations;
  final Map<String, Curve> easings;
  final Map<String, Map<String, dynamic>> scale;
  final Map<String, Map<String, dynamic>> families;
  final Map<String, dynamic> surfaces;
  final String? intensity;

  static ExperienceThemeTokens of(BuildContext context) =>
      Theme.of(context).extension<ExperienceThemeTokens>() ??
      const ExperienceThemeTokens();

  static const _defaults = {
    'bg.deep': AppColors.ink,
    'bg.base': AppColors.night,
    'bg.raised': AppColors.surface,
    'bg.elevated': AppColors.elevated,
    'bg.overlay': Color(0xDD041932),
    'text.primary': AppColors.text,
    'text.secondary': AppColors.muted,
    'text.muted': AppColors.subtle,
    'text.onAccent': AppColors.ink,
    'border.subtle': Color(0x40E7B54A),
    'border.strong': AppColors.gold,
    'accent.primary': AppColors.gold,
    'accent.hover': AppColors.warmGold,
    'accent.pressed': Color(0xFFC99534),
    'accent.soft': AppColors.champagne,
    'focus.ring': AppColors.champagne,
    'state.success': AppColors.success,
    'state.warning': AppColors.gold,
    'state.error': AppColors.error,
    'state.info': AppColors.blueReflection,
  };

  factory ExperienceThemeTokens.fromJson(Map<String, dynamic> tokens) {
    Map<String, Color> colors(Object? source) => {
      for (final entry in _map(source).entries)
        if (parseExperienceColor(entry.value) case final Color color)
          entry.key: color,
    };
    final color = _map(tokens['color']);
    final motion = _map(tokens['motion']);
    final type = _map(tokens['type']);
    return ExperienceThemeTokens(
      roles: colors(color['roles']),
      palette: colors(color['palette']),
      radii: {
        for (final entry in _map(tokens['radius']).entries)
          if (entry.value is num && (entry.value as num).isFinite)
            entry.key: (entry.value as num).toDouble().clamp(0, 999),
      },
      durations: {
        for (final entry in _map(motion['durations']).entries)
          if (entry.value is num && (entry.value as num).isFinite)
            entry.key: Duration(
              milliseconds: (entry.value as num).toInt().clamp(100, 800),
            ),
      },
      easings: {
        for (final entry in _map(motion['easings']).entries)
          if (_curve(entry.value) case final Curve curve) entry.key: curve,
      },
      scale: {
        for (final entry in _map(type['scale']).entries)
          if (entry.value is Map) entry.key: _map(entry.value),
      },
      families: {
        for (final entry in _map(type['families']).entries)
          if (entry.value is Map) entry.key: _map(entry.value),
      },
      surfaces: _map(tokens['surfaces']),
      intensity: switch (motion['intensity']) {
        'calm' => 'calm',
        'standard' => 'standard',
        'cinematic' => 'cinematic',
        _ => null,
      },
    );
  }

  static Curve? _curve(Object? raw) {
    if (raw is! List || raw.length != 4 || !raw.every((e) => e is num)) {
      return null;
    }
    final values = raw.cast<num>().map((e) => e.toDouble()).toList();
    if (!values.every((e) => e.isFinite)) return null;
    return Cubic(
      values[0].clamp(0, 1),
      values[1].clamp(-2, 2),
      values[2].clamp(0, 1),
      values[3].clamp(-2, 2),
    );
  }

  bool hasRole(String name) => roles.containsKey(name);
  Color role(String name, {Color? fallback}) =>
      roles[name] ?? fallback ?? _defaults[name] ?? AppColors.text;
  Color? paletteColor(String name) => palette[name];
  double radius(String name, {double? fallback}) =>
      radii[name] ?? fallback ?? (name == 'pill' ? 999 : 16);
  Duration duration(String name, {Duration? fallback}) =>
      durations[name] ?? fallback ?? const Duration(milliseconds: 300);
  Curve curve(String name, {Curve? fallback}) =>
      easings[name] ?? fallback ?? Curves.easeInOutCubic;

  /// Applies only present type fields. Tracking in the contract is em, while
  /// Flutter's letterSpacing is logical pixels, so it follows the resolved size.
  TextStyle textStyle(String name, TextStyle fallback) {
    final item = scale[name] ?? const <String, dynamic>{};
    double? number(String key, double min, double max) {
      final value = item[key];
      return value is num && value.isFinite
          ? value.toDouble().clamp(min, max)
          : null;
    }

    final size = number('size', 8, 200);
    final rawWeight = number('weight', 100, 900);
    final familyRole = switch (name) {
      'hero' || 'h1' || 'h2' || 'h3' => 'display',
      _ => 'body',
    };
    final family = families[familyRole];
    final familyName = family?['family'];
    final fallbackNames = family?['fallback'];
    final tracking = number('tracking', -.2, .5);
    return fallback.copyWith(
      fontSize: size,
      height: number('lineHeight', .8, 2.5),
      fontWeight: rawWeight == null
          ? null
          : FontWeight.values[(rawWeight / 100).round().clamp(1, 9) - 1],
      letterSpacing: tracking == null
          ? null
          : tracking * (size ?? fallback.fontSize ?? 16),
      fontFamily: familyName is String && familyName.trim().isNotEmpty
          ? familyName.trim()
          : null,
      fontFamilyFallback: fallbackNames is String
          ? [
              ...fallbackNames
                  .split(',')
                  .map((e) => e.trim().replaceAll(RegExp("['\"]"), ''))
                  .where((e) => e.isNotEmpty),
              if (familyRole == 'display') 'JimmyEditorial',
            ]
          : null,
    );
  }

  Color foregroundOn(Color background, {String role = 'text.primary'}) =>
      accessibleExperienceColor(this.role(role), background);

  @override
  ExperienceThemeTokens copyWith({
    Map<String, Color>? roles,
    Map<String, Color>? palette,
    Map<String, double>? radii,
    Map<String, Duration>? durations,
    Map<String, Curve>? easings,
    Map<String, Map<String, dynamic>>? scale,
    Map<String, Map<String, dynamic>>? families,
    Map<String, dynamic>? surfaces,
    String? intensity,
  }) => ExperienceThemeTokens(
    roles: roles ?? this.roles,
    palette: palette ?? this.palette,
    radii: radii ?? this.radii,
    durations: durations ?? this.durations,
    easings: easings ?? this.easings,
    scale: scale ?? this.scale,
    families: families ?? this.families,
    surfaces: surfaces ?? this.surfaces,
    intensity: intensity ?? this.intensity,
  );

  @override
  ExperienceThemeTokens lerp(covariant ExperienceThemeTokens? other, double t) {
    if (other == null) return this;
    // Font/layout changes switch atomically; interpolating two published
    // layouts can temporarily violate contrast or their spacing constraints.
    return t < .5 ? this : other;
  }
}

double experienceContrastRatio(Color foreground, Color background) {
  final opaqueBackground = Color.alphaBlend(background, Colors.black);
  final visibleForeground = Color.alphaBlend(foreground, opaqueBackground);
  final a = visibleForeground.computeLuminance();
  final b = opaqueBackground.computeLuminance();
  return a >= b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
}

/// Keeps the operator's hue when it is readable; lifts/darkens only enough to
/// meet WCAG AA for normal text. Translucent copy is checked after compositing.
Color accessibleExperienceColor(
  Color foreground,
  Color background, {
  double minimum = 4.5,
}) {
  if (experienceContrastRatio(foreground, background) >= minimum) {
    return foreground;
  }
  final target =
      experienceContrastRatio(Colors.white, background) >=
          experienceContrastRatio(Colors.black, background)
      ? Colors.white
      : Colors.black;
  var low = 0.0;
  var high = 1.0;
  for (var i = 0; i < 16; i++) {
    final middle = (low + high) / 2;
    final candidate = Color.lerp(foreground, target, middle)!;
    if (experienceContrastRatio(candidate, background) >= minimum) {
      high = middle;
    } else {
      low = middle;
    }
  }
  return Color.lerp(foreground, target, high)!;
}

/// Applies published values to Material controls and text. Empty tokens retain
/// exactly the built-in ThemeData, including its transparent shared canvas.
ThemeData applyExperienceTheme(ThemeData base, Map<String, dynamic> tokens) {
  if (tokens.isEmpty) return base;
  final experience = ExperienceThemeTokens.fromJson(tokens);
  final hasColors = experience.roles.isNotEmpty;
  final background = experience.role('bg.base');
  final surface = experience.role('bg.raised');
  final elevated = experience.role('bg.elevated');
  final primary = experience.role('accent.primary');
  final onSurface = experience.foregroundOn(surface);
  final onBackground = experience.foregroundOn(background);
  final muted = experience.foregroundOn(surface, role: 'text.secondary');
  final onAccent = experience.foregroundOn(primary, role: 'text.onAccent');
  final scheme = hasColors
      ? base.colorScheme.copyWith(
          primary: primary,
          onPrimary: onAccent,
          secondary: experience.role('accent.soft'),
          onSecondary: experience.foregroundOn(
            experience.role('accent.soft'),
            role: 'text.onAccent',
          ),
          surface: surface,
          onSurface: onSurface,
          onSurfaceVariant: muted,
          surfaceContainerLowest: experience.role('bg.deep'),
          surfaceContainerLow: surface,
          surfaceContainer: elevated,
          surfaceContainerHigh: elevated,
          surfaceContainerHighest: elevated,
          outline: experience.role('border.strong'),
          outlineVariant: experience.role('border.subtle'),
          error: experience.role('state.error'),
          onError: experience.foregroundOn(
            experience.role('state.error'),
            role: 'text.onAccent',
          ),
        )
      : base.colorScheme;
  TextStyle? style(String role, TextStyle? old, {bool secondary = false}) {
    if (old == null) return null;
    final updated = experience.textStyle(role, old);
    return hasColors
        ? updated.copyWith(
            color: experience.foregroundOn(
              background,
              role: secondary ? 'text.secondary' : 'text.primary',
            ),
          )
        : updated;
  }

  final old = base.textTheme;
  final text = old.copyWith(
    displayLarge: style('hero', old.displayLarge),
    displayMedium: style('hero', old.displayMedium),
    displaySmall: style('hero', old.displaySmall),
    headlineLarge: style('h1', old.headlineLarge),
    headlineMedium: style('h1', old.headlineMedium),
    headlineSmall: style('h2', old.headlineSmall),
    titleLarge: style('h3', old.titleLarge),
    titleMedium: style('h3', old.titleMedium),
    titleSmall: style('label', old.titleSmall),
    bodyLarge: style('body', old.bodyLarge),
    bodyMedium: style('body', old.bodyMedium),
    bodySmall: style('small', old.bodySmall, secondary: true),
    labelLarge: style('label', old.labelLarge),
    labelMedium: style('label', old.labelMedium),
    labelSmall: style('small', old.labelSmall, secondary: true),
  );
  final cardRadius = experience.radii['card'];
  final controlRadius = experience.radii['control'];
  final surfaceShape = cardRadius == null
      ? null
      : RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius));
  final buttonShape = controlRadius == null
      ? null
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        );
  final navActive = accessibleExperienceColor(primary, background, minimum: 3);
  return base.copyWith(
    colorScheme: scheme,
    textTheme: text,
    extensions: [
      ...base.extensions.values.where((e) => e is! ExperienceThemeTokens),
      experience,
    ],
    cardTheme: base.cardTheme.copyWith(
      color: hasColors ? surface : null,
      shape: surfaceShape,
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: hasColors ? elevated : null,
      shape: surfaceShape,
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: hasColors ? elevated : null,
      shape: surfaceShape,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      foregroundColor: hasColors ? onBackground : null,
      titleTextStyle: style('h3', base.appBarTheme.titleTextStyle),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      textColor: hasColors ? onSurface : null,
      iconColor: hasColors ? primary : null,
      titleTextStyle: style('body', base.listTileTheme.titleTextStyle),
      subtitleTextStyle: style(
        'small',
        base.listTileTheme.subtitleTextStyle,
        secondary: true,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        foregroundColor: hasColors ? WidgetStatePropertyAll(onSurface) : null,
        side: hasColors
            ? WidgetStatePropertyAll(
                BorderSide(color: experience.role('border.strong')),
              )
            : null,
        shape: buttonShape == null ? null : WidgetStatePropertyAll(buttonShape),
      ),
    ),
    navigationBarTheme: hasColors
        ? base.navigationBarTheme.copyWith(
            backgroundColor: background,
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: states.contains(WidgetState.selected)
                    ? navActive
                    : experience.foregroundOn(
                        background,
                        role: 'text.secondary',
                      ),
              ),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final existing = base.navigationBarTheme.labelTextStyle?.resolve(
                states,
              );
              return experience
                  .textStyle('label', existing ?? const TextStyle())
                  .copyWith(
                    color: states.contains(WidgetState.selected)
                        ? accessibleExperienceColor(primary, background)
                        : experience.foregroundOn(
                            background,
                            role: 'text.secondary',
                          ),
                  );
            }),
          )
        : base.navigationBarTheme,
  );
}
