part of '../../main.dart';

String get experiencePlatform => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => 'ios',
  TargetPlatform.android => 'android',
  _ => 'web',
};
Map<String, dynamic> studioMap(Object? value) =>
    value is Map ? value.map((key, item) => MapEntry('$key', item)) : const {};

class ExperienceNotifier extends ValueNotifier<ExperienceBundle?> {
  ExperienceNotifier() : super(null);
  void refreshVisibility() => notifyListeners();
}

Widget? studioBackdrop(ExperienceBundle? bundle) {
  if (bundle == null) return null;
  final surface = studioMap(studioMap(bundle.tokens['surfaces'])['backdrop']);
  final media =
      bundle.brandSlot('backdrop.surface') ?? bundle.mediaOf(surface['image']);
  return media == null
      ? null
      : ExperienceMedia(
          media: media,
          decorative: true,
          placeholder: const SizedBox.shrink(),
        );
}

class StudioBundleBuilder extends StatelessWidget {
  const StudioBundleBuilder({super.key, required this.builder});
  final Widget Function(BuildContext, ExperienceBundle?) builder;
  @override
  Widget build(BuildContext context) {
    final value = StoreRuntime.maybeOf(context)?.experience;
    return value == null
        ? builder(context, null)
        : ValueListenableBuilder<ExperienceBundle?>(
            valueListenable: value,
            builder: (context, bundle, _) => builder(context, bundle),
          );
  }
}

class StudioPageBlocks extends StatelessWidget {
  const StudioPageBlocks({super.key, required this.pageKey});
  final String pageKey;
  @override
  Widget build(BuildContext context) => StudioBundleBuilder(
    builder: (context, bundle) => bundle == null
        ? const SizedBox.shrink()
        : StorePublishedBlocks(
            bundle: bundle,
            blocks: bundle.page(pageKey)?.blocks ?? const [],
          ),
  );
}

class StorePublishedBlocks extends StatefulWidget {
  const StorePublishedBlocks({
    super.key,
    required this.bundle,
    required this.blocks,
  });
  final ExperienceBundle bundle;
  final List<ExpBlock> blocks;
  @override
  State<StorePublishedBlocks> createState() => _StorePublishedBlocksState();
}

class _StorePublishedBlocksState extends State<StorePublishedBlocks> {
  final _anchors = <String, GlobalKey>{};
  @override
  Widget build(BuildContext context) {
    final runtime = StoreRuntime.maybeOf(context);
    final tokens = ExperienceThemeTokens.of(context);
    return ExperienceBlocks(
      bundle: widget.bundle,
      blocks: widget.blocks,
      catalog: products,
      padding: EdgeInsets.zero,
      cart: runtime?.cart,
      favorites: runtime?.favorites,
      signedIn: runtime?.repository.isAuthenticated ?? false,
      storePaused: runtime?.settings.value.ordersPaused ?? false,
      platform: experiencePlatform,
      appBuild: runtime?.appBuild ?? 1,
      anchorKeyBuilder: (id) => _anchors.putIfAbsent(id, GlobalKey.new),
      onAction: (action) {
        if (action['type'] == 'anchor') {
          final target = _anchors[action['id']]?.currentContext;
          if (target != null) {
            unawaited(
              Scrollable.ensureVisible(
                target,
                duration: AppMotion.duration(context, milliseconds: 300),
              ),
            );
          }
          return;
        }
        unawaited(openExperienceAction(context, action));
      },
      onOpenProduct: (product) => unawaited(
        openExperienceAction(context, {
          'type': 'product',
          'productId': product.id,
        }),
      ),
      onAdd: runtime?.cart == null
          ? null
          : (product) => addProductToCart(context, runtime!.cart!, product),
      onFavorite: runtime?.favorites == null
          ? null
          : (product) {
              if (!requireSignedIn(
                context,
                action: 'save items to your wishlist',
              )) {
                return;
              }
              final saved = {...runtime!.favorites!.value};
              if (!saved.add(product.name)) saved.remove(product.name);
              runtime.favorites!.value = saved;
            },
      categoryImageFallback: (label) {
        final name = label.toLowerCase();
        final suffix = name.contains('gift')
            ? 'gift_packs'
            : name.contains('travel')
            ? 'travel_care'
            : name.contains('sponge')
            ? 'sponges'
            : name.contains('brush') || name.contains('accessor')
            ? 'brush_tools'
            : name.contains('kit')
            ? 'cleaning_kit'
            : 'leather_polish';
        return 'assets/runtime/category_experience/category_${suffix}_v01.webp';
      },
      colorResolver: (color) => color['token'] is String
          ? tokens.role(color['token'] as String)
          : color['hex'] != null
          ? parseExperienceColor(color['hex'])
          : color['palette'] is String
          ? tokens.palette[color['palette']]
          : null,
    );
  }
}

