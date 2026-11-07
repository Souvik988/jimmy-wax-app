import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/experience.dart';
import '../theme/app_spacing.dart';
import '../theme/experience_theme.dart';
import '../theme/product_card_style.dart';
import 'shopping_feedback.dart';
import 'gold_button.dart';
import 'app_motion.dart';

/// One product card for every grid and carousel.
///
/// Warm espresso product photography and bronze content are deliberately
/// distinct from the app's ribbon-blue canvas. Card size follows the text scale
/// so the paired columns stay aligned and actions remain comfortably tappable.
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.product,
    required this.cart,
    required this.onOpen,
    required this.onAdd,
    this.favorites,
    this.onToggleFavorite,
    this.addKey,
  });

  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>>? favorites;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  final VoidCallback? onToggleFavorite;
  final Key? addKey;

  static const _pad = 8.0;
  // A compact editorial silhouette leaves the catalogue feeling composed,
  // without cropping away the product photography.
  static const imageAspectRatio = 1.22;
  static double actionHeight(BuildContext context) =>
      GoldButton.minimumHeight(context, compact: true);

  /// Height of everything under the image, honouring the user's text scale.
  static double bodyHeight(BuildContext context) {
    double line(double size, double height) =>
        MediaQuery.textScalerOf(context).scale(size) * height;
    final title = ProductCardStyle.titleFor(context);
    final subtitle = ProductCardStyle.subtitleFor(context);
    final priceStyle = ProductCardStyle.priceFor(context);
    final enlarged = line(title.fontSize!, 1) > 20;
    final name =
        line(title.fontSize!, title.height ?? 1.18) * (enlarged ? 2 : 1);
    final detail = line(subtitle.fontSize!, subtitle.height ?? 1.25);
    final rating = line(13, 1.15);
    final price = line(priceStyle.fontSize!, priceStyle.height ?? 1.15);
    return _pad +
        10 +
        name +
        4 + // Android font metrics need two pixels beyond the visual baseline.
        detail +
        4 +
        rating +
        4 +
        1 + // quiet gold rule between the description and value
        4 +
        price +
        4 +
        actionHeight(context) +
        _pad +
        10; // Font metrics round each line separately on Android and in tests.
  }

  /// Full card height for a card [width] wide.
  static double extentFor(BuildContext context, double width) =>
      width / imageAspectRatio + bodyHeight(context) + 4;

  @override
  Widget build(BuildContext context) {
    final tokens = ExperienceThemeTokens.of(context);
    final cardRadius = tokens.radius('card', fallback: 24);
    final cardBackground = ProductCardStyle.backgroundFor(context);
    final cardEdge = ProductCardStyle.edgeFor(context);
    final titleStyle = ProductCardStyle.titleFor(context);
    final subtitleStyle = ProductCardStyle.subtitleFor(context);
    final rating = product.cardRating;
    final discount = product.mrp > product.price;
    final favoritesListenable = favorites;
    final favoriteToggle = onToggleFavorite;
    final percentOff = product.price.percentOff(product.mrp);
    // At very large accessibility text, preserve the price and add action;
    // the aggregate rating remains available in product details.
    final showRating =
        rating != null && MediaQuery.textScalerOf(context).scale(13) <= 20;
    return Semantics(
      key: ValueKey('product-tile-${product.id}'),
      container: true,
      label: product.name,
      child: ScrollReveal(
        child: PressFeedback(
          child: DecoratedBox(
            decoration: ProductCardStyle.decorationForContext(context),
            child: Padding(
              // Keep the metallic rim above the photograph at every edge.
              padding: const EdgeInsets.all(1.2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  (cardRadius - 1.2).clamp(0, 999),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onOpen,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final imageHeight =
                            constraints.maxWidth / imageAspectRatio;
                        return Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: imageHeight + 26,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(color: cardBackground),
                                  experienceImage(
                                    product.asset,
                                    fit: BoxFit.cover,
                                    cacheWidth: 640,
                                    excludeFromSemantics: true,
                                  ),
                                  // The warm shade joins the photo to the bronze body.
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0x00000000),
                                          Color(0x18000000),
                                          Color(0x66401F0E),
                                        ],
                                        stops: [0, .67, 1],
                                      ),
                                    ),
                                  ),
                                  if (favoritesListenable != null &&
                                      favoriteToggle != null)
                                    Positioned(
                                      top: AppSpacing.xxs,
                                      right: AppSpacing.xxs,
                                      child:
                                          ValueListenableBuilder<Set<String>>(
                                            valueListenable:
                                                favoritesListenable,
                                            builder: (_, saved, _) =>
                                                WishlistButton(
                                                  selected: saved.contains(
                                                    product.name,
                                                  ),
                                                  productName: product.name,
                                                  onPressed: favoriteToggle,
                                                  style: IconButton.styleFrom(
                                                    backgroundColor:
                                                        Colors.transparent,
                                                    minimumSize: const Size(
                                                      48,
                                                      48,
                                                    ),
                                                    padding: EdgeInsets.zero,
                                                  ),
                                                  iconSize: 20,
                                                  discBackground: const Color(
                                                    0xD221130B,
                                                  ),
                                                ),
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: imageHeight,
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                decoration:
                                    ProductCardStyle.decorationForContext(
                                      context,
                                      radius: BorderRadius.vertical(
                                        top: Radius.circular(cardRadius * 1.15),
                                      ),
                                    ).copyWith(boxShadow: const []),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    _pad,
                                    _pad + 10,
                                    _pad,
                                    _pad,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Brief catalog labels are a deliberate part of
                                      // the reference proportions. Canonical names stay
                                      // available to product details and assistive tech.
                                      Builder(
                                        builder: (context) {
                                          final titleLines =
                                              MediaQuery.textScalerOf(
                                                    context,
                                                  ).scale(
                                                    titleStyle.fontSize!,
                                                  ) >
                                                  20
                                              ? 2
                                              : 1;
                                          return SizedBox(
                                            height:
                                                MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(
                                                      titleStyle.fontSize!,
                                                    ) *
                                                    (titleStyle.height ??
                                                        1.18) *
                                                    titleLines +
                                                4 +
                                                MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(
                                                      subtitleStyle.fontSize!,
                                                    ) *
                                                    (subtitleStyle.height ??
                                                        1.25),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                if (titleLines == 1)
                                                  SizedBox(
                                                    width: double.infinity,
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Text(
                                                        product.cardTitle,
                                                        style: titleStyle,
                                                      ),
                                                    ),
                                                  )
                                                else
                                                  Text(
                                                    product.cardTitle,
                                                    maxLines: titleLines,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: titleStyle,
                                                  ),
                                                const SizedBox(height: 2),
                                                SizedBox(
                                                  width: double.infinity,
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: Text(
                                                      product.cardSubtitle,
                                                      style: subtitleStyle,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 4),
                                      SizedBox(
                                        height:
                                            MediaQuery.textScalerOf(
                                              context,
                                            ).scale(13) *
                                            1.15,
                                        child: !showRating
                                            ? const SizedBox.shrink()
                                            : _RatingRow(
                                                rating: rating,
                                                reviews:
                                                    product.cardReviewCount,
                                              ),
                                      ),
                                      const SizedBox(height: 4),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 1,
                                        child: ColoredBox(
                                          color: cardEdge.withValues(
                                            alpha: .25,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      _ProductPriceBlock(
                                        price: product.price.toString(),
                                        mrp: product.mrp.toString(),
                                        discount: discount,
                                        percentOff: percentOff,
                                      ),
                                      const SizedBox(height: 4),
                                      SizedBox(
                                        height: actionHeight(context),
                                        child: CartAddButton(
                                          key: addKey,
                                          product: product,
                                          cart: cart,
                                          expand: true,
                                          onAdd: onAdd,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Only surface a pack-size token that is present in the catalog subtitle.
  /// This avoids treating decorative image text as product data.
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.rating, required this.reviews});

  final double rating;
  final int? reviews;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        '★★★★★',
        maxLines: 1,
        style: TextStyle(
          color: ExperienceThemeTokens.of(
            context,
          ).role('accent.primary', fallback: ProductCardStyle.lightGold),
          fontSize: 13,
          height: 1.1,
          letterSpacing: 1.1,
          shadows: [
            Shadow(
              color: ProductCardStyle.rimGold.withValues(alpha: .32),
              blurRadius: 5,
            ),
          ],
        ),
      ),
      const SizedBox(width: 7),
      Flexible(
        child: Text(
          reviews == null
              ? rating.toStringAsFixed(1)
              : '${rating.toStringAsFixed(1)} ($reviews)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ProductCardStyle.subtitleFor(
            context,
          ).copyWith(fontSize: 12, height: 1.1),
        ),
      ),
    ],
  );
}

class _ProductPriceBlock extends StatelessWidget {
  const _ProductPriceBlock({
    required this.price,
    required this.mrp,
    required this.discount,
    required this.percentOff,
  });

  final String price;
  final String mrp;
  final bool discount;
  final int percentOff;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final priceStyle = ProductCardStyle.priceFor(context);
      final offer = discount && percentOff > 0
          ? _DiscountChip(percentOff: percentOff)
          : null;
      return SizedBox(
        height:
            MediaQuery.textScalerOf(context).scale(priceStyle.fontSize!) *
            (priceStyle.height ?? 1.15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (discount) ...[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    mrp,
                    style: ProductCardStyle.oldPriceFor(context),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(price, style: priceStyle),
              ),
            ),
            if (offer != null) ...[
              const SizedBox(width: 6),
              SizedBox(
                width: constraints.maxWidth * .36,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: offer,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _DiscountChip extends StatelessWidget {
  const _DiscountChip({required this.percentOff});

  final int percentOff;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: ProductCardStyle.backgroundFor(context).withValues(alpha: .62),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(
        color: ProductCardStyle.edgeFor(context).withValues(alpha: .82),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        '$percentOff% OFF',
        maxLines: 1,
        style: TextStyle(
          color: ExperienceThemeTokens.of(context).hasRole('accent.primary')
              ? accessibleExperienceColor(
                  ExperienceThemeTokens.of(context).role('accent.primary'),
                  ProductCardStyle.backgroundFor(context),
                )
              : ProductCardStyle.lightGold,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    ),
  );
}
