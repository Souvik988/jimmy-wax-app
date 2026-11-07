import 'package:flutter/material.dart';

import '../../core/data/experience.dart';
import 'experience_media.dart';

/// Published experience context available to feature widgets without importing
/// the app shell. A null bundle preserves the exact built-in feature tree.
class ExperienceScope extends InheritedWidget {
  const ExperienceScope({
    super.key,
    required this.bundle,
    required super.child,
  });
  final ExperienceBundle? bundle;
  static ExperienceBundle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ExperienceScope>()?.bundle;
  @override
  bool updateShouldNotify(ExperienceScope oldWidget) =>
      bundle != oldWidget.bundle;
}

class StudioBrandSlot extends StatelessWidget {
  const StudioBrandSlot({
    super.key,
    required this.slot,
    required this.fallback,
    this.fit,
  });
  final String slot;
  final Widget fallback;
  final BoxFit? fit;
  @override
  Widget build(BuildContext context) {
    final media = ExperienceScope.maybeOf(context)?.brandSlot(slot);
    return media == null
        ? fallback
        : ExperienceMedia(media: media, fit: fit, placeholder: fallback);
  }
}
