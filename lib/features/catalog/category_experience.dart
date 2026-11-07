import 'package:flutter/material.dart';

import '../../core/data/catalog.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/theme/app_type.dart';
import '../../core/ui/app_motion.dart';
import '../../core/ui/artwork_photo.dart';
import '../../core/ui/gold_button.dart';
import '../../core/ui/product_tile.dart';
import '../../core/ui/premium_filter_sort_pill.dart';
import '../experience/experience_scope.dart';

/// The catalog remains backed by [Product] data. Artwork helps people browse,
/// while category counts, pricing, availability and interactions stay native.
class CategoryExperienceScreen extends StatefulWidget {
  const CategoryExperienceScreen({
    super.key,
    required this.products,
    required this.cart,
    required this.favorites,
    required this.onProductSelected,
    required this.onAddToCart,
    required this.onToggleFavorite,
    this.beforeNative,
    this.afterNative,
    this.initialCategoryId,
  });

  final List<Product> products;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final void Function(BuildContext context, Product product) onProductSelected;
  final void Function(BuildContext context, Product product) onAddToCart;
  final void Function(BuildContext context, Product product) onToggleFavorite;
  final Widget? beforeNative;
  final Widget? afterNative;
  final String? initialCategoryId;

  @override
  State<CategoryExperienceScreen> createState() =>
      _CategoryExperienceScreenState();
}

