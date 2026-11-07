import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';

/// Approved campaign artwork above native customer stories.
class TestimonialSection extends StatelessWidget {
  const TestimonialSection({super.key});
  static const heroAsset =
      'assets/runtime/testimonials/jimmy_wax_testimonial_hero.webp';
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label:
        'Customer testimonials for Jimmy Wax shoe care. What customers say. Real people. Real shine. Real stories.',
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.xl),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final heroHeight = width * 941 / 1672;
          final overlap = width < 600 ? 30.0 : 38.0;
          final fraction = width >= 1000
              ? .25
              : width >= 700
              ? .34
              : width >= 600
              ? .48
              : .90;
          return ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF3B2114),
                    ProductCardStyle.espresso,
                    Color(0xFF170D08),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  SizedBox(
                    height: heroHeight,
                    width: width,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          heroAsset,
                          key: const ValueKey('testimonial-hero'),
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          cacheWidth:
                              (width * MediaQuery.devicePixelRatioOf(context))
                                  .ceil()
                                  .clamp(1, 1672),
                        ),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 54,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  ProductCardStyle.espresso,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: heroHeight - overlap),
                    child: TestimonialCarousel(
                      viewportFraction: fraction,
                      showArrows: width >= 600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class TestimonialCarousel extends StatefulWidget {
  const TestimonialCarousel({
    super.key,
    required this.viewportFraction,
    required this.showArrows,
  });
  final double viewportFraction;
  final bool showArrows;
  @override
  State<TestimonialCarousel> createState() => _TestimonialCarouselState();
}

class _TestimonialCarouselState extends State<TestimonialCarousel> {
  late PageController _controller;
  int _active = 0;
  // Owner-supplied design references; these are separate from verified product reviews.
  static const _reviews = [
    _ReviewData(
      '08_avatar_1.png',
      'Rohan S.',
      'Kolkata',
      'Amazing shine! My shoes look new again.',
    ),
    _ReviewData(
      '09_avatar_2.png',
      'Sneha P.',
      'Mumbai',
      'Premium quality and very easy to use!',
    ),
    _ReviewData(
      '10_avatar_3.png',
      'Amit K.',
      'Pune',
      'Perfect for travel! Compact and super useful.',
    ),
    _ReviewData(
      '11_avatar_4.png',
      'Priya M.',
      'Bangalore',
      'Great quality and value for money.',
    ),
  ];
  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: widget.viewportFraction);
  }

  @override
  void didUpdateWidget(covariant TestimonialCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewportFraction != widget.viewportFraction) {
      final previous = _controller;
      _controller = PageController(
        initialPage: _active,
        viewportFraction: widget.viewportFraction,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    final target = page.clamp(0, _reviews.length - 1);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(target);
    } else {
      _controller.animateToPage(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 304 + (MediaQuery.textScalerOf(context).scale(18) - 18) * 8,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
            },
          ),
          child: PageView.builder(
            key: const ValueKey('testimonial-carousel'),
            controller: _controller,
            padEnds: false,
            itemCount: _reviews.length,
            onPageChanged: (value) => setState(() => _active = value),
            itemBuilder: (_, index) => AnimatedScale(
              scale: index == _active ? 1 : .97,
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 250,
              ),
              child: _TestimonialCard(review: _reviews[index]),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.showArrows)
              _TestimonialArrow(
                onPressed: _active == 0 ? null : () => _goTo(_active - 1),
                icon: Icons.chevron_left,
                label: 'Previous testimonial',
              ),
            ...List.generate(
              _reviews.length,
              (index) => Semantics(
                button: true,
                selected: index == _active,
                label: 'Show testimonial ${index + 1} of ${_reviews.length}',
                child: Tooltip(
                  message: 'Show testimonial ${index + 1}',
                  child: InkResponse(
                    key: ValueKey('testimonial-page-$index'),
                    onTap: () => _goTo(index),
                    radius: 24,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: AnimatedContainer(
                          duration: Duration(
                            milliseconds:
                                MediaQuery.disableAnimationsOf(context)
                                ? 0
                                : 200,
                          ),
                          width: index == _active ? 20 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: index == _active
                                ? AppColors.champagne
                                : ProductCardStyle.rimGold.withValues(
                                    alpha: .32,
                                  ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.showArrows)
              _TestimonialArrow(
                onPressed: _active == _reviews.length - 1
                    ? null
                    : () => _goTo(_active + 1),
                icon: Icons.chevron_right,
                label: 'Next testimonial',
              ),
          ],
        ),
      ),
    ],
  );
}

class _TestimonialCard extends StatelessWidget {
  const _TestimonialCard({required this.review});
  final _ReviewData review;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label:
        '${review.name}, ${review.city}. Five out of five stars. ${review.quote}',
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: DecoratedBox(
          decoration: ProductCardStyle.decorationFor(quiet: true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                TestimonialAvatar(asset: review.avatar),
                const SizedBox(height: 12),
                const StarRatingRow(),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: Text(
                      '“${review.quote}”',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: const Color(0xFFFFF5E6),
                            fontSize: 18,
                            height: 1.28,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 1,
                  width: 40,
                  color: AppColors.champagne.withValues(alpha: .35),
                ),
                const SizedBox(height: 8),
                Text(
                  review.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  review.city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ProductCardStyle.secondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class TestimonialAvatar extends StatelessWidget {
  const TestimonialAvatar({super.key, this.asset, this.image, this.size = 68});
  final String? asset;
  final Widget? image;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.champagne, width: 1.5),
    ),
    child: ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child:
            image ??
            Image.asset(
              'assets/runtime/testimonials/$asset',
              width: size,
              height: size,
              cacheWidth: 136,
              fit: BoxFit.cover,
            ),
      ),
    ),
  );
}

class StarRatingRow extends StatelessWidget {
  const StarRatingRow({super.key, this.rating = 5});
  final int rating;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      rating.clamp(1, 5),
      (_) => const Icon(Icons.star_rounded, color: Color(0xFFFFB51F), size: 22),
    ),
  );
}

class _TestimonialArrow extends StatelessWidget {
  const _TestimonialArrow({
    required this.onPressed,
    required this.icon,
    required this.label,
  });
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => IconButton.outlined(
    onPressed: onPressed,
    tooltip: label,
    color: AppColors.champagne,
    icon: Icon(icon),
  );
}

class _ReviewData {
  const _ReviewData(this.avatar, this.name, this.city, this.quote);
  final String avatar;
  final String name;
  final String city;
  final String quote;
}
