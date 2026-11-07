import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/experience_theme.dart';
import '../../core/ui/app_motion.dart';
import '../../core/ui/gold_button.dart';

typedef CareRitualStep = ({
  String label,
  String title,
  String body,
  String image,
  String description,
});

/// One editorial story instead of a stack of competing promotional banners.
/// The photography remains separate from accessible, interactive native UI.
class CareRitualSection extends StatefulWidget {
  const CareRitualSection({
    super.key,
    required this.onOpenGuide,
    required this.onShopCare,
    this.steps,
    this.imageBuilder,
    this.title,
    this.intro,
    this.animationDuration,
  });

  final VoidCallback? onOpenGuide;
  final VoidCallback? onShopCare;
  final List<CareRitualStep>? steps;
  final Widget Function(BuildContext context, int index)? imageBuilder;
  final String? title;
  final String? intro;
  final Duration? animationDuration;

  @override
  State<CareRitualSection> createState() => _CareRitualSectionState();
}

class _CareRitualSectionState extends State<CareRitualSection> {
  int _selected = 0;

  static const _builtInSteps = [
    (
      label: 'Clean',
      title: 'Start with a clean slate.',
      body: 'Brush away dust. Wipe gently with a clean, dry cloth.',
      image: 'assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg',
      description: 'Jimmy Wax care kit with a brush and microfiber cloth',
    ),
    (
      label: 'Apply',
      title: 'A little goes a long way.',
      body:
          'Use a small amount on your applicator. Spread in light, even strokes.',
      image: 'assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg',
      description: 'Twinkle Shine polish being dispensed onto a yellow sponge',
    ),
    (
      label: 'Buff',
      title: 'Bring back the shine.',
      body: 'Finish with a clean, dry cloth. Buff gently for an even finish.',
      image: 'assets/runtime/products/jimmy_wax_black_shoe_care_v01.jpg',
      description: 'Jimmy Wax polish beside a finished black leather shoe',
    ),
  ];
  List<CareRitualStep> get _steps => widget.steps ?? _builtInSteps;

  void _select(int index) {
    if (index == _selected) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    if (_steps.isEmpty) return const SizedBox.shrink();
    _selected = _selected.clamp(0, _steps.length - 1);
    final step = _steps[_selected];
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.animationDuration ??
              AppMotion.duration(context, milliseconds: 320);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 1.65,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: duration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(
                    begin: reduceMotion ? 1 : 1.035,
                    end: 1,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: widget.imageBuilder == null
                  ? Image.asset(
                      step.image,
                      key: ValueKey(step.image),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 1000,
                      semanticLabel: step.description,
                    )
                  : KeyedSubtree(
                      key: ValueKey('published-ritual-$_selected'),
                      child: widget.imageBuilder!(context, _selected),
                    ),
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xB30B0806)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 16,
              child: ExcludeSemantics(
                child: Text(
                  'THE CARE RITUAL / 0${_selected + 1}',
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final story = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_steps.length > 4 ||
            MediaQuery.textScalerOf(context).scale(14) > 20)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _steps.length; i++)
                ChoiceChip(
                  label: Text(_steps[i].label),
                  selected: i == _selected,
                  onSelected: (_) => _select(i),
                ),
            ],
          )
        else
          Row(
            children: [
              for (var index = 0; index < _steps.length; index++)
                Expanded(
                  child: Semantics(
                    selected: index == _selected,
                    button: true,
                    label: 'Care step ${index + 1}: ${_steps[index].label}',
                    child: ExcludeSemantics(
                      child: InkWell(
                        key: ValueKey('ritual-step-$index'),
                        onTap: () => _select(index),
                        borderRadius: BorderRadius.circular(8),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text.rich(
                                TextSpan(
                                  text: '0${index + 1}  ',
                                  style: TextStyle(
                                    color: index == _selected
                                        ? AppColors.champagne
                                        : AppColors.subtle,
                                    fontSize: 12,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: _steps[index].label,
                                      style: TextStyle(
                                        color: index == _selected
                                            ? AppColors.cream
                                            : AppColors.muted,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            AnimatedContainer(
                              duration: duration,
                              height: 2,
                              color: index == _selected
                                  ? AppColors.gold
                                  : AppColors.champagne.withValues(alpha: .12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Explore step ${_selected + 1} of ${_steps.length}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            TextButton(
              key: const ValueKey('ritual-next-step'),
              onPressed: () => _select((_selected + 1) % _steps.length),
              child: Text(
                _selected == _steps.length - 1
                    ? 'Back to ${_steps.first.label}'
                    : 'Next: ${_steps[_selected + 1].label} →',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: AnimatedSize(
            duration: duration,
            alignment: Alignment.topLeft,
            child: AnimatedSwitcher(
              duration: duration,
              child: Column(
                key: ValueKey(_selected),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: widget.steps == null
                        ? Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                          )
                        : ExperienceThemeTokens.of(context).textStyle(
                            'h2',
                            Theme.of(context).textTheme.headlineSmall!.copyWith(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    step.body,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (widget.onOpenGuide != null)
              GoldButton(
                label: 'Follow the guide',
                compact: true,
                onTap: widget.onOpenGuide,
                shine: widget.steps != null,
              ),
            if (widget.onShopCare != null)
              TextButton(
                onPressed: widget.onShopCare,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.champagne,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text('Shop care →'),
              ),
          ],
        ),
      ],
    );

    return Padding(
      key: const ValueKey('care-ritual-section'),
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.title == null)
            const Text(
              'A LITTLE CARE. A LASTING IMPRESSION.',
              style: TextStyle(
                color: AppColors.champagne,
                fontSize: 12,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.title ?? 'Good shoes deserve a ritual.',
            style: widget.title == null
                ? Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    height: 1.15,
                  )
                : ExperienceThemeTokens.of(context).textStyle(
                    'h2',
                    Theme.of(context).textTheme.headlineSmall!.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                    ),
                  ),
          ),
          if (widget.intro case final intro? when intro.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(intro, style: Theme.of(context).textTheme.bodyMedium),
          ],
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 640
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: image),
                      const SizedBox(width: 28),
                      Expanded(flex: 5, child: story),
                    ],
                  )
                : Column(children: [image, story]),
          ),
        ],
      ),
    );
  }
}