class StudioHomeScreen extends StatelessWidget {
  const StudioHomeScreen({
    super.key,
    required this.bundle,
    required this.openTab,
  });
  final ExperienceBundle bundle;
  final ValueChanged<int> openTab;
  @override
  Widget build(BuildContext context) {
    final runtime = StoreRuntime.maybeOf(context);
    final header = studioMap(bundle.chrome['header']);
    final configuredAnnouncements = bundle.home
        .where((block) => block.type == 'app.announcement_bar')
        .toList();
    final announcementBlocks = configuredAnnouncements.isNotEmpty
        ? configuredAnnouncements
        : [
            for (var i = 0; i < bundle.announcements.length; i++)
              ExpBlock(
                id: 'global-announcement-$i',
                type: 'app.announcement_bar',
                props: bundle.announcements[i],
              ),
          ];
    return SafeArea(
      child: SingleChildScrollView(
        key: const PageStorageKey('published-home-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (announcementBlocks.isNotEmpty)
              StorePublishedBlocks(bundle: bundle, blocks: announcementBlocks),
            Row(
              children: [
                Expanded(
                  child:
                      header['showDeliverTo'] != false &&
                          runtime?.location?.enabled == true
                      ? DeliverToBadge(controller: runtime!.location!)
                      : const SizedBox.shrink(),
                ),
                IconButton(
                  onPressed: () => openTab(2),
                  tooltip: 'Open cart',
                  icon: const Icon(Icons.shopping_bag_outlined),
                ),
              ],
            ),
            Semantics(
              button: true,
              label:
                  header['searchPlaceholder'] as String? ?? 'Search products',
              child: InkWell(
                borderRadius: AppRadius.standard,
                onTap: () => unawaited(
                  openExperienceAction(context, {
                    'type': 'screen',
                    'screen': 'search',
                  }),
                ),
                child: SearchField(
                  placeholder: header['searchPlaceholder'] as String?,
                ),
              ),
            ),
            const SizedBox(height: 24),
            StorePublishedBlocks(
              bundle: bundle,
              blocks: bundle.home
                  .where((b) => b.type != 'app.announcement_bar')
                  .toList(),
            ),
            if (runtime?.previewExperience == true)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  'Studio draft preview · release ${bundle.releaseNumber}',
                  key: const ValueKey('experience-release'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

IconData studioIcon(Object? icon) => switch (icon) {
  'home' => Icons.home_outlined,
  'grid' => Icons.grid_view,
  'bag' => Icons.shopping_bag_outlined,
  'receipt' => Icons.receipt_long_outlined,
  'user' => Icons.person_outline,
  'heart' => Icons.favorite_border,
  'search' => Icons.search,
  'gift' => Icons.card_giftcard,
  'star' => Icons.star_outline,
  'help' => Icons.help_outline,
  'info' => Icons.info_outline,
  'bell' => Icons.notifications_none,
  _ => Icons.circle_outlined,
};
int? studioTabIndex(Object? key) => switch (key) {
  'home' => 0,
  'categories' || 'category' => 1,
  'cart' => 2,
  'orders' => 3,
  'profile' => 4,
  _ => null,
};
List<Map<String, dynamic>> studioTabs(ExperienceBundle bundle) {
  final raw = bundle.navigation['bottomTabs'];
  if (raw is! List) return const [];
  final tabs = raw
      .whereType<Map>()
      .map(studioMap)
      .where(
        (tab) =>
            tab['visible'] != false &&
            tab['label'] is String &&
            tab['key'] is String,
      )
      .toList();
  if (tabs.length < 3 ||
      tabs.length > 5 ||
      !tabs.any((tab) => tab['key'] == 'cart')) {
    return const [];
  }
  return tabs;
}

Widget studioNavigationBar(
  BuildContext context,
  ExperienceBundle bundle,
  int index,
  int cartCount,
  ValueChanged<Map<String, dynamic>> onSelected,
) {
  final tabs = studioTabs(bundle);
  final active = tabs.indexWhere((tab) => studioTabIndex(tab['key']) == index);
  return NavigationBar(
    backgroundColor: ExperienceThemeTokens.of(context).role('bg.deep'),
    selectedIndex: active < 0 ? 0 : active,
    onDestinationSelected: (i) => onSelected(tabs[i]),
    destinations: [
      for (final tab in tabs)
        NavigationDestination(
          tooltip: tab['label'] as String,
          label: tab['label'] as String,
          icon: tab['key'] == 'cart'
              ? CartBadge(count: cartCount)
              : Icon(studioIcon(tab['icon'])),
          selectedIcon: tab['key'] == 'cart'
              ? CartBadge(count: cartCount, filled: true)
              : Icon(studioIcon(tab['icon'])),
        ),
    ],
  );
}

/// Studio destinations use the same native navigation as hand-tuned screens.
Future<void> openExperienceAction(
  BuildContext context,
  Map<String, dynamic> raw,
) async {
  final action = ExpAction.fromJson(raw);
  if (action == null || action.type == 'none') return;
  final runtime = StoreRuntime.maybeOf(context);
  if (runtime == null) return;
  void unavailable() {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This destination is currently unavailable.'),
        ),
      );
    }
  }

  if (const {'url', 'tel', 'mailto', 'whatsapp'}.contains(action.type)) {
    final uri = switch (action.type) {
      'tel' => Uri(scheme: 'tel', path: action.target),
      'mailto' => Uri(scheme: 'mailto', path: action.target),
      'whatsapp' => Uri.https('wa.me', action.target!.replaceAll('+', '')),
      _ => Uri.parse(action.target!),
    };
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        unavailable();
      }
    } catch (_) {
      unavailable();
    }
    return;
  }
  var target = action.target!;
  if (action.type == 'route') {
    target = switch (target) {
      '/' => 'home',
      '/shop' => 'categories',
      '/ritual' => 'care_guide',
      '/story' => 'about',
      _ => target,
    };
  }
  if (action.type == 'screen' ||
      action.type == 'page' ||
      action.type == 'route') {
    final tab = studioTabIndex(target);
    if (tab != null && runtime.openTab != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      runtime.openTab!(tab);
      return;
    }
  }
  Widget? destination;
  final cart = runtime.cart, favorites = runtime.favorites;
  final order = runtime.order,
      payment = runtime.paymentMethod,
      reviews = runtime.reviews;
  if (action.type == 'product') {
    final product = products.where((p) => p.id == target).firstOrNull;
    if (product != null &&
        cart != null &&
        order != null &&
        payment != null &&
        reviews != null) {
      destination = ProductDetailScreen(
        product: product,
        cart: cart,
        order: order,
        paymentMethod: payment,
        reviews: reviews,
        favorites: favorites,
      );
    }
  } else if (action.type == 'category' && cart != null && favorites != null) {
    destination = StudioCategoryScreen(categoryId: target);
  } else if (action.type == 'collection' && cart != null && favorites != null) {
    destination = StudioCollectionScreen(slug: target);
  } else if (action.type == 'screen' ||
      action.type == 'page' ||
      action.type == 'route') {
    destination = switch (target) {
      'search' when cart != null && favorites != null => SearchScreen(
        cart: cart,
        favorites: favorites,
      ),
      'wishlist' when cart != null && favorites != null => WishlistScreen(
        cart: cart,
        favorites: favorites,
        openTab: runtime.openTab ?? (_) {},
      ),
      'addresses' => SavedAddressesScreen(addresses: runtime.addresses),
      'help' => HelpSupportScreen(openTab: runtime.openTab ?? (_) {}),
      'about' || 'story' => const AboutBrandScreen(),
      'care_guide' || 'ritual'
          when cart != null &&
              order != null &&
              payment != null &&
              reviews != null =>
        CareGuideScreen(
          cart: cart,
          favorites: favorites,
          reviews: reviews,
          order: order,
          paymentMethod: payment,
        ),
      _ => null,
    };
  }
  if (destination != null && context.mounted) {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => destination!),
    );
  } else {
    unavailable();
  }
}

