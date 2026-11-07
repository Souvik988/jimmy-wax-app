import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../core/ui/gold_button.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data/catalog.dart';
import '../../core/data/reviews.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/product_tile.dart';

class ProductMetaChip extends StatelessWidget {
  const ProductMetaChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: ProductCardStyle.espresso,
      borderRadius: AppRadius.pill,
      border: Border.all(color: ProductCardStyle.rimGold.withValues(alpha: .7)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.champagne),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class ProductBulletSection extends StatelessWidget {
  const ProductBulletSection({
    super.key,
    required this.title,
    required this.items,
  });

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(item)),
              ],
            ),
          ),
      ],
    ),
  );
}

class ProductInformationCard extends StatelessWidget {
  const ProductInformationCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: ProductCardStyle.decorationFor(
      radius: AppRadius.large,
      quiet: true,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product information',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _ProductInfoRow(label: 'Collection', value: product.category),
        _ProductInfoRow(label: 'Details', value: product.subtitle),
        _ProductInfoRow(label: 'Current price', value: '${product.price}'),
        _ProductInfoRow(label: 'MRP', value: '${product.mrp}', last: true),
      ],
    ),
  );
}

class DeliveryEstimateCard extends StatelessWidget {
  const DeliveryEstimateCard({super.key, this.estimate});
  final String? estimate;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: ProductCardStyle.decorationFor(
      radius: AppRadius.standard,
      quiet: true,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.local_shipping_outlined, color: AppColors.champagne),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Delivery estimate',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 4),
              Text(
                estimate ?? 'Delivery estimate is not available yet.',
                style: const TextStyle(
                  color: ProductCardStyle.secondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProductInfoRow extends StatelessWidget {
  const _ProductInfoRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: last
          ? null
          : Border(
              bottom: BorderSide(color: AppColors.cream.withValues(alpha: .08)),
            ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class ProductReviewSummary extends StatelessWidget {
  const ProductReviewSummary({
    super.key,
    required this.product,
    required this.reviewStore,
    required this.onTap,
  });

  final Product product;
  final ProductReviewStore reviewStore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reviewStore,
    builder: (context, _) {
      final reviews = reviewStore
          .forProduct(product.name)
          .where((review) => !review.pendingModeration)
          .toList();
      final rating = reviews.isNotEmpty
          ? reviews.fold<double>(0, (sum, review) => sum + review.rating) /
                reviews.length
          : product.rating;
      final count = reviews.isNotEmpty ? reviews.length : product.reviews ?? 0;
      return InkWell(
        key: const ValueKey('product-review-summary'),
        onTap: onTap,
        borderRadius: AppRadius.small,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rating == null)
                const Icon(
                  Icons.star_outline_rounded,
                  size: 18,
                  color: AppColors.gold,
                )
              else
                const Icon(Icons.star_rounded, size: 18, color: AppColors.gold),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  rating == null
                      ? 'No reviews yet'
                      : '${rating.toStringAsFixed(1)} · $count ${count == 1 ? 'review' : 'reviews'}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.gold),
            ],
          ),
        ),
      );
    },
  );
}

class ProductReviewPreview extends StatelessWidget {
  const ProductReviewPreview({
    super.key,
    required this.product,
    required this.reviewStore,
    required this.onOpen,
  });

  final Product product;
  final ProductReviewStore reviewStore;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reviewStore,
    builder: (context, _) {
      final reviews = reviewStore.forProduct(product.name);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Customer reviews',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: onOpen,
                child: Text(reviews.isEmpty ? 'Write one' : 'See all'),
              ),
            ],
          ),
          if (reviews.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: ProductCardStyle.decorationFor(
                radius: AppRadius.standard,
                quiet: true,
              ),
              child: const Row(
                children: [
                  Icon(Icons.rate_review_outlined, color: AppColors.gold),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No reviews yet. Share the first experience with this product.',
                      style: TextStyle(color: ProductCardStyle.secondary),
                    ),
                  ),
                ],
              ),
            )
          else
            ProductReviewCard(review: reviews.first),
        ],
      );
    },
  );
}

class ProductReviewsScreen extends StatelessWidget {
  const ProductReviewsScreen({
    super.key,
    required this.product,
    required this.reviewStore,
    this.canSubmitReview = true,
    this.requireSignIn,
  });

  final Product product;
  final ProductReviewStore reviewStore;
  final bool canSubmitReview;
  final VoidCallback? requireSignIn;