class _CategoryExperienceScreenState extends State<CategoryExperienceScreen>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    final id = widget.initialCategoryId;
    const aliases = {
      'leather-polish': 'polish',
      'kits': 'cleaning-kit',
      'accessories': 'brush-tools',
      'gift-pack': 'gift-packs',
    };
    if (id != null) {
      final normalized = aliases[id] ?? id;
      _selected =
          _categories.where((c) => c.id == normalized).firstOrNull ??
          CategoryDefinition(
            id: id,
            label: id.replaceAll('-', ' '),
            matchingTerms: [id, id.replaceAll('-', ' ')],
            image: _all.image,
          );
    }
  }

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  void _refresh(VoidCallback change) {
    setState(change);
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = 1;
    } else {
      _reveal.forward(from: .45);
    }
  }

  static const _all = CategoryDefinition.all();
  static const _categories = <CategoryDefinition>[
    CategoryDefinition(
      id: 'polish',
      label: 'Leather Polish',
      image:
          'assets/runtime/category_experience/category_leather_polish_v01.webp',
      photoRegion: Rect.fromLTWH(60, 160, 1002, 835),
      matchingTerms: ['polish', 'leather polish'],
      tagline: 'Premium shine for a lasting impression.',
    ),
    CategoryDefinition(
      id: 'cleaning-kit',
      label: 'Cleaning Kit',
      image:
          'assets/runtime/category_experience/category_cleaning_kit_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 815),
      matchingTerms: ['kit', 'cleaning kit', 'care kit'],
    ),
    CategoryDefinition(
      id: 'brush-tools',
      label: 'Brush & Tools',
      image: 'assets/runtime/category_experience/category_brush_tools_v01.webp',
      photoRegion: Rect.fromLTWH(60, 160, 1002, 820),
      matchingTerms: ['accessories', 'brush', 'tools'],
    ),
    CategoryDefinition(
      id: 'sponges',
      label: 'Sponges',
      image: 'assets/runtime/category_experience/category_sponges_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 820),
      matchingTerms: ['sponge', 'sponges'],
    ),
    CategoryDefinition(
      id: 'gift-packs',
      label: 'Gift Packs',
      image: 'assets/runtime/category_experience/category_gift_packs_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 870),
      matchingTerms: ['gift pack', 'gift packs', 'gift'],
    ),
    CategoryDefinition(
      id: 'travel-care',
      label: 'Travel Care',
      image: 'assets/runtime/category_experience/category_travel_care_v01.webp',
      photoRegion: Rect.fromLTWH(60, 160, 1002, 810),
      matchingTerms: ['travel', 'travel care'],
    ),
  ];

  CategoryDefinition _selected = _all;
  String _query = '';
  CatalogSort _sort = CatalogSort.recommended;
  CatalogFilter _filter = const CatalogFilter();
  final _catalogAnchor = GlobalKey();

  List<Product> get _visibleProducts {
    final normalizedQuery = _query.trim().toLowerCase();
    final result = widget.products.where((product) {
      final searchable =
          '${product.name} ${product.subtitle} ${product.category}'
              .toLowerCase();
      final meetsCategory = _selected.isAll || _selected.matches(product);
      final meetsQuery =
          normalizedQuery.isEmpty || searchable.contains(normalizedQuery);
      final meetsAvailability = !_filter.availableOnly || product.isAvailable;
      final meetsPrice =
          (_filter.minPricePaise == null ||
              product.price.minorUnits >= _filter.minPricePaise!) &&
          (_filter.maxPricePaise == null ||
              product.price.minorUnits <= _filter.maxPricePaise!);
      return meetsCategory && meetsQuery && meetsAvailability && meetsPrice;
    }).toList();
    switch (_sort) {
      case CatalogSort.priceLow:
        result.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSort.priceHigh:
        result.sort((a, b) => b.price.compareTo(a.price));
      case CatalogSort.topRated:
        result.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      case CatalogSort.recommended:
        break;
    }
    return result;
  }

  void _select(CategoryDefinition category) =>
      _refresh(() => _selected = category);

  void _showCatalog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final anchor = _catalogAnchor.currentContext;
      if (anchor == null) return;
      Scrollable.ensureVisible(
        anchor,
        duration: AppMotion.duration(context, milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _browse(CategoryDefinition category) {
    _select(category);
    _showCatalog();
  }

  void _resetToAll() {
    _refresh(() {
      _selected = _all;
      _query = '';
      _filter = const CatalogFilter();
      _sort = CatalogSort.recommended;
    });
    _showCatalog();
  }

  Future<void> _showFilter() async {
    if (widget.products.isEmpty) return;
    final selection = await showModalBottomSheet<CatalogFilter>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          child: CatalogFilterSheet(
            products: widget.products,
            initialFilter: _filter,
          ),
        ),
      ),
    );
    if (mounted && selection != null) _refresh(() => _filter = selection);
  }

  Future<void> _showSort() async {
    final selection = await showModalBottomSheet<CatalogSort>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(child: CatalogSortSheet(selected: _sort)),
      ),
    );
    if (mounted && selection != null) _refresh(() => _sort = selection);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleProducts;
    final categoryCount = _selected.isAll
        ? widget.products.length
        : widget.products.where(_selected.matches).length;
    final hasSearch = _query.trim().isNotEmpty;
    final width = MediaQuery.sizeOf(context).width;
    final minimumCardWidth = MediaQuery.textScalerOf(context).scale(16) > 24
        ? 240.0
        : 150.0;
    final columns =
        ((width - AppSpacing.md * 2 + AppSpacing.sm) /
                (minimumCardWidth + AppSpacing.sm))
            .floor()
            .clamp(
              1,
              width >= 1000
                  ? 4
                  : width >= 700
                  ? 3
                  : 2,
            );
    final cardWidth =
        (width - AppSpacing.md * 2 - AppSpacing.sm * (columns - 1)) / columns;
    // Derived from the tile's own content (image + info block), not a constant.
    final cardHeight = ProductTile.extentFor(context, cardWidth);
    return SafeArea(
      child: CustomScrollView(
        key: const PageStorageKey('category-experience-scroll'),
        slivers: [
          if (widget.beforeNative != null)
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(child: widget.beforeNative),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Categories',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverToBoxAdapter(
              child: CategoryBrowseHeader(
                image:
                    'assets/runtime/category_experience/category_hero_browse_v01.webp',
                value: _query,
                onChanged: (value) => setState(() => _query = value),
                onClear: () => setState(() => _query = ''),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: CategorySelector(
              key: _catalogAnchor,
              categories: [_all, ..._categories],
              selected: _selected,
              onSelected: _select,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: CatalogToolbar(
                count: visible.length,
                label: _selected.isAll ? 'All products' : _selected.label,
                filterActive: _filter.isActive,
                sort: _sort,
                onFilter: _showFilter,
                onSort: _showSort,
              ),
            ),
          ),
          if (visible.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
              sliver: SliverToBoxAdapter(
                child: CatalogEmptyState(
                  searchEmpty: hasSearch,
                  onReset: _resetToAll,
                  onClearSearch: () => setState(() => _query = ''),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              sliver: SliverFadeTransition(
                opacity: _reveal,
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => CategoryProductCard(
                      product: visible[index],
                      cart: widget.cart,
                      favorites: widget.favorites,
                      onOpen: widget.onProductSelected,
                      onAdd: widget.onAddToCart,
                      onToggleFavorite: widget.onToggleFavorite,
                    ),
                    childCount: visible.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisExtent: cardHeight,
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: CategoryPromoBanner(onTap: _resetToAll),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Shop by care need',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate((context, index) {
                final category = _categories[index];
                return CategoryDiscoveryTile(
                  category: category,
                  count: widget.products.where(category.matches).length,
                  selected: _selected == category,
                  onTap: () => _browse(category),
                );
              }, childCount: _categories.length),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisExtent: CategoryDiscoveryTile.extentFor(
                  context,
                  cardWidth,
                ),
              ),
            ),
          ),
          if (categoryCount == 0 && visible.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox.shrink()),
          if (widget.afterNative != null)
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(child: widget.afterNative),
            ),
        ],
      ),
    );
  }
}

