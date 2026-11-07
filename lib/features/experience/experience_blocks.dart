import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/data/catalog.dart';
import '../../core/data/experience.dart';
import '../../core/theme/experience_theme.dart';
import '../../core/theme/product_card_style.dart';
import '../../core/ui/app_motion.dart';
import '../../core/ui/gold_button.dart';
import '../../core/ui/product_tile.dart';
import '../home/care_ritual_section.dart';
import '../home/testimonial_section.dart';
import 'experience_media.dart';

typedef ExperienceActionCallback = void Function(Map<String, dynamic> action);
typedef ExperienceBlockBuilder =
    Widget? Function(BuildContext context, ExpBlock block);

Map<String, dynamic> _map(Object? value) => value is Map
    ? value.map((key, value) => MapEntry('$key', value))
    : const {};
String _text(Object? value) => value is String ? value : '';
List<Map<String, dynamic>> _list(Object? value) =>
    value is List ? value.whereType<Map>().map(_map).toList() : const [];
double _ratio(Object? value, {double fallback = 1.5}) {
  final parts = _text(value).split(':');
  if (parts.length != 2) return fallback;
  final x = double.tryParse(parts.first);
  final y = double.tryParse(parts.last);
  return x != null && y != null && x > 0 && y > 0
      ? (x / y).clamp(.8, 2.34)
      : fallback;
}

Duration _motion(BuildContext context, {int milliseconds = 220}) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : ExperienceThemeTokens.of(
        context,
      ).duration('normal', fallback: Duration(milliseconds: milliseconds));
bool _hasAction(Object? action) {
  final parsed = ExpAction.fromJson(action);
  return parsed != null && parsed.type != 'none';
}

/// One native renderer shared by home and native page templates. Commerce
/// remains in the live catalog/cart; Studio controls content and ordering only.
class ExperienceBlocks extends StatelessWidget {
  const ExperienceBlocks({
    super.key,
    required this.bundle,
    required this.blocks,
    required this.onAction,
    this.catalog = const [],
    this.cart,
    this.favorites,
    this.onOpenProduct,
    this.onAdd,
    this.onFavorite,
    this.productBuilder,
    this.blockBuilder,
    this.categoryImageFallback,
    this.signedIn = false,
    this.storePaused = false,
    this.platform = 'android',
    this.appBuild = 1,
    this.now,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.colorResolver,
    this.anchorKeyBuilder,
  });

  final ExperienceBundle bundle;
  final List<ExpBlock> blocks;
  final ExperienceActionCallback onAction;
  final List<Product> catalog;
  final ValueNotifier<List<Product>>? cart;
  final ValueNotifier<Set<String>>? favorites;
  final ValueChanged<Product>? onOpenProduct;
  final ValueChanged<Product>? onAdd;
  final ValueChanged<Product>? onFavorite;
  final Widget Function(BuildContext, Product)? productBuilder;