class StudioCategoryScreen extends StatelessWidget {
  const StudioCategoryScreen({super.key, required this.categoryId});
  final String categoryId;
  @override
  Widget build(BuildContext context) {
    final runtime = StoreRuntime.maybeOf(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Shop care')),
      body: CategoryExperienceScreen(
        products: products,
        cart: runtime.cart!,
        favorites: runtime.favorites!,
        initialCategoryId: categoryId,
        beforeNative: const StudioPageBlocks(pageKey: 'category'),
        onProductSelected: (context, product) => unawaited(
          openExperienceAction(context, {
            'type': 'product',
            'productId': product.id,
          }),
        ),
        onAddToCart: (context, product) =>
            addProductToCart(context, runtime.cart!, product),
        onToggleFavorite: (context, product) {
          if (!requireSignedIn(
            context,
            action: 'save items to your wishlist',
          )) {
            return;
          }
          final next = {...runtime.favorites!.value};
          if (!next.add(product.name)) next.remove(product.name);
          runtime.favorites!.value = next;
        },
      ),
    );
  }
}

class StudioCollectionScreen extends StatefulWidget {
  const StudioCollectionScreen({super.key, required this.slug});
  final String slug;
  @override
  State<StudioCollectionScreen> createState() => _StudioCollectionScreenState();
}