class CategoryDefinition {
  const CategoryDefinition({
    required this.id,
    required this.label,
    required this.image,
    required this.matchingTerms,
    this.tagline,
    this.photoRegion,
  });

  const CategoryDefinition.all()
    : id = 'all',
      label = 'All',
      image = '',
      photoRegion = null,
      matchingTerms = const [],
      tagline = null;

  final String id;
  final String label;
  final String image;

  /// Photograph region in the original 1122×1402 poster, excluding its UI frame.
  final Rect? photoRegion;
  final List<String> matchingTerms;
  final String? tagline;
  bool get isAll => id == 'all';

  bool matches(Product product) {
    final category = product.category.toLowerCase();
    final details = '${product.name} ${product.subtitle}'.toLowerCase();
    // Catalog category is authoritative. Product names can mention another
    // category (for example a kit containing polish).
    final source = category.trim().isEmpty ? details : category;
    return matchingTerms.any((term) => source.contains(term));
  }
}

class CatalogFilter {
  const CatalogFilter({
    this.availableOnly = false,
    this.minPricePaise,
    this.maxPricePaise,
  });
  final bool availableOnly;
  final int? minPricePaise;
  final int? maxPricePaise;
  bool get isActive =>
      availableOnly || minPricePaise != null || maxPricePaise != null;
}

enum CatalogSort { recommended, priceLow, priceHigh, topRated }

extension CatalogSortLabel on CatalogSort {
  String get label => switch (this) {
    CatalogSort.recommended => 'Recommended',
    CatalogSort.priceLow => 'Price: Low to High',
    CatalogSort.priceHigh => 'Price: High to Low',
    CatalogSort.topRated => 'Top Rated',
  };
}