  Future<void> _writeReview(BuildContext context) async {
    if (!canSubmitReview) {
      requireSignIn?.call();
      return;
    }
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WriteProductReviewScreen(
          product: product,
          reviewStore: reviewStore,
        ),
      ),
    );
    if (context.mounted && submitted == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you for sharing your review')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Customer reviews'),
      backgroundColor: AppColors.espresso,
    ),
    body: AnimatedBuilder(
      animation: reviewStore,
      builder: (context, _) {
        final reviews = reviewStore.forProduct(product.name);
        final approvedReviews = reviews
            .where((review) => !review.pendingModeration)
            .toList();
        final average = approvedReviews.isEmpty
            ? null
            : approvedReviews.fold<double>(
                    0,
                    (sum, review) => sum + review.rating,
                  ) /
                  approvedReviews.length;
        final histogram = List<int>.filled(5, 0);
        for (final review in approvedReviews) {
          histogram[review.rating - 1]++;
        }
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: ProductCardStyle.decorationFor(
                radius: AppRadius.large,
                quiet: true,
              ),
              child: Row(
                children: [
                  Column(
                    children: [
                      Text(
                        average?.toStringAsFixed(1) ?? '—',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: AppColors.champagne),
                      ),
                      _ReviewStars(rating: average?.round() ?? 0),
                      const SizedBox(height: 4),
                      Text(
                        '${approvedReviews.length} ${approvedReviews.length == 1 ? 'review' : 'reviews'}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      children: [
                        for (var rating = 5; rating >= 1; rating--)
                          _RatingHistogramRow(
                            rating: rating,
                            count: histogram[rating - 1],
                            total: reviews.length,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (approvedReviews.isEmpty && reviews.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: ProductCardStyle.decorationFor(
                  radius: AppRadius.large,
                  quiet: true,
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 38,
                      color: AppColors.gold,
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Text(
                      'No reviews yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Be the first to share an honest experience with this product.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, height: 1.4),
                    ),
                  ],
                ),
              )
            else ...[
              for (final review in reviews) ProductReviewCard(review: review),
            ],
            const SizedBox(height: 90),
          ],
        );
      },
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            key: const ValueKey('write-product-review'),
            onPressed: () => _writeReview(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Write a review'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.espresso,
            ),
          ),
        ),
      ),
    ),
  );
}

class WriteProductReviewScreen extends StatefulWidget {
  const WriteProductReviewScreen({
    super.key,
    required this.product,
    required this.reviewStore,
  });

  final Product product;
  final ProductReviewStore reviewStore;

  @override
  State<WriteProductReviewScreen> createState() =>
      _WriteProductReviewScreenState();
}

class _WriteProductReviewScreenState extends State<WriteProductReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  int _rating = 0;
  Uint8List? _photoBytes;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        imageQuality: 82,
      );
      if (!mounted || photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose a photo under 5 MB')),
        );
        return;
      }
      setState(() => _photoBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo selection is unavailable')),
      );
    }
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a star rating first')),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await widget.reviewStore.submit(
        widget.product.id,
        widget.product.name,
        ProductReview(
          rating: _rating,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          author: 'You',
          createdAt: DateTime.now(),
          photoBytes: _photoBytes,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Write a review'),
      backgroundColor: AppColors.espresso,
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            widget.product.name,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your honest feedback helps other customers.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Your rating',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var value = 1; value <= 5; value++)
                IconButton(
                  key: ValueKey('review-star-$value'),
                  tooltip: '$value ${value == 1 ? 'star' : 'stars'}',
                  onPressed: () => setState(() => _rating = value),
                  icon: Icon(
                    value <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: AppColors.gold,
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const ValueKey('review-title'),
            controller: _titleController,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Review title',
              hintText: 'Sum up your experience',
              filled: true,
            ),
            validator: (value) => (value?.trim().isNotEmpty ?? false)
                ? null
                : 'Add a short title',
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            key: const ValueKey('review-description'),
            controller: _bodyController,
            minLines: 4,
            maxLines: 7,
            maxLength: 1200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Your review',
              hintText: 'What should another customer know?',
              alignLabelWithHint: true,
              filled: true,
            ),
            validator: (value) => (value?.trim().length ?? 0) >= 12
                ? null
                : 'Write at least 12 characters',
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const ValueKey('review-add-photo'),
            onPressed: _choosePhoto,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(_photoBytes == null ? 'Add a photo' : 'Change photo'),
          ),
          if (_photoBytes case final photo?) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.standard,
              child: Image.memory(
                photo,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: 'Photo attached to your review',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _photoBytes = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove photo'),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Reviews are kept in this preview session; a store review service is not connected.',
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('review-submit'),
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.espresso,
              ),
              child: Text(_saving ? 'Submitting…' : 'Submit review'),
            ),
          ),
        ],
      ),
    ),
  );
}