  /// Adapter for existing hand-tuned widgets; null delegates to this renderer.
  final ExperienceBlockBuilder? blockBuilder;
  final String? Function(String label)? categoryImageFallback;
  final bool signedIn;
  final bool storePaused;
  final String platform;
  final int appBuild;
  final DateTime? now;
  final EdgeInsets padding;
  final Color? Function(Map<String, dynamic> color)? colorResolver;
  final GlobalKey Function(String anchorId)? anchorKeyBuilder;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final block in blocks)
        if (ExperienceBundle.supportedBlocks.contains(block.type) &&
            block.isVisible(
              platform: platform,
              appBuild: appBuild,
              signedIn: signedIn,
              storePaused: storePaused,
              now: now ?? DateTime.now(),
            ))
          _frame(context, block),
    ],
  );

  Widget _frame(BuildContext context, ExpBlock block) {
    final child = blockBuilder?.call(context, block) ?? _render(context, block);
    if (child == null) return const SizedBox.shrink();
    final style = block.style;
    final inset = switch (_text(style['padding'])) {
      'none' => 0.0,
      'sm' => 8.0,
      'md' => 16.0,
      'lg' => 24.0,
      'xl' => 32.0,
      _ => 0.0,
    };
    final tokens = ExperienceThemeTokens.of(context);
    final radiusKey = _text(style['radius']);
    final radius = radiusKey == 'none'
        ? 0.0
        : tokens.radius(
            radiusKey,
            fallback: switch (radiusKey) {
              'frame' => 12,
              'large' => 32,
              _ => 24,
            },
          );
    final background =
        colorResolver?.call(_map(style['background'])) ??
        _defaultBackground(context, style['background']);
    final center = style['align'] == 'center';
    final theme = Theme.of(context);
    final foreground = background == null
        ? theme.colorScheme.onSurface
        : tokens.foregroundOn(background);
    Widget body = Container(
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            onSurface: foreground,
            onSurfaceVariant: foreground.withValues(alpha: .9),
          ),
          textTheme: theme.textTheme.apply(
            bodyColor: foreground,
            displayColor: foreground,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: foreground),
          textAlign: center ? TextAlign.center : TextAlign.start,
          child: child,
        ),
      ),
    );
    if (style['divider'] == true) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          body,
          Divider(color: tokens.role('border.subtle'), height: 24),
        ],
      );
    }
    if (style['width'] != 'full') {
      body = Padding(padding: padding, child: body);
    }
    final frame = Padding(
      key: ValueKey('experience-block-${block.id}'),
      padding: EdgeInsets.only(bottom: block.type == 'app.spacer' ? 0 : 24),
      child: Semantics(container: true, child: body),
    );
    final anchor = _text(style['anchorId']);
    return anchor.isEmpty || anchorKeyBuilder == null
        ? frame
        : KeyedSubtree(key: anchorKeyBuilder!(anchor), child: frame);
  }

  Color? _defaultBackground(BuildContext context, Object? raw) {
    final value = _map(raw);
    final tokens = ExperienceThemeTokens.of(context);
    final token = _text(value['token']);
    if (token.isNotEmpty) return tokens.role(token);
    if (value['palette'] is String) {
      return tokens.paletteColor(value['palette'] as String);
    }
    return parseExperienceColor(value['hex']);
  }

  Widget? _render(BuildContext context, ExpBlock block) => switch (block.type) {
    'app.hero_carousel' => ExperienceHeroCarousel(
      bundle: bundle,
      block: block,
      onAction: onAction,
    ),
    'app.category_shortcuts' => _shortcuts(context, block),
    'app.product_rail' => _products(context, block),
    'app.benefits_row' => _benefits(context, block),
    'app.testimonials' => ExperienceTestimonials(bundle: bundle, block: block),
    'app.care_ritual' => ExperienceCareRitual(
      bundle: bundle,
      block: block,
      onAction: onAction,
    ),
    'app.promo_cards' => _promos(context, block),
    'app.announcement_bar' => ExperienceAnnouncement(
      block: block,
      onAction: onAction,
    ),
    'app.banner' => _banner(block),
    'app.rich_text' => ExperienceRichText(
      markdown: _text(block.props['markdown']),
      onAction: onAction,
    ),
    'app.faq' => _faq(context, block),
    'app.trust_strip' => _trust(context, block),
    'app.spacer' => SizedBox(
      height:
          (block.props['height'] is num
                  ? (block.props['height'] as num).toDouble()
                  : 8.0)
              .clamp(8, 64),
    ),
    _ => null,
  };

  Widget _heading(BuildContext context, String title, {Object? action}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            if (_hasAction(action))
              TextButton(
                onPressed: () => onAction(_map(action)),
                child: const Text('See all'),
              ),
          ],
        ),
      );

  Widget _shortcuts(BuildContext context, ExpBlock block) {
    final items = block.list('items');
    return LayoutBuilder(
      builder: (context, constraints) {
        final enlarged = MediaQuery.textScalerOf(context).scale(14) > 19;
        final width = enlarged
            ? 108.0
            : ((constraints.maxWidth - 24) / 4).clamp(76.0, 108.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: width,
                    child: PressFeedback(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _hasAction(item['action'])
                            ? () => onAction(_map(item['action']))
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: block.props['ringStyle'] == 'plain'
                                    ? const BoxDecoration(
                                        color: ProductCardStyle.espresso,
                                        borderRadius: ProductCardStyle.radius,
                                      )
                                    : ProductCardStyle.decorationFor(
                                        quiet: true,
                                      ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(19),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: ExperienceMedia(
                                      media: bundle.mediaOf(item['icon']),
                                      fallbackAsset:
                                          categoryImageFallback?.call(
                                            _text(item['label']),
                                          ) ??
                                          _categoryAsset(_text(item['label'])),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _text(item['label']),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String? _categoryAsset(String label) => switch (label.toLowerCase()) {
    'polish' || 'leather polish' =>
      'assets/runtime/categories/category_polish_photo_v02.webp',
    'care kits' || 'cleaning kit' =>
      'assets/runtime/categories/category_care_kit_photo_v02.webp',
    'accessories' || 'brush & tools' =>
      'assets/runtime/categories/category_accessories_photo_v02.webp',
    'gift pack' || 'gift packs' =>
      'assets/runtime/categories/category_gift_pack_photo_v02.webp',
    _ => null,
  };

  Widget _products(BuildContext context, ExpBlock block) {
    final ids = block.productIds.take(
      block.props['limit'] is int
          ? (block.props['limit'] as int).clamp(1, 24)
          : 10,
    );
    final byId = {for (final product in catalog) product.id: product};
    final products = ids.map((id) => byId[id]).whereType<Product>().toList();
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(
          context,
          _text(block.props['title']),
          action: block.props['seeAll'],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width =
                (constraints.maxWidth *
                        (block.props['card'] == 'compact' ? .46 : .52))
                    .clamp(168.0, 240.0);
            final height = ProductTile.extentFor(context, width);
            return SizedBox(
              height: height,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final product = products[i];
                  return SizedBox(
                    width: width,
                    height: height,
                    child:
                        productBuilder?.call(context, product) ??
                        (cart == null
                            ? const SizedBox.shrink()
                            : ProductTile(
                                product: product,
                                cart: cart!,
                                favorites: favorites,
                                onOpen: () => onOpenProduct?.call(product),
                                onAdd: () => onAdd?.call(product),
                                onToggleFavorite: onFavorite == null
                                    ? null
                                    : () => onFavorite!(product),
                              )),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _benefits(BuildContext context, ExpBlock block) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_text(block.props['title']).isNotEmpty)
        _heading(context, _text(block.props['title'])),
      LayoutBuilder(
        builder: (context, constraints) {
          final items = block.list('items');
          final columns = MediaQuery.textScalerOf(context).scale(14) > 19
              ? 2
              : items.length.clamp(1, 4);
          final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 16,
            children: [
              for (final item in items)
                SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: ProductCardStyle.decorationFor(
                          radius: BorderRadius.circular(16),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ExperienceMedia(
                              media: bundle.mediaOf(item['image']),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _text(item['label']),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _banner(ExpBlock block) => ClipRRect(
    borderRadius: BorderRadius.circular(switch (_text(block.props['radius'])) {
      'none' => 0,
      'frame' => 12,
      'large' => 32,
      _ => 24,
    }),
    child: _ActionSurface(
      action: _map(block.props['action']),
      onAction: onAction,
      child: AspectRatio(
        aspectRatio: _ratio(block.props['aspectRatio'], fallback: 16 / 9),
        child: ExperienceMedia(media: bundle.mediaOf(block.props['image'])),
      ),
    ),
  );

  Widget _promos(BuildContext context, ExpBlock block) => Column(
    children: [
      for (final item in block.list('cards'))
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DecoratedBox(
            decoration: ProductCardStyle.decoration,
            child: ClipRRect(
              borderRadius: ProductCardStyle.radius,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 1.75,
                    child: _ActionSurface(
                      action: _map(item['action']),
                      onAction: onAction,
                      child: ExperienceMedia(
                        media: bundle.mediaOf(item['image']),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_text(item['headline']).isNotEmpty) ...[
                          Text(
                            _text(item['headline']),
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: ProductCardStyle.ivory),
                          ),
                          const SizedBox(height: 12),
                        ],
                        GoldButton(
                          label: _text(item['ctaLabel']),
                          shine: true,
                          outline: true,
                          onTap: _hasAction(item['action'])
                              ? () => onAction(_map(item['action']))
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  Widget _faq(BuildContext context, ExpBlock block) {
    final group = bundle.faqGroups[_text(block.props['groupId'])];
    if (group == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_text(group['title']).isNotEmpty)
          _heading(context, _text(group['title'])),
        for (final item in _list(group['items']))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DecoratedBox(
              decoration: ProductCardStyle.decorationFor(
                quiet: true,
                radius: BorderRadius.circular(16),
              ),
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(
                    _text(item['q']),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: ProductCardStyle.ivory,
                    ),
                  ),
                  iconColor: ProductCardStyle.lightGold,
                  collapsedIconColor: ProductCardStyle.lightGold,
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    ExperienceRichText(
                      markdown: _text(item['aMd']),
                      onAction: onAction,
                      color: ProductCardStyle.secondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _trust(BuildContext context, ExpBlock block) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 16,
        children: [
          for (final item in block.list('items'))
            SizedBox(
              width: width,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _icon(_text(item['icon'])),
                    color: Theme.of(context).colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _text(item['label']),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

  static IconData _icon(String name) => switch (name) {
    'truck' => Icons.local_shipping_outlined,
    'shield' => Icons.verified_user_outlined,
    'refresh' => Icons.refresh,
    'lock' => Icons.lock_outline,
    'heart' => Icons.favorite_border,
    'star' => Icons.star_outline,
    'gift' => Icons.card_giftcard,
    'leaf' => Icons.eco_outlined,
    'clock' => Icons.schedule,
    _ => Icons.auto_awesome_outlined,
  };
}

class _ActionSurface extends StatelessWidget {
  const _ActionSurface({
    required this.action,
    required this.onAction,
    required this.child,
    this.label,
  });
  final Map<String, dynamic> action;
  final ExperienceActionCallback onAction;
  final Widget child;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
    button: _hasAction(action),
    label: label,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _hasAction(action) ? () => onAction(action) : null,
        child: child,
      ),
    ),
  );
}

/// The photo retains its published ratio. Native copy sits below it so long
/// operator text and accessibility scaling cannot cover the products.
class ExperienceHeroCarousel extends StatefulWidget {
  const ExperienceHeroCarousel({
    super.key,
    required this.bundle,
    required this.block,
    required this.onAction,
  });
  final ExperienceBundle bundle;
  final ExpBlock block;
  final ExperienceActionCallback onAction;
  @override
  State<ExperienceHeroCarousel> createState() => _ExperienceHeroCarouselState();
}

class _ExperienceHeroCarouselState extends State<ExperienceHeroCarousel>
    with WidgetsBindingObserver {
  final _controller = PageController();
  Timer? _timer;
  int _active = 0;
  bool _foreground = true;
  List<Map<String, dynamic>> get _slides => widget.block.list('slides');
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant ExperienceHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_active >= _slides.length) _active = 0;
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _schedule();
  }

  bool _inView() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final top = box.localToGlobal(Offset.zero).dy;
    return top < MediaQuery.sizeOf(context).height && top + box.size.height > 0;
  }

  void _schedule() {
    _timer?.cancel();
    final autoplay = _map(widget.block.props['autoplay']);
    if (!_foreground ||
        _slides.length < 2 ||
        autoplay['enabled'] != true ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    final interval = autoplay['intervalMs'];
    _timer = Timer.periodic(
      Duration(
        milliseconds: interval is num
            ? interval.toInt().clamp(3000, 15000)
            : 5000,
      ),
      (_) {
        if (!mounted ||
            !_controller.hasClients ||
            !TickerMode.valuesOf(context).enabled ||
            !_inView()) {
          return;
        }
        _go((_active + 1) % _slides.length);
      },
    );
  }

  void _go(int page) {
    if (!_controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: _motion(context, milliseconds: 380),
        curve: ExperienceThemeTokens.of(
          context,
        ).curve('standard', fallback: Curves.easeOutCubic),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    if (slides.isEmpty) return const SizedBox.shrink();
    final selected = slides[_active.clamp(0, slides.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: _ratio(widget.block.props['aspectRatio']),
            child: PageView.builder(
              controller: _controller,
              itemCount: slides.length,
              onPageChanged: (value) => setState(() => _active = value),
              itemBuilder: (context, i) {
                final slide = slides[i];
                return _ActionSurface(
                  action: _map(slide['action']),
                  onAction: widget.onAction,
                  label: _text(slide['a11yLabel']),
                  child: ExperienceMedia(
                    media: widget.bundle.mediaOf(slide['image']),
                    decorative: true,
                  ),
                );
              },
            ),
          ),
        ),
        if (selected['textInImage'] == false)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AnimatedSwitcher(
              duration: _motion(context),
              child: Column(
                key: ValueKey(_text(selected['id'])),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_text(selected['headline']).isNotEmpty)
                    Text(
                      _text(selected['headline']),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  if (_text(selected['subhead']).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _text(selected['subhead']),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (slides.length > 1 && widget.block.props['dots'] != false)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < slides.length; i++)
                Semantics(
                  label: 'Show slide ${i + 1} of ${slides.length}',
                  selected: i == _active,
                  button: true,
                  child: InkWell(
                    onTap: () => _go(i),
                    borderRadius: BorderRadius.circular(24),
                    child: SizedBox(
                      width: 40,
                      height: 48,
                      child: Center(
                        child: AnimatedContainer(
                          duration: _motion(context),
                          width: i == _active ? 24 : 8,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Theme.of(context).colorScheme.primary
                                .withValues(alpha: i == _active ? 1 : .35),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class ExperienceTestimonials extends StatelessWidget {
  const ExperienceTestimonials({
    super.key,
    required this.bundle,
    required this.block,
  });
  final ExperienceBundle bundle;
  final ExpBlock block;
  @override
  Widget build(BuildContext context) {
    final rawIds = block.props['testimonialIds'];
    final ids = block.contentIds.isNotEmpty
        ? block.contentIds
        : (rawIds is List ? rawIds.whereType<String>().toList() : <String>[]);
    final verified = block.props['mode'] == 'verified_reviews';
    final limit = block.props['limit'] is int
        ? (block.props['limit'] as int).clamp(1, 8)
        : 4;
    final reviews = ids
        .map((id) => bundle.testimonials[id])
        .whereType<Map<String, dynamic>>()
        .where((item) => !verified || item['source'] == 'verified_review')
        .take(limit)
        .toList();
    if (reviews.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final hero = bundle.mediaOf(block.props['heroImage']);
        final width = (constraints.maxWidth * .90).clamp(240.0, 400.0);
        final cards = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final review in reviews)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: width,
                    child: Container(
                      decoration: ProductCardStyle.decoration,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          if (review['avatarMediaId'] is String) ...[
                            TestimonialAvatar(
                              size: 74,
                              image: ExperienceMedia(
                                media: bundle.mediaOf({
                                  'mediaId': review['avatarMediaId'],
                                }),
                                decorative: true,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (review['rating'] is num) ...[
                            Semantics(
                              label: '${review['rating']} out of 5 stars',
                              child: ExcludeSemantics(
                                child: StarRatingRow(
                                  rating: (review['rating'] as num).toInt(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Text(
                            '“${_text(review['quote'])}”',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontSize: 22,
                                  color: ProductCardStyle.ivory,
                                ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: SizedBox(
                              width: 42,
                              height: 1,
                              child: ColoredBox(
                                color: ProductCardStyle.rimGold.withValues(
                                  alpha: .6,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            _text(review['name']),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: ProductCardStyle.ivory),
                          ),
                          if (_text(review['city']).isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              _text(review['city']),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: ProductCardStyle.secondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff3b2114),
                  ProductCardStyle.espresso,
                  Color(0xff170d08),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hero != null)
                  AspectRatio(
                    aspectRatio: 1672 / 941,
                    child: ExperienceMedia(media: hero),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Text(
                      'What customers say',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: ProductCardStyle.ivory),
                    ),
                  ),
                // The artwork stops here; cards overlap slightly into the matching
                // espresso surface rather than stretching a wide image on phones.
                Transform.translate(
                  offset: Offset(0, hero == null ? 0 : -24),
                  child: cards,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ExperienceCareRitual extends StatelessWidget {
  const ExperienceCareRitual({
    super.key,
    required this.bundle,
    required this.block,
    required this.onAction,
  });
  final ExperienceBundle bundle;
  final ExpBlock block;
  final ExperienceActionCallback onAction;
  @override
  Widget build(BuildContext context) {
    final guide = bundle.careGuides[_text(block.props['guideId'])];
    if (guide == null) return const SizedBox.shrink();
    final steps = _list(guide['steps']);
    if (steps.isEmpty) return const SizedBox.shrink();
    return CareRitualSection(
      animationDuration: _motion(context, milliseconds: 320),
      title: _text(guide['title']),
      intro: _text(guide['intro']),
      steps: [
        for (final step in steps)
          (
            label: _text(step['label']),
            title: _text(step['title']),
            body: _text(step['body']),
            image: '',
            description: bundle.mediaOf(step['image'])?.alt ?? '',
          ),
      ],
      imageBuilder: (context, index) => ExperienceMedia(
        media: bundle.mediaOf(steps[index]['image']),
        width: double.infinity,
        height: double.infinity,
      ),
      onOpenGuide: _hasAction(block.props['cta'])
          ? () => onAction(_map(block.props['cta']))
          : null,
      onShopCare: _hasAction(block.props['secondaryCta'])
          ? () => onAction(_map(block.props['secondaryCta']))
          : null,
    );
  }
}

class ExperienceAnnouncement extends StatefulWidget {
  const ExperienceAnnouncement({
    super.key,
    required this.block,
    required this.onAction,
  });
  final ExpBlock block;
  final ExperienceActionCallback onAction;
  @override
  State<ExperienceAnnouncement> createState() => _ExperienceAnnouncementState();
}

class _ExperienceAnnouncementState extends State<ExperienceAnnouncement> {
  bool _dismissed = false;
  @override
  void didUpdateWidget(covariant ExperienceAnnouncement oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.block.id != widget.block.id ||
        oldWidget.block.text('text') != widget.block.text('text')) {
      _dismissed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final color = widget.block.props['tone'] == 'warning'
        ? scheme.error
        : scheme.primary;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Icon(
                widget.block.props['tone'] == 'warning'
                    ? Icons.info_outline
                    : Icons.auto_awesome_outlined,
                color: color,
                size: 20,
              ),
            ),
            Expanded(
              child: _ActionSurface(
                action: _map(widget.block.props['action']),
                onAction: widget.onAction,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _text(widget.block.props['text']),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.onSurface),
                  ),
                ),
              ),
            ),
            if (widget.block.props['dismissible'] != false)
              IconButton(
                tooltip: 'Dismiss announcement',
                onPressed: () => setState(() => _dismissed = true),
                icon: const Icon(Icons.close, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bounded native Markdown (headings, lists, emphasis and HTTPS links). HTML is
/// plain text; no scripts, WebViews, remote fonts or price substitution execute.
class ExperienceRichText extends StatefulWidget {
  const ExperienceRichText({
    super.key,
    required this.markdown,
    required this.onAction,
    this.color,
    this.maxLength = 6000,
  });
  final String markdown;
  final ExperienceActionCallback onAction;
  final Color? color;
  final int maxLength;
  @override
  State<ExperienceRichText> createState() => _ExperienceRichTextState();
}

class _ExperienceRichTextState extends State<ExperienceRichText> {
  final _recognizers = <TapGestureRecognizer>[];
  void _clearRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  List<InlineSpan> _inline(String text, TextStyle style) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(
      r'\[([^\]]+)\]\(([^)]+)\)|\*\*([^*]+)\*\*|\*([^*]+)\*',
    );
    var end = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > end) {
        spans.add(TextSpan(text: text.substring(end, match.start)));
      }
      if (match.group(1) != null) {
        final uri = Uri.tryParse(match.group(2)!);
        final safe =
            uri?.scheme == 'https' &&
            uri!.host.isNotEmpty &&
            uri.userInfo.isEmpty;
        TapGestureRecognizer? recognizer;
        if (safe) {
          recognizer = TapGestureRecognizer()
            ..onTap = () =>
                widget.onAction({'type': 'url', 'url': uri.toString()});
          _recognizers.add(recognizer);
        }
        spans.add(
          TextSpan(
            text: match.group(1),
            style: safe
                ? style.copyWith(
                    decoration: TextDecoration.underline,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : style,
            recognizer: recognizer,
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: match.group(3) ?? match.group(4),
            style: match.group(3) != null
                ? style.copyWith(fontWeight: FontWeight.w700)
                : style.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      end = match.end;
    }
    if (end < text.length) spans.add(TextSpan(text: text.substring(end)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final theme = Theme.of(context).textTheme;
    final lines = widget.markdown
        .substring(0, widget.markdown.length.clamp(0, widget.maxLength.clamp(1,128000)))
        .split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          if (line.trim().isNotEmpty)
            Builder(
              builder: (context) {
                final heading = RegExp(r'^(#{1,3})\s+').firstMatch(line);
                final bullet = RegExp(
                  r'^\s*(?:[-*]|\d+\.)\s+',
                ).firstMatch(line);
                final content = line.substring(
                  heading?.end ?? bullet?.end ?? 0,
                );
                final style =
                    (heading != null ? theme.titleLarge : theme.bodyMedium)!
                        .copyWith(color: widget.color);
                final text = Text.rich(
                  TextSpan(style: style, children: _inline(content, style)),
                );
                return Padding(
                  padding: EdgeInsets.only(bottom: heading != null ? 12 : 8),
                  child: bullet == null
                      ? text
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6, right: 8),
                              child: Icon(Icons.circle, size: 6),
                            ),
                            Expanded(child: text),
                          ],
                        ),
                );
              },
            ),
      ],
    );
  }
}