/// One composed entry: the complete mascot artwork with the search tucked into
/// its lower edge. Text and search remain native and respond to system scaling.
class CategoryBrowseHeader extends StatelessWidget {
  const CategoryBrowseHeader({
    super.key,
    required this.image,
    required this.value,
    required this.onChanged,
    required this.onClear,
  });
  final String image;
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ScrollReveal(child: CategoryHero(image: image)),
      Transform.translate(
        offset: const Offset(0, -AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.standard,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: CatalogSearchField(
              value: value,
              onChanged: onChanged,
              onClear: onClear,
            ),
          ),
        ),
      ),
    ],
  );
}

class CategoryHero extends StatelessWidget {
  const CategoryHero({super.key, required this.image});
  final String image;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadius.hero,
    child: AspectRatio(
      aspectRatio: 1122 / 1402,
      child: StudioBrandSlot(
        slot: 'category.browse_hero',
        fit: BoxFit.contain,
        fallback: Image.asset(
          image,
          key: const ValueKey('category-mascot-hero'),
          fit: BoxFit.contain,
          cacheWidth: 1122,
          semanticLabel:
              'Browse by Category. Find the perfect care for every step. Jimmy Wax mascot with shoe-care products.',
        ),
      ),
    ),
  );
}

class CatalogSearchField extends StatefulWidget {
  const CatalogSearchField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onClear,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  State<CatalogSearchField> createState() => _CatalogSearchFieldState();
}

class _CatalogSearchFieldState extends State<CatalogSearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  @override
  void didUpdateWidget(covariant CatalogSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    onChanged: widget.onChanged,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    decoration: InputDecoration(
      hintText: _searchPlaceholder(context),
      prefixIcon: const Icon(Icons.search, color: AppColors.espresso),
      suffixIcon: widget.value.isEmpty
          ? null
          : IconButton(
              onPressed: widget.onClear,
              tooltip: 'Clear search',
              icon: const Icon(Icons.close, color: AppColors.espresso),
            ),
      filled: true,
      fillColor: AppColors.cream,
      hintStyle: const TextStyle(color: AppColors.onCreamSecondary),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: OutlineInputBorder(
        borderRadius: AppRadius.standard,
        borderSide: BorderSide.none,
      ),
    ),
    style: const TextStyle(color: AppColors.espresso),
  );

  String _searchPlaceholder(BuildContext context) {
    final header = ExperienceScope.maybeOf(context)?.chrome['header'];
    final value = header is Map ? header['searchPlaceholder'] : null;
    return value is String && value.trim().isNotEmpty
        ? value
        : 'Search products…';
  }
}

class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });
  final List<CategoryDefinition> categories;
  final CategoryDefinition selected;
  final ValueChanged<CategoryDefinition> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height:
        (MediaQuery.textScalerOf(context).scale(AppType.bodySmall) * 1.3 + 20)
            .clamp(48.0, double.infinity) +
        16,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 8,
      ),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final category = categories[index];
        final isSelected = category == selected;
        return Semantics(
          selected: isSelected,
          button: true,
          label: '${category.label} category',
          child: InkWell(
            onTap: () => onSelected(category),
            borderRadius: AppRadius.pill,
            child: AnimatedContainer(
              duration: AppMotion.duration(context),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.champagne : AppColors.elevated,
                borderRadius: AppRadius.pill,
                border: Border.all(
                  color: isSelected
                      ? AppColors.champagne
                      : AppColors.gold.withValues(alpha: .38),
                ),
              ),
              child: Text(
                category.label,
                style: TextStyle(
                  color: isSelected ? AppColors.espresso : AppColors.cream,
                  fontSize: AppType.bodySmall,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class CatalogToolbar extends StatelessWidget {
  const CatalogToolbar({
    super.key,
    required this.count,
    required this.label,
    required this.filterActive,
    required this.sort,
    required this.onFilter,
    required this.onSort,
  });
  final int count;
  final String label;
  final bool filterActive;
  final CatalogSort sort;
  final VoidCallback onFilter;
  final VoidCallback onSort;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final summary = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'JimmyEditorial',
              fontSize: AppType.subtitle,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          Text(
            '$count ${count == 1 ? 'product' : 'products'}',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: AppType.caption,
            ),
          ),
        ],
      );
      final actions = Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          PremiumFilterSortPill(
            label: 'Filter',
            icon: Icons.tune,
            selected: filterActive,
            semanticsLabel: 'Filter products',
            onPressed: onFilter,
          ),
          PremiumFilterSortPill(
            label: sort == CatalogSort.recommended ? 'Sort' : 'Sorted',
            icon: Icons.swap_vert,
            selected: sort != CatalogSort.recommended,
            semanticsLabel: 'Sort products',
            onPressed: onSort,
          ),
        ],
      );
      if (constraints.maxWidth < 320 ||
          MediaQuery.textScalerOf(context).scale(AppType.body) >
              AppType.body * 1.35) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            summary,
            const SizedBox(height: AppSpacing.sm),
            actions,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: summary),
          const SizedBox(width: AppSpacing.sm),
          actions,
        ],
      );
    },
  );
}