class ProductReviewCard extends StatelessWidget {
  const ProductReviewCard({super.key, required this.review});
  final ProductReview review;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: ProductCardStyle.decorationFor(
      radius: AppRadius.standard,
      quiet: true,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.author,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _ReviewStars(rating: review.rating),
        const SizedBox(height: 8),
        Text(review.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        if (review.pendingModeration) ...[
          const SizedBox(height: 4),
          const Text(
            'Pending moderation · only you can see this review for now',
            style: TextStyle(color: AppColors.champagne, fontSize: 12),
          ),
        ],
        const SizedBox(height: 4),
        Text(review.body, style: const TextStyle(height: 1.45)),
        if (review.photoBytes case final photo?) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: AppRadius.small,
            child: Image.memory(
              photo,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              semanticLabel: 'Customer review photo',
            ),
          ),
        ],
        if (review.photoBytes == null && review.photoUrl != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: AppRadius.small,
            child: Image.network(
              review.photoUrl!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              semanticLabel: 'Customer review photo',
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ReviewStars extends StatelessWidget {
  const _ReviewStars({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var value = 1; value <= 5; value++)
        Icon(
          value <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 17,
          color: AppColors.gold,
        ),
    ],
  );
}

class _RatingHistogramRow extends StatelessWidget {
  const _RatingHistogramRow({
    required this.rating,
    required this.count,
    required this.total,
  });

  final int rating;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        SizedBox(width: 12, child: Text('$rating')),
        const SizedBox(width: 8),
        const Icon(Icons.star_rounded, size: 13, color: AppColors.gold),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadius.pill,
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : count / total,
              minHeight: 6,
              backgroundColor: ProductCardStyle.espresso,
              color: AppColors.gold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 16, child: Text('$count', textAlign: TextAlign.end)),
      ],
    ),
  );
}

class RelatedProductsSection extends StatelessWidget {
  const RelatedProductsSection({
    super.key,
    required this.products,
    required this.cart,
    this.favorites,
    required this.onOpen,
    required this.onAdd,
    this.onToggleFavorite,
  });

  final List<Product> products;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>>? favorites;
  final ValueChanged<Product> onOpen;
  final ValueChanged<Product> onAdd;
  final ValueChanged<Product>? onToggleFavorite;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Related products', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      Builder(
        builder: (context) {
          final cardWidth = MediaQuery.textScalerOf(context).scale(16) > 24
              ? 240.0
              : 190.0;
          return SizedBox(
            height: ProductTile.extentFor(context, cardWidth),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) => SizedBox(
                width: cardWidth,
                child: ProductTile(
                  product: products[index],
                  cart: cart,
                  favorites: favorites,
                  onOpen: () => onOpen(products[index]),
                  onAdd: () => onAdd(products[index]),
                  onToggleFavorite: onToggleFavorite == null
                      ? null
                      : () => onToggleFavorite!(products[index]),
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}

class FrequentlyBoughtTogetherSection extends StatefulWidget {
  const FrequentlyBoughtTogetherSection({
    super.key,
    required this.product,
    required this.suggestions,
    required this.cart,
  });

  final Product product;
  final List<Product> suggestions;
  final ValueNotifier<List<Product>> cart;

  @override
  State<FrequentlyBoughtTogetherSection> createState() =>
      _FrequentlyBoughtTogetherSectionState();
}

class _FrequentlyBoughtTogetherSectionState
    extends State<FrequentlyBoughtTogetherSection> {
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    final selectedProducts = widget.suggestions
        .where((product) => _selected.contains(product.name))
        .toList();
    final total =
        widget.product.price +
        Money.sum(selectedProducts.map((product) => product.price));
    return Container(
      key: const ValueKey('frequently-bought-together'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ProductCardStyle.decorationFor(
        radius: AppRadius.large,
        quiet: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Frequently bought together',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'Thoughtful companions for a complete care ritual.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PairingProductRow(product: widget.product, isCurrent: true),
          for (final product in widget.suggestions)
            _PairingProductRow(
              product: product,
              selected: _selected.contains(product.name),
              onChanged: (selected) => setState(() {
                selected
                    ? _selected.add(product.name)
                    : _selected.remove(product.name);
              }),
            ),
          const Divider(color: AppColors.softSurface),
          Row(
            children: [
              const Expanded(child: Text('Selected total')),
              Text(
                '$total',
                style: const TextStyle(
                  color: AppColors.champagne,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: GoldButton(
              key: const ValueKey('add-product-pairing'),
              expand: true,
              outline: true,
              shine: true,
              onTap: selectedProducts.isEmpty
                  ? null
                  : () {
                      final pairing = [widget.product, ...selectedProducts];
                      for (final product in pairing) {
                        final inCart = widget.cart.value
                            .where(
                              (item) =>
                                  item.id == product.id &&
                                  item.variantId == product.variantId,
                            )
                            .length;
                        if (!product.isAvailable ||
                            inCart + 1 > product.stockQuantity) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${product.name} has reached its available quantity.',
                              ),
                            ),
                          );
                          return;
                        }
                      }
                      widget.cart.value = [...widget.cart.value, ...pairing];
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Selected care pairing added to cart'),
                        ),
                      );
                    },
              label: 'Add selected items together',
            ),
          ),
        ],
      ),
    );
  }
}

class _PairingProductRow extends StatelessWidget {
  const _PairingProductRow({
    required this.product,
    this.isCurrent = false,
    this.selected = false,
    this.onChanged,
  });

  final Product product;
  final bool isCurrent;
  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ClipRRect(
        borderRadius: AppRadius.small,
        child: Image.asset(
          product.asset,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          semanticLabel: product.name,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              '${product.price}',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
      if (!isCurrent)
        Checkbox(
          value: selected,
          onChanged: onChanged == null
              ? null
              : (value) => onChanged!(value ?? false),
          activeColor: AppColors.gold,
        ),
    ],
  );
}