class _StudioCollectionScreenState extends State<StudioCollectionScreen> {
  Future<List<Product>>? _items;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _items ??= _load();
  }

  Future<List<Product>> _load() async {
    final repository = StoreRuntime.maybeOf(context)?.repository;
    if (repository is! ApiStoreRepository) {
      throw const FormatException('Collection is unavailable.');
    }
    return repository.fetchCollection(widget.slug);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.slug.replaceAll('-', ' '))),
    body: FutureBuilder<List<Product>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const StorePageSkeleton();
        }
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Collection unavailable',
            body: 'Please try again when the store is reachable.',
            actionLabel: 'Retry',
            onAction: () => setState(() => _items = _load()),
          );
        }
        final found = snapshot.data ?? [];
        final runtime = StoreRuntime.maybeOf(context)!;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final product in found)
                SizedBox(
                  width: 200,
                  child: ProductCard(
                    product: product,
                    cart: runtime.cart!,
                    favorites: runtime.favorites!,
                    reviews: runtime.reviews!,
                    order: runtime.order!,
                    paymentMethod: runtime.paymentMethod!,
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class StorePolicyNotice extends StatelessWidget {
  const StorePolicyNotice({super.key});
  @override
  Widget build(BuildContext context) {
    final runtime = StoreRuntime.maybeOf(context);
    if (runtime == null) return const SizedBox.shrink();
    return ValueListenableBuilder<StoreSettings>(
      valueListenable: runtime.settings,
      builder: (context, settings, _) => StudioBundleBuilder(
        builder: (context, bundle) {
          if (!settings.ordersPaused && settings.checkoutEnabled) {
            return const SizedBox.shrink();
          }
          final message = settings.ordersPaused
              ? settings.pauseMessage.isNotEmpty
                    ? settings.pauseMessage
                    : bundle?.chrome['storePausedMessage'] as String? ??
                          'Orders are paused. You can still explore care essentials.'
              : 'Checkout is currently closed. You can still browse and save your favourites.';
          return SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: ExperienceThemeTokens.of(context).role('bg.raised'),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const ValueKey('store-policy-message'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class StudioUpdateBanner extends StatefulWidget {
  const StudioUpdateBanner({super.key});
  @override
  State<StudioUpdateBanner> createState() => _StudioUpdateBannerState();
}

class _StudioUpdateBannerState extends State<StudioUpdateBanner> {
  String? dismissed;
  @override
  Widget build(BuildContext context) {
    final value = StoreRuntime.maybeOf(context)?.versionCheck;
    if (value == null) return const SizedBox.shrink();
    return ValueListenableBuilder<AppVersionCheck>(
      valueListenable: value,
      builder: (context, check, _) {
        final identity = '${check.storeUrl}|${check.message}';
        if (check.status != AppUpdateStatus.updateAvailable ||
            dismissed == identity) {
          return const SizedBox.shrink();
        }
        return MaterialBanner(
          content: Text(
            check.message.isEmpty
                ? 'A new JIMMY WAX version is available.'
                : check.message,
          ),
          actions: [
            TextButton(
              onPressed: () => setState(() => dismissed = identity),
              child: const Text('Later'),
            ),
            if (ExpAction.fromJson({'type': 'url', 'url': check.storeUrl}) !=
                null)
              TextButton(
                onPressed: () => unawaited(
                  openExperienceAction(context, {
                    'type': 'url',
                    'url': check.storeUrl,
                  }),
                ),
                child: const Text('Update'),
              ),
          ],
        );
      },
    );
  }
}

class StudioProfileMenu extends StatelessWidget {
  const StudioProfileMenu({super.key, required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final section in const ['account', 'help', 'legal', 'custom'])
        if (items.any((item) => item['section'] == section)) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              section[0].toUpperCase() + section.substring(1),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final item in items.where(
                  (item) => item['section'] == section,
                ))
                  ListTile(
                    leading: Icon(studioIcon(item['icon'])),
                    title: Text(item['label'] as String? ?? ''),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: ExpAction.fromJson(item['action']) == null
                        ? null
                        : () => unawaited(
                            openExperienceAction(
                              context,
                              studioMap(item['action']),
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ],
    ],
  );
}

class StudioHelpContent extends StatelessWidget {
  const StudioHelpContent({super.key, required this.bundle});
  final ExperienceBundle bundle;
  @override
  Widget build(BuildContext context) {
    final help = studioMap(bundle.chrome['help']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (help['faqGroupId'] is String)
          StorePublishedBlocks(
            bundle: bundle,
            blocks: [
              ExpBlock(
                id: 'published-help-faq',
                type: 'app.faq',
                props: {
                  'title': 'How can we help?',
                  'groupId': help['faqGroupId'],
                },
              ),
            ],
          ),
        for (final entry in const [
          ('supportEmail', 'Email the store', 'mailto'),
          ('supportPhone', 'Call the store', 'tel'),
          ('whatsapp', 'WhatsApp support', 'whatsapp'),
        ])
          if (ExpAction.fromJson({'type': entry.$3, 'value': help[entry.$1]}) !=
              null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SurfaceCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text(entry.$2),
                  subtitle: Text(help[entry.$1] as String),
                  leading: Icon(
                    entry.$3 == 'mailto'
                        ? Icons.mail_outline
                        : Icons.phone_outlined,
                  ),
                  onTap: () => unawaited(
                    openExperienceAction(context, {
                      'type': entry.$3,
                      'value': help[entry.$1],
                    }),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