class CategoryProductCard extends StatelessWidget {
  const CategoryProductCard({
    super.key,
    required this.product,
    required this.cart,
    required this.favorites,
    required this.onOpen,
    required this.onAdd,
    required this.onToggleFavorite,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final void Function(BuildContext, Product) onOpen;
  final void Function(BuildContext, Product) onAdd;
  final void Function(BuildContext, Product) onToggleFavorite;

  @override
  Widget build(BuildContext context) => ProductTile(
    product: product,
    cart: cart,
    favorites: favorites,
    addKey: ValueKey('category-add-${product.id}'),
    onOpen: () => onOpen(context, product),
    onAdd: () => onAdd(context, product),
    onToggleFavorite: () => onToggleFavorite(context, product),
  );
}

class CategoryPromoBanner extends StatelessWidget {
  const CategoryPromoBanner({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Shop all products',
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.large,
      child: ClipRRect(
        borderRadius: AppRadius.large,
        child: AspectRatio(
          aspectRatio: 1.78,
          child: StudioBrandSlot(
            slot: 'category.all_banner',
            fit: BoxFit.cover,
            fallback: Image.asset(
              'assets/runtime/category_experience/category_all_products_banner_v01.webp',
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Product-led discovery with one native frame and a separate native footer.
class CategoryDiscoveryTile extends StatelessWidget {
  const CategoryDiscoveryTile({
    super.key,
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final CategoryDefinition category;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  static const imageAspectRatio = 1.1;

  static double extentFor(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context);
    return width / imageAspectRatio +
        scale.scale(AppType.bodySmall) * 1.35 * 2 +
        scale.scale(AppType.caption) * 1.4 +
        36;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${category.label}, $count ${count == 1 ? 'product' : 'products'}',
    child: PressFeedback(
      child: AnimatedContainer(
        duration: AppMotion.duration(context),
        decoration: ProductCardStyle.decorationFor(
          radius: AppRadius.standard,
          selected: selected,
        ),
        padding: const EdgeInsets.all(1.2),
        child: ClipRRect(
          borderRadius: AppRadius.standard,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: imageAspectRatio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ArtworkPhoto(
                          image: category.image,
                          region: category.photoRegion,
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: ColoredBox(
                            color: ProductCardStyle.rimGold.withValues(
                              alpha: .55,
                            ),
                            child: const SizedBox(height: 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                category.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: ProductCardStyle.title.copyWith(
                                  fontSize: AppType.bodySmall,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$count ${count == 1 ? 'product' : 'products'}',
                                  style: ProductCardStyle.subtitle.copyWith(
                                    fontSize: AppType.caption,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: AppColors.champagne,
                                size: 18,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class CatalogEmptyState extends StatelessWidget {
  const CatalogEmptyState({
    super.key,
    required this.searchEmpty,
    required this.onReset,
    required this.onClearSearch,
  });
  final bool searchEmpty;
  final VoidCallback onReset;
  final VoidCallback onClearSearch;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.large,
      border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
    ),
    child: Column(
      children: [
        ClipRRect(
          borderRadius: AppRadius.standard,
          child: AspectRatio(
            // Only the illustration above the baked title is used. A top-aligned
            // crop preserves the entire face and avoids duplicating image copy.
            aspectRatio: 1.45,
            child: StudioBrandSlot(
              slot: 'category.empty',
              fit: BoxFit.cover,
              fallback: Image.asset(
                'assets/runtime/category_experience/category_empty_state_v01.webp',
                key: const ValueKey('category-empty-illustration'),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                semanticLabel:
                    'Jimmy Wax mascot sitting beside a shoe-care box',
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          searchEmpty ? 'No Results Found' : 'No Products in This Category Yet',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          searchEmpty
              ? 'Try a different product, category, or care need.'
              : 'We’re working on adding more amazing products here. Please explore our other categories.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.md),
        GoldButton(
          onTap: searchEmpty ? onClearSearch : onReset,
          label: searchEmpty ? 'Clear Search' : 'Browse All Products',
          expand: true,
          pill: true,
        ),
      ],
    ),
  );
}

class CatalogFilterSheet extends StatefulWidget {
  const CatalogFilterSheet({
    super.key,
    required this.products,
    required this.initialFilter,
  });
  final List<Product> products;
  final CatalogFilter initialFilter;
  @override
  State<CatalogFilterSheet> createState() => _CatalogFilterSheetState();
}

class _CatalogFilterSheetState extends State<CatalogFilterSheet> {
  late bool _availableOnly = widget.initialFilter.availableOnly;
  late final int _minimum = widget.products
      .map((product) => product.price.minorUnits)
      .reduce((a, b) => a < b ? a : b);
  late final int _maximum = widget.products
      .map((product) => product.price.minorUnits)
      .reduce((a, b) => a > b ? a : b);
  late RangeValues _range = RangeValues(
    (widget.initialFilter.minPricePaise ?? _minimum) / 100,
    (widget.initialFilter.maxPricePaise ?? _maximum) / 100,
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter products',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Available now'),
            subtitle: const Text(
              'Only show products that can be added to cart',
            ),
            value: _availableOnly,
            activeTrackColor: AppColors.gold,
            onChanged: (value) => setState(() => _availableOnly = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Price range', style: Theme.of(context).textTheme.titleMedium),
          Text(
            '₹${_range.start.round()} – ₹${_range.end.round()}',
            style: const TextStyle(color: AppColors.champagne),
          ),
          RangeSlider(
            values: _range,
            min: _minimum / 100,
            max: _maximum / 100,
            divisions: (_maximum - _minimum) ~/ 100 == 0 ? null : 12,
            activeColor: AppColors.gold,
            inactiveColor: AppColors.elevated,
            labels: RangeLabels(
              '₹${_range.start.round()}',
              '₹${_range.end.round()}',
            ),
            onChanged: (value) => setState(() => _range = value),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, const CatalogFilter()),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    CatalogFilter(
                      availableOnly: _availableOnly,
                      minPricePaise:
                          _range.start.round() == (_minimum / 100).round()
                          ? null
                          : _range.start.round() * 100,
                      maxPricePaise:
                          _range.end.round() == (_maximum / 100).round()
                          ? null
                          : _range.end.round() * 100,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.champagne,
                    foregroundColor: AppColors.espresso,
                  ),
                  child: const Text('Apply filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class CatalogSortSheet extends StatelessWidget {
  const CatalogSortSheet({super.key, required this.selected});
  final CatalogSort selected;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sort products', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<CatalogSort>(
            groupValue: selected,
            onChanged: (value) => Navigator.pop(context, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in CatalogSort.values)
                  RadioListTile<CatalogSort>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(option.label),
                    value: option,
                    activeColor: AppColors.gold,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
