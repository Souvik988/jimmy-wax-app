import 'dart:async';
import 'dart:convert';
import 'core/data/customer_services.dart';
import 'dart:io' show Platform;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'app/config/app_config.dart';
import 'core/data/api_client.dart';
import 'core/data/api_store_repository.dart';
import 'core/data/catalog.dart';
import 'core/data/experience.dart';
import 'core/data/experience_repository.dart';
import 'core/data/preview_store_repository.dart';
import 'core/data/reviews.dart';
import 'core/data/store_repository.dart';
import 'core/location/delivery_location.dart';
import 'core/location/location_controller.dart';
import 'core/location/location_provider.dart';
import 'core/location/ola_maps_client.dart';
import 'core/domain/cart.dart';
import 'core/errors/api_failure.dart';
import 'core/money/money.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_backdrop.dart';
import 'core/theme/app_radius.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_surface.dart';
import 'core/theme/app_type.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/product_card_style.dart';
import 'core/theme/experience_theme.dart';
import 'features/experience/experience_blocks.dart';
import 'features/experience/experience_scope.dart';
import 'features/experience/experience_media.dart';
import 'features/experience/experience_links.dart';
import 'core/ui/gold_button.dart';
import 'features/checkout/online_payment_screen.dart';
import 'core/ui/product_tile.dart';
import 'core/ui/premium_filter_sort_pill.dart';
import 'core/ui/app_motion.dart';
import 'core/ui/loading_skeleton.dart';
import 'core/ui/artwork_photo.dart';
import 'core/ui/shopping_feedback.dart';
import 'features/auth/phone_sign_in_screen.dart';
import 'features/catalog/category_experience.dart';
import 'features/home/testimonial_section.dart';
import 'features/home/care_ritual_section.dart';
import 'features/home/care_progress.dart';
import 'features/home/care_completion.dart';
import 'features/home/jimmy_wax_care_categories_section.dart';
import 'features/location/deliver_to_badge.dart';
import 'features/location/location_sheet.dart';
import 'features/mascot/mascot_view.dart';
import 'features/startup/splash_screen.dart';
import 'features/checkout/order_submission_overlay.dart';
import 'features/checkout/purchase_panel.dart';
import 'features/checkout/checkout_presentation.dart';
import 'features/orders/order_success_view.dart';
import 'features/orders/order_detail_view.dart';
import 'features/product_details/product_detail_sections.dart';
import 'package:share_plus/share_plus.dart';

export 'features/startup/splash_screen.dart' show SplashScreen;
part 'features/experience/store_experience_bridge.dart';
part 'features/orders/customer_orders.dart';
part 'features/account/customer_account.dart';

List<Product> products = sampleProducts;

Product? _catalogProductAt(int index) =>
    products.isEmpty ? null : products[index.clamp(0, products.length - 1)];

void addProductToCart(
  BuildContext context,
  ValueNotifier<List<Product>> cart,
  Product product, {
  int quantity = 1,
}) {
  if (!product.isAvailable) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This product is currently out of stock.')),
    );
    return;
  }
  if (quantity < 1) return;
  final alreadyInCart = cart.value
      .where(
        (item) => item.id == product.id && item.variantId == product.variantId,
      )
      .length;
  if (alreadyInCart + quantity > product.stockQuantity) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Only ${product.stockQuantity} available for this item.'),
      ),
    );
    return;
  }
  cart.value = [...cart.value, ...List<Product>.filled(quantity, product)];
  unawaited(HapticFeedback.lightImpact());
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  if (config.configurationError != null) {
    runApp(BackendConfigurationApp(error: config.configurationError));
    return;
  }
  PackageInfo? package;
  try {
    package = await PackageInfo.fromPlatform();
  } catch (_) {
    // Widget tests and unsupported hosts can omit platform package metadata.
  }
  final version = package?.version ?? '1.0.0';
  final build = int.tryParse(package?.buildNumber ?? '1') ?? 1;
  final experienceRepository = config.apiOrigin == null
      ? null
      : ExperienceRepository(
          origin: config.apiOrigin!,
          previewToken: config.previewToken,
          appVersion: '$version+$build',
          platform: experiencePlatform,
        );
  if (config.dataSource == DataSource.preview) {
    runApp(
      JimmyWaxApp(
        repository: PreviewStoreRepository(),
        demoHints: true,
        experienceRepository: experienceRepository,
        appVersion: version,
        appBuild: build,
      ),
    );
    return;
  }
  final origin = config.apiOrigin;
  if (config.dataSource != DataSource.expressApi || origin == null) {
    runApp(const BackendConfigurationApp());
    return;
  }
  try {
    final client = ApiClient(origin: origin, store: SecureTokenStore());
    await client
        .restore(); // signs the customer back in from the securely stored refresh token
    runApp(
      JimmyWaxApp(
        repository: ApiStoreRepository(client),
        demoHints: config.environment != AppEnvironment.production,
        experienceRepository: experienceRepository,
        appVersion: version,
        appBuild: build,
      ),
    );
  } catch (error) {
    runApp(BackendConfigurationApp(error: '$error'));
  }
}

class BackendConfigurationApp extends StatelessWidget {
  const BackendConfigurationApp({super.key, this.error});
  final String? error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'JIMMY WAX',
    theme: AppTheme.dark,
    debugShowCheckedModeBanner: false,
    builder: (context, child) =>
        AppBackdropHost(child: child ?? const SizedBox.shrink()),
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.gold,
                    size: 42,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Store backend is not configured',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'JIMMY WAX loads its catalog and customer data from the JIMMY WAX API. No demo catalog is shown in the production app. Start the backend and provide API_ORIGIN (for example http://10.0.2.2:8080 on the Android emulator) using --dart-define-from-file.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    SelectableText(
                      error!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class StoreRuntime extends InheritedWidget {
  const StoreRuntime({
    super.key,
    required this.repository,
    required this.addresses,
    required this.settings,
    this.location,
    this.demoHints = false,
    this.experience,
    this.cart,
    this.favorites,
    this.reviews,
    this.order,
    this.paymentMethod,
    this.openTab,
    this.apiOrigin,
    this.appBuild = 1,
    this.previewExperience = false,
    this.versionCheck,
    required super.child,
  });

  final StoreRepository repository;
  final ValueNotifier<List<Map<String, String>>> addresses;
  final ValueNotifier<StoreSettings> settings;
  final ValueNotifier<ExperienceBundle?>? experience;
  final ValueNotifier<List<Product>>? cart;
  final ValueNotifier<Set<String>>? favorites;
  final ProductReviewStore? reviews;
  final ValueNotifier<PurchaseOrder?>? order;
  final ValueNotifier<String>? paymentMethod;
  final ValueChanged<int>? openTab;
  final Uri? apiOrigin;
  final int appBuild;
  final bool previewExperience;
  final ValueNotifier<AppVersionCheck>? versionCheck;

  /// Delivery location (null in widget tests that do not need it).
  final LocationController? location;

  /// Development/preview builds show the demo phone and code under the sign-in
  /// fields. Always false in production.
  final bool demoHints;

  static StoreRuntime? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreRuntime>();

  @override
  bool updateShouldNotify(StoreRuntime oldWidget) =>
      repository != oldWidget.repository ||
      addresses != oldWidget.addresses ||
      settings != oldWidget.settings ||
      location != oldWidget.location ||
      experience != oldWidget.experience ||
      demoHints != oldWidget.demoHints;
}

bool requireSignedIn(BuildContext context, {required String action}) {
  final runtime = StoreRuntime.maybeOf(context);
  if (runtime == null || runtime.repository.isAuthenticated) return true;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('Sign in to $action.')));
  unawaited(openSignIn(context, runtime.repository));
  return false;
}

/// Opens the mobile-number sign-in flow (OTP). Email sign-in stays available
/// from its first screen. [openTab] lets the success screen jump to a shell
/// tab; it is only available when started from the store shell.
Future<void> openSignIn(
  BuildContext context,
  StoreRepository repository, {
  ValueChanged<int>? openTab,
}) => startPhoneSignIn(
  context,
  repository: repository,
  openTab: openTab,
  demoHint: StoreRuntime.maybeOf(context)?.demoHints == true
      ? 'Demo: 98000 00001 · code 123456'
      : null,
  openPolicy: (title, policyName) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) =>
          SetupRequiredPolicyScreen(title: title, policyName: policyName),
    ),
  ),
  onEmailInstead: () => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => StoreAuthScreen(repository: repository)),
  ),
);

/// Ordering needs a verified phone. Guests browse freely; at checkout they go
/// through the mobile-number + OTP flow and come straight back. Returns true
/// when the customer is (now) signed in.
Future<bool> ensureSignedInForCheckout(BuildContext context) async {
  final repository = StoreRuntime.maybeOf(context)?.repository;
  if (repository == null || repository.isAuthenticated) return true;
  await openSignIn(context, repository);
  return context.mounted && repository.isAuthenticated;
}

class JimmyWaxApp extends StatefulWidget {
  const JimmyWaxApp({
    super.key,
    required this.repository,
    this.location,
    this.demoHints = false,
    this.experienceRepository,
    this.appVersion = '1.0.0',
    this.appBuild = 1,
  });
  final StoreRepository repository;

  /// Injected in tests; production builds create one from the environment
  /// (`OLA_MAPS_API_KEY`).
  final LocationController? location;
  final bool demoHints;
  final ExperienceRepository? experienceRepository;
  final String appVersion;
  final int appBuild;
  @override
  State<JimmyWaxApp> createState() => _JimmyWaxAppState();
}

class _JimmyWaxAppState extends State<JimmyWaxApp> with WidgetsBindingObserver {
  /// The cinematic opening plays first; the store loads underneath it and the
  /// storefront appears only when both are done.
  bool splashDone = false;
  late final LocationController location =
      widget.location ??
      LocationController(
        ola: OlaMapsClient.fromEnvironment(),
        provider: const GeolocatorLocationProvider(),
      );
  bool loading = true;
  String? loadError;
  final cart = ValueNotifier<List<Product>>([]);
  final favorites = ValueNotifier<Set<String>>({});
  late final ProductReviewStore reviews = ProductReviewStore(
    submitter: widget.repository.submitReview,
  );
  final order = ValueNotifier<PurchaseOrder?>(null);
  final addresses = ValueNotifier<List<Map<String, String>>>([]);
  final paymentMethod = ValueNotifier<String>('Cash on Delivery');
  final userEmail = ValueNotifier<String?>(null);
  final notificationSettings = ValueNotifier<Map<String, bool>>({
    'Order status updates': true,
    'Offers and care tips': false,
  });
  final storeSettings = ValueNotifier<StoreSettings>(
    const StoreSettings(
      shippingFeePaise: 0,
      freeShippingThresholdPaise: null,
      codEnabled: false,
      codMaxOrderPaise: null,
      checkoutEnabled: false,
      checkoutPolicyConfirmed: false,
      deliveryEstimate: 'Delivery estimate unavailable',
    ),
  );
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<bool>? authSubscription;
  Future<void> pendingWrites = Future<void>.value();
  bool suppressPersistence = false;
  bool ready = false;
  bool _persistenceAttached = false;
  final versionCheck = ValueNotifier<AppVersionCheck>(const AppVersionCheck());
  final experience = ExperienceNotifier();
  final shellKey = GlobalKey<_StoreShellState>();
  Timer? _experienceTimer;
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<String>? _deepLinkSubscription;
  Map<String, dynamic>? _pendingDeepLink;
  bool _refreshing = false;
  DateTime? _lastSettingsRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    location.serviceability ??= widget.repository.checkServiceability;
    unawaited(_restoreExperience());
    unawaited(_restoreCatalog());
    _startRefreshTimer();
    _listenForDeepLinks();
    _bootstrap();
  }

  void _listenForDeepLinks() {
    // The plugin channel exists only on the two shipped mobile targets. This
    // also keeps desktop/widget-test hosts from reporting a MissingPlugin
    // exception during startup.
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      // app_links emits the cold-start link through this stream as well as
      // later intents. Subscribing once avoids opening the same destination
      // twice on a cold start.
      _deepLinkSubscription = _appLinks.stringLinkStream.listen(
        _receiveDeepLink,
        onError: (error, stackTrace) {},
      );
    } catch (_) {
      // A link listener is an enhancement. Store launch must remain reliable
      // on hosts where the platform channel is unavailable.
    }
  }

  void _receiveDeepLink(String raw) {
    final action = experienceActionForLink(raw);
    if (action == null) return;
    _pendingDeepLink = action;
    _drainDeepLink();
  }

  void _drainDeepLink() {
    final action = _pendingDeepLink;
    final shellContext = shellKey.currentContext;
    if (action == null ||
        !mounted ||
        !ready ||
        !splashDone ||
        shellContext == null) {
      return;
    }
    _pendingDeepLink = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (shellContext.mounted) {
        unawaited(openExperienceAction(shellContext, action));
      }
    });
  }

  Future<void> _restoreExperience() async {
    final repository = widget.experienceRepository;
    if (repository == null) return;
    final restored = await repository.restore();
    if (!mounted) return;
    experience.value = restored;
    await _refreshExperience();
  }

  void _startRefreshTimer() {
    _experienceTimer?.cancel();
    _experienceTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      unawaited(_refreshExperience());
      unawaited(_refreshStorePolicy());
    });
  }

  Future<void> _refreshExperience() async {
    if (_refreshing || widget.experienceRepository == null) return;
    _refreshing = true;
    try {
      final bundle = await widget.experienceRepository!.fetch();
      if (mounted) {
        if (identical(experience.value, bundle)) {
          experience
              .refreshVisibility(); // Scheduled visibility can change without a new release.
        } else {
          experience.value = bundle;
        }
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _refreshStorePolicy() async {
    if (_lastSettingsRefresh != null &&
        DateTime.now().difference(_lastSettingsRefresh!) <
            const Duration(seconds: 60)) {
      return;
    }
    _lastSettingsRefresh = DateTime.now();
    try {
      final settings = await widget.repository.fetchSettings();
      if (mounted) storeSettings.value = settings;
      await _checkVersion();
    } catch (_) {
      // Last-known settings remain; the server still enforces checkout policy.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startRefreshTimer();
      unawaited(_refreshExperience());
      unawaited(_refreshStorePolicy());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _experienceTimer?.cancel();
    }
  }

  void _finishSplash() {
    if (mounted && !splashDone) setState(() => splashDone = true);
    _drainDeepLink();
  }

  Future<void> _restoreCatalog() async {
    final repository = widget.repository;
    if (repository is! ApiStoreRepository) return;
    final cached = await repository.restoreCatalog();
    if (!mounted || ready || cached == null || cached.isEmpty) return;
    products = cached;
    setState(() {
      ready = true;
      loading = false;
    });
    _attachPersistence();
  }

  Future<void> _bootstrap() async {
    try {
      final results = await Future.wait([
        widget.repository.fetchCatalog(),
        widget.repository.fetchSettings().catchError(
          (Object _) => storeSettings.value,
        ),
        location.restore(),
      ]);
      final catalog = results.first as List<Product>;
      if (catalog.isEmpty) {
        throw const FormatException('The store catalog is empty.');
      }
      products = catalog;
      storeSettings.value = results[1] as StoreSettings;
      _lastSettingsRefresh = DateTime.now();
      unawaited(_checkVersion());
      try {
        await _applyUserSnapshot();
      } catch (_) {
        // Browsing a cached catalog remains available during an outage.
      }
      _attachPersistence();
      authSubscription = widget.repository.authChanges.listen((signedIn) async {
        if (!ready) return;
        if (signedIn) {
          await _applyUserSnapshot();
        } else {
          _clearUserSnapshot();
        }
      });
      if (!mounted) return;
      setState(() {
        ready = true;
        loading = false;
        loadError = null;
      });
      _drainDeepLink();
    } catch (error) {
      if (!mounted) return;
      if (ready) return;
      setState(() {
        loading = false;
        loadError = describeError(error);
      });
    }
  }

  /// Asks the backend whether this build is still supported. Failures never block the app.
  Future<void> _checkVersion() async {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => null,
    };
    if (platform == null) return;
    final result = await widget.repository.checkAppVersion(
      platform: platform,
      version: widget.appVersion,
    );
    if (!mounted) return;
    versionCheck.value = result;
  }

  /// Guest-to-account cart merge on sign-in: quantities add per variant, are
  /// capped by stock and the per-line limit, and unavailable lines stay
  /// visible (see [mergeGuestCart]).
  List<Product> _mergeGuestIntoAccount(
    List<Product> guest,
    List<Product> server,
  ) {
    final byVariant = {
      for (final p in products) p.variantId: p,
      for (final p in products)
        for (final variant in p.variants) variant.id: p.selectVariant(variant),
      for (final item in [...server, ...guest])
        if (!products.any((p) => p.id == item.id)) item.variantId: item,
    };
    List<CartLine> lines(List<Product> items) {
      final order = <String>[];
      final counts = <String, int>{};
      for (final item in items) {
        if (!counts.containsKey(item.variantId)) order.add(item.variantId);
        counts.update(item.variantId, (q) => q + 1, ifAbsent: () => 1);
      }
      return [
        for (final id in order)
          CartLine(
            productId: byVariant[id]?.id ?? id,
            variantId: id,
            quantity: counts[id]!,
          ),
      ];
    }

    final result = mergeGuestCart(
      guest: lines(guest),
      server: lines(server),
      stockByVariant: {
        for (final entry in byVariant.entries)
          entry.key: entry.value.stockQuantity,
      },
    );
    return [
      for (final line in result.lines)
        if (byVariant[line.variantId] case final product?)
          ...List<Product>.filled(line.quantity, product),
    ];
  }

  Future<void> _applyUserSnapshot() async {
    // Items added while signed out; empty on a cold start.
    final guestCart = List<Product>.of(cart.value);
    final snapshot = await widget.repository.loadUserData(products);
    suppressPersistence = true;
    final mergedCart = guestCart.isEmpty
        ? snapshot.cart
        : _mergeGuestIntoAccount(guestCart, snapshot.cart);
    cart.value = List.unmodifiable(mergedCart);
    final productById = {for (final product in products) product.id: product};
    favorites.value = {
      for (final id in snapshot.favoriteIds)
        if (productById[id] case final product?) product.name,
    };
    addresses.value = List.unmodifiable(snapshot.addresses);
    order.value = snapshot.latestOrder;
    paymentMethod.value = snapshot.paymentMethod;
    notificationSettings.value = Map.unmodifiable(
      snapshot.notificationSettings,
    );
    userEmail.value = snapshot.email;
    final reviewsByName = <String, List<ProductReview>>{};
    for (final (productId, review) in snapshot.reviews) {
      final product = productById[productId];
      if (product != null) {
        reviewsByName.putIfAbsent(product.name, () => []).add(review);
      }
    }
    reviews.replaceAll(reviewsByName);
    suppressPersistence = false;
    if (guestCart.isNotEmpty && widget.repository.isAuthenticated) {
      final toSave = List<Product>.unmodifiable(mergedCart);
      _queueWrite(() => widget.repository.replaceCart(toSave));
    }
  }

  void _clearUserSnapshot() {
    suppressPersistence = true;
    cart.value = [];
    favorites.value = {};
    addresses.value = [];
    order.value = null;
    userEmail.value = null;
    notificationSettings.value = {
      'Order status updates': true,
      'Offers and care tips': false,
    };
    paymentMethod.value = 'Cash on Delivery';
    reviews.replaceAll({});
    suppressPersistence = false;
  }

  void _attachPersistence() {
    if (_persistenceAttached) return;
    _persistenceAttached = true;
    cart.addListener(() {
      if (suppressPersistence || !ready || !widget.repository.isAuthenticated) {
        return;
      }
      final snapshot = List<Product>.unmodifiable(cart.value);
      _queueWrite(() => widget.repository.replaceCart(snapshot));
    });
    favorites.addListener(() {
      if (suppressPersistence || !ready || !widget.repository.isAuthenticated) {
        return;
      }
      final ids = products
          .where((product) => favorites.value.contains(product.name))
          .map((product) => product.id)
          .toSet();
      _queueWrite(() => widget.repository.replaceWishlist(ids));
    });
    notificationSettings.addListener(() {
      if (suppressPersistence || !ready || !widget.repository.isAuthenticated) {
        return;
      }
      _queueWrite(
        () => widget.repository.saveNotificationSettings(
          notificationSettings.value,
        ),
      );
    });
    paymentMethod.addListener(() {
      if (suppressPersistence || !ready || !widget.repository.isAuthenticated) {
        return;
      }
      _queueWrite(
        () => widget.repository.savePaymentMethod(paymentMethod.value),
      );
    });
  }

  void _queueWrite(Future<void> Function() write) {
    pendingWrites = pendingWrites.catchError((_) {}).then((_) async {
      try {
        await write();
      } catch (error) {
        messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              'Could not save your changes: ${describeError(error)}',
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _experienceTimer?.cancel();
    _deepLinkSubscription?.cancel();
    widget.experienceRepository?.close();
    experience.dispose();
    versionCheck.dispose();
    if (widget.location == null) location.dispose();
    authSubscription?.cancel();
    cart.dispose();
    favorites.dispose();
    reviews.dispose();
    order.dispose();
    addresses.dispose();
    paymentMethod.dispose();
    userEmail.dispose();
    notificationSettings.dispose();
    storeSettings.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<ExperienceBundle?>(
    valueListenable: experience,
    builder: (context, bundle, _) => MaterialApp(
      scaffoldMessengerKey: messengerKey,
      title: 'JIMMY WAX',
      theme: applyExperienceTheme(AppTheme.dark, bundle?.tokens ?? const {}),
      debugShowCheckedModeBanner: false,
      onUnknownRoute: (_) =>
          MaterialPageRoute<void>(builder: (_) => const GenericErrorScreen()),
      builder: (context, child) => StoreRuntime(
        repository: widget.repository,
        addresses: addresses,
        settings: storeSettings,
        location: location,
        demoHints: widget.demoHints,
        experience: experience,
        cart: cart,
        favorites: favorites,
        reviews: reviews,
        order: order,
        paymentMethod: paymentMethod,
        openTab: (index) => shellKey.currentState?._selectTab(index),
        apiOrigin: widget.experienceRepository?.origin,
        appBuild: widget.appBuild,
        previewExperience: widget.experienceRepository?.isPreview == true,
        versionCheck: versionCheck,
        child: ExperienceScope(
          bundle: bundle,
          child: AppBackdropHost(
            backgroundImage: studioBackdrop(bundle),
            active: !loading && splashDone,
            child: ValueListenableBuilder<AppVersionCheck>(
              valueListenable: versionCheck,
              builder: (context, check, _) =>
                  !loading &&
                      splashDone &&
                      check.status == AppUpdateStatus.forceUpdate
                  ? ForceUpdateScreen(check: check)
                  : child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
      home: !splashDone
          ? SplashScreen(onFinished: _finishSplash)
          : loading
          ? const StoreLoadingScreen()
          : loadError != null
          ? StoreLoadErrorScreen(message: loadError!, onRetry: _bootstrap)
          : StoreShell(
              key: shellKey,
              repository: widget.repository,
              cart: cart,
              favorites: favorites,
              reviews: reviews,
              order: order,
              addresses: addresses,
              paymentMethod: paymentMethod,
              notificationSettings: notificationSettings,
              userEmail: userEmail,
            ),
    ),
  );
}

/// Shown instead of the store when the operator has set a minimum version this build is below.
class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key, required this.check});
  final AppVersionCheck check;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.system_update,
                  size: 56,
                  color: AppColors.gold,
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Please update JIMMY WAX',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  check.message.isEmpty
                      ? 'This version is no longer supported. Please install the latest version from the store to continue.'
                      : check.message,
                  textAlign: TextAlign.center,
                ),
                if (check.storeUrl.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  if (ExpAction.fromJson({
                        'type': 'url',
                        'url': check.storeUrl,
                      }) !=
                      null)
                    GoldButton(
                      label: 'Update JIMMY WAX',
                      onTap: () async {
                        try {
                          await launchUrl(
                            Uri.parse(check.storeUrl),
                            mode: LaunchMode.externalApplication,
                          );
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'The store link could not be opened.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class StoreLoadingScreen extends StatelessWidget {
  const StoreLoadingScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: SafeArea(child: StorePageSkeleton(home: true)));
}

class StoreLoadErrorScreen extends StatelessWidget {
  const StoreLoadErrorScreen({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Store unavailable',
        body:
            'The live catalog could not be loaded. Check the backend connection and try again.\n\n$message',
        actionLabel: 'Retry',
        onAction: onRetry,
      ),
    ),
  );
}

class GenericErrorScreen extends StatelessWidget {
  const GenericErrorScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('JIMMY WAX'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: EmptyState(
        imageAsset: 'assets/runtime/states/jimmy_wax_generic_error_v01.webp',
        imageKey: 'generic-error-art',
        imageSemanticLabel:
            'A brass exclamation mark in a cognac leather medallion',
        title: 'Something went wrong',
        body: 'We couldn’t open that page. Return to the store and try again.',
        actionLabel: 'Return to Home',
        onAction: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
      ),
    ),
  );
}

class StoreShell extends StatefulWidget {
  const StoreShell({
    super.key,
    required this.repository,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.addresses,
    required this.paymentMethod,
    required this.notificationSettings,
    required this.userEmail,
  });
  final StoreRepository repository;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<List<Map<String, String>>> addresses;
  final ValueNotifier<String> paymentMethod;
  final ValueNotifier<Map<String, bool>> notificationSettings;
  final ValueNotifier<String?> userEmail;
  @override
  State<StoreShell> createState() => _StoreShellState();
}

class _StoreShellState extends State<StoreShell>
    with SingleTickerProviderStateMixin {
  int index = 0;
  String? _activeCategoryId;
  late final AnimationController _tabReveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _promptLocation());
  }

  /// First run only: once Home has settled, ask where to deliver. Browsing
  /// never waits on the answer.
  Future<void> _promptLocation() async {
    final controller = StoreRuntime.maybeOf(context)?.location;
    if (controller == null || !controller.shouldPrompt) return;
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted || !controller.shouldPrompt) return;
    await showLocationSheet(context, controller, firstRun: true);
  }

  void _selectTab(int value) {
    if (value == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => index = value);
    const BackdropLightNotification().dispatch(context);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _tabReveal.forward(from: 0);
      unawaited(HapticFeedback.selectionClick());
    } else {
      _tabReveal.value = 1;
    }
  }

  void _openCategory(String categoryId) {
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _activeCategoryId = categoryId;
      index = 1;
    });
    const BackdropLightNotification().dispatch(context);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _tabReveal.forward(from: 0);
      unawaited(HapticFeedback.selectionClick());
    } else {
      _tabReveal.value = 1;
    }
  }

  @override
  void dispose() {
    _tabReveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StudioBundleBuilder(
      builder: (context, bundle) => _buildShell(context, bundle),
    );
  }

  Widget _buildShell(BuildContext context, ExperienceBundle? bundle) {
    final pages = [
      HomeScreen(
        cart: widget.cart,
        favorites: widget.favorites,
        reviews: widget.reviews,
        order: widget.order,
        paymentMethod: widget.paymentMethod,
        openTab: _selectTab,
        openCategory: _openCategory,
      ),
      CategoryExperienceScreen(
        key: ValueKey('category-$_activeCategoryId'),
        initialCategoryId: _activeCategoryId,
        beforeNative: bundle == null
            ? null
            : StudioPageBlocks(pageKey: 'category'),
        products: products,
        cart: widget.cart,
        favorites: widget.favorites,
        onProductSelected: (context, product) => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(
              product: product,
              cart: widget.cart,
              favorites: widget.favorites,
              reviews: widget.reviews,
              order: widget.order,
              paymentMethod: widget.paymentMethod,
            ),
          ),
        ),
        onAddToCart: (context, product) {
          addProductToCart(context, widget.cart, product);
        },
        onToggleFavorite: (context, product) {
          if (!requireSignedIn(
            context,
            action: 'save items to your wishlist',
          )) {
            return;
          }
          final saved = {...widget.favorites.value};
          if (!saved.add(product.name)) saved.remove(product.name);
          widget.favorites.value = saved;
        },
      ),
      CartScreen(
        cart: widget.cart,
        order: widget.order,
        paymentMethod: widget.paymentMethod,
        onStartShopping: () => _selectTab(0),
      ),
      OrdersScreen(order: widget.order, openTab: _selectTab),
      AccountScreen(
        repository: widget.repository,
        cart: widget.cart,
        favorites: widget.favorites,
        addresses: widget.addresses,
        paymentMethod: widget.paymentMethod,
        notificationSettings: widget.notificationSettings,
        userEmail: widget.userEmail,
        openTab: _selectTab,
      ),
    ];
    return Scaffold(
      body: Column(
        children: [
          const StorePolicyNotice(),
          const StudioUpdateBanner(),
          Expanded(
            child: FadeTransition(
              opacity: _tabReveal.drive(CurveTween(curve: Curves.easeOutCubic)),
              child: IndexedStack(
                index: index,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    TickerMode(enabled: index == i, child: pages[i]),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ValueListenableBuilder<List<Product>>(
        valueListenable: widget.cart,
        builder: (_, items, _) =>
            bundle != null && studioTabs(bundle).isNotEmpty
            ? studioNavigationBar(context, bundle, index, items.length, (tab) {
                final target = studioTabIndex(tab['key']);
                final action = studioMap(tab['action']);
                if (action.isNotEmpty && action['type'] != 'none') {
                  unawaited(openExperienceAction(context, action));
                } else if (target != null) {
                  _selectTab(target);
                }
              })
            : NavigationBar(
                backgroundColor: AppColors.night.withValues(alpha: .94),
                selectedIndex: index,
                onDestinationSelected: _selectTab,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.grid_view_outlined),
                    selectedIcon: const Icon(Icons.grid_view),
                    tooltip: 'Categories',
                    // A short equivalent keeps this destination legible when large
                    // accessibility text cannot fit the five-column phone bar.
                    label:
                        MediaQuery.sizeOf(context).width < 600 &&
                            MediaQuery.textScalerOf(
                                  context,
                                ).scale(AppType.caption) >
                                20
                        ? 'Shop'
                        : 'Categories',
                  ),
                  NavigationDestination(
                    icon: CartBadge(count: items.length),
                    selectedIcon: CartBadge(count: items.length, filled: true),
                    label: 'Cart',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: 'Orders',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
    required this.openTab,
    this.openCategory,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  final ValueChanged<int> openTab;
  final ValueChanged<String>? openCategory;
  @override
  Widget build(BuildContext context) => StudioBundleBuilder(
    builder: (context, bundle) => bundle == null || bundle.home.isEmpty
        ? _builtIn(context)
        : StudioHomeScreen(bundle: bundle, openTab: openTab),
  );

  Widget _builtIn(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Builder(
                  builder: (context) {
                    final location = StoreRuntime.maybeOf(context)?.location;
                    return studioMap(
                                  ExperienceScope.maybeOf(
                                    context,
                                  )?.chrome['header'],
                                )['showDeliverTo'] !=
                                false &&
                            location != null &&
                            location.enabled
                        ? DeliverToBadge(controller: location)
                        : const SizedBox.shrink();
                  },
                ),
              ),
              IconButton(
                onPressed: () => openTab(2),
                icon: const Icon(Icons.shopping_bag_outlined),
                tooltip: 'Open cart',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            borderRadius: AppRadius.standard,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SearchScreen(cart: cart, favorites: favorites),
              ),
            ),
            child: SearchField(
              placeholder:
                  studioMap(
                        ExperienceScope.maybeOf(context)?.chrome['header'],
                      )['searchPlaceholder']
                      as String?,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ScrollReveal(
            child: HeroBanner(
              cart: cart,
              favorites: favorites,
              reviews: reviews,
              order: order,
              paymentMethod: paymentMethod,
            ),
          ),
          const SizedBox(height: 4),
          JimmyWaxCareCategoriesSection(
            onCategorySelected: openCategory ?? (_) => openTab(1),
          ),
          SectionHeading(
            title: 'Best Sellers',
            action: 'See all',
            onAction: () => openTab(1),
          ),
          Builder(
            builder: (context) {
              // Two cards plus a visible sliver of the third: the peek tells the
              // eye the row scrolls. Width follows the screen; height follows
              // the card's own content.
              final screen = MediaQuery.sizeOf(context).width;
              final cardWidth = (MediaQuery.textScalerOf(context).scale(16) > 24
                  ? (screen - 64).clamp(240.0, 320.0)
                  : ((screen - AppSpacing.md - AppSpacing.sm) / 2.15).clamp(
                      152.0,
                      200.0,
                    ));
              return SizedBox(
                height: ProductTile.extentFor(context, cardWidth),
                child: ListView.separated(
                  clipBehavior: Clip.none,
                  scrollDirection: Axis.horizontal,
                  itemCount: products.length.clamp(0, 3),
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, i) => SizedBox(
                    width: cardWidth,
                    child: ProductCard(
                      product: products[i],
                      cart: cart,
                      favorites: favorites,
                      reviews: reviews,
                      order: order,
                      paymentMethod: paymentMethod,
                    ),
                  ),
                ),
              );
            },
          ),
          const ScrollReveal(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(title: 'Why JIMMY WAX'),
                BenefitsRow(),
              ],
            ),
          ),
          const ScrollReveal(child: TestimonialSection()),
          const SizedBox(height: AppSpacing.xl),
          ScrollReveal(
            child: CareRitualSection(
              onShopCare: () => openTab(1),
              onOpenGuide: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CareGuideScreen(
                    cart: cart,
                    favorites: favorites,
                    reviews: reviews,
                    order: order,
                    paymentMethod: paymentMethod,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class CareGuideStep {
  const CareGuideStep({
    required this.title,
    required this.body,
    required this.asset,
    required this.semanticLabel,
  });
  final String title;
  final String body;
  final String asset;
  final String semanticLabel;
}

const _careGuideSteps = <CareGuideStep>[
  CareGuideStep(
    title: 'Clean the surface',
    body: 'Brush away dust, then wipe the leather with a clean, dry cloth.',
    asset: 'assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg',
    semanticLabel: 'Authentic JIMMY WAX care kit with cloth and brush',
  ),
  CareGuideStep(
    title: 'Apply a small amount',
    body: 'Dispense a little polish onto a soft cloth or applicator.',
    asset: 'assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg',
    semanticLabel: 'Twinkle Shine polish being applied to the yellow sponge',
  ),
  CareGuideStep(
    title: 'Spread evenly',
    body: 'Work over one small section at a time using light, even strokes.',
    asset: 'assets/runtime/education/twinkle_shine_apply_to_cloth_v01.jpg',
    semanticLabel: 'Twinkle Shine polish prepared on the microfiber cloth',
  ),
  CareGuideStep(
    title: 'Buff for shine',
    body: 'Use a clean, dry cloth to buff gently until the finish looks even.',
    asset: 'assets/runtime/products/jimmy_wax_black_shoe_care_v01.jpg',
    semanticLabel: 'Authentic JIMMY WAX black-shoe care scene',
  ),
];

class CareGuideScreen extends StatefulWidget {
  const CareGuideScreen({
    super.key,
    required this.cart,
    this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>>? favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;

  @override
  State<CareGuideScreen> createState() => _CareGuideScreenState();
}

class _CareGuideScreenState extends State<CareGuideScreen> {
  // Steps the customer has ticked off in this visit (not persisted).
  final done = <int>{};

  String? get nextStep {
    for (var i = 0; i < _careGuideSteps.length; i++) {
      if (!done.contains(i)) return _careGuideSteps[i].title;
    }
    return null;
  }

  void _toggleStep(int index) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      if (!done.remove(index)) done.add(index);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Leather care guide'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ClipRRect(
            borderRadius: AppRadius.large,
            child: Image.asset(
              'assets/runtime/products/jimmy_wax_brown_shoe_kit_v01.jpg',
              height: 190,
              fit: BoxFit.cover,
              semanticLabel: 'Authentic JIMMY WAX brown-shoe care kit',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Make every step shine',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'A simple four-step leather-care ritual. Follow the directions printed on your product packaging.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var index = 0; index < _careGuideSteps.length; index++) ...[
            _CareGuideStepCard(
              key: ValueKey('care-guide-step-${index + 1}'),
              number: index + 1,
              step: _careGuideSteps[index],
              done: done.contains(index),
              onToggle: () => _toggleStep(index),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          // Encouragement appears only at the milestone: every step ticked.
          if (done.length == _careGuideSteps.length)
            const ScrollReveal(
              child: CareCompletion(key: ValueKey('care-guide-complete')),
            ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CareProgress(
              completed: done.length,
              total: _careGuideSteps.length,
              nextStep: nextStep,
            ),
            const SizedBox(height: AppSpacing.sm),
            GoldButton(
              label: 'Shop Twinkle Shine Polish',
              onTap: products.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetailScreen(
                          product: products.first,
                          cart: widget.cart,
                          favorites: widget.favorites,
                          reviews: widget.reviews,
                          order: widget.order,
                          paymentMethod: widget.paymentMethod,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CareGuideStepCard extends StatelessWidget {
  const _CareGuideStepCard({
    super.key,
    required this.number,
    required this.step,
    required this.done,
    required this.onToggle,
  });
  final int number;
  final CareGuideStep step;
  final bool done;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    warm: true,
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: AppRadius.standard,
          child: Image.asset(
            step.asset,
            key: ValueKey('care-guide-image-$number'),
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: step.semanticLabel,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSwitcher(
                duration: AppMotion.duration(context, milliseconds: 220),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: CircleAvatar(
                  key: ValueKey(done),
                  radius: 16,
                  backgroundColor: done ? AppColors.champagne : AppColors.gold,
                  child: done
                      ? const Icon(
                          Icons.check,
                          color: AppColors.espresso,
                          size: 19,
                        )
                      : Text(
                          '$number',
                          style: const TextStyle(
                            color: AppColors.espresso,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(step.body),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton.icon(
                      key: ValueKey('care-guide-done-$number'),
                      onPressed: onToggle,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      icon: Icon(
                        done
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                      ),
                      label: Text(done ? 'Done' : 'Mark step done'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class HeroBanner extends StatefulWidget {
  const HeroBanner({
    super.key,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner> {
  List<_HeroCampaign> get campaigns => <_HeroCampaign>[
    _HeroCampaign(
      image:
          'assets/runtime/banners/jimmy_wax_home_hero_shine_that_lasts_v01.jpg',
      title: 'Shine\nThat Lasts',
      subtitle: 'Premium care for every step',
      product: _catalogProductAt(0),
      textInImage: true,
    ),
    _HeroCampaign(
      image:
          'assets/runtime/banners/jimmy_wax_home_hero_complete_leather_care_v01.jpg',
      title: 'Complete\nLeather Care',
      subtitle: 'Everything your shoes need',
      product: _catalogProductAt(2),
      textInImage: true,
    ),
    _HeroCampaign(
      image:
          'assets/runtime/banners/jimmy_wax_home_hero_restore_protect_shine_v01.jpg',
      title: 'Restore.\nProtect. Shine.',
      subtitle: 'Premium leather care',
      product: _catalogProductAt(3),
      textInImage: true,
    ),
    _HeroCampaign(
      image:
          'assets/runtime/banners/jimmy_wax_home_hero_premium_care_every_step_v01.jpg',
      title: 'Premium Care\nFor Every Step',
      subtitle: 'The complete shoe care ritual',
      product: _catalogProductAt(2),
      textInImage: true,
    ),
  ];

  final controller = PageController();
  int activePage = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        label: 'JIMMY WAX campaign carousel, slide ${activePage + 1} of 4',
        // The approved campaign art is 3:2 and carries its own headline, so the
        // frame follows the art's aspect ratio instead of cropping it.
        child: AspectRatio(
          aspectRatio: 3 / 2,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.hero,
              border: Border.all(color: AppColors.gold.withValues(alpha: .65)),
            ),
            clipBehavior: Clip.antiAlias,
            child: PageView.builder(
              key: const ValueKey('home-hero-carousel'),
              controller: controller,
              itemCount: campaigns.length,
              onPageChanged: (index) => setState(() => activePage = index),
              itemBuilder: (context, index) {
                final campaign = campaigns[index];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      campaign.image,
                      fit: BoxFit.cover,
                      semanticLabel:
                          '${campaign.title.replaceAll('\n', ' ')}. ${campaign.subtitle}',
                    ),
                    if (!campaign.textInImage)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.espresso.withValues(alpha: .96),
                              Colors.transparent,
                              AppColors.espresso.withValues(alpha: .18),
                            ],
                            stops: const [0, .64, 1],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!campaign.textInImage) ...[
                            Text(
                              campaign.title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontSize: 32, height: .95),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            SizedBox(
                              width: 148,
                              child: Text(
                                campaign.subtitle,
                                style: const TextStyle(
                                  fontSize: AppType.caption,
                                  color: AppColors.cream,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          GoldButton(
                            label: index == 0 ? 'Shop now' : 'Explore kit',
                            compact: true,
                            onTap: campaign.product == null
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailScreen(
                                        product: campaign.product!,
                                        cart: widget.cart,
                                        favorites: widget.favorites,
                                        reviews: widget.reviews,
                                        order: widget.order,
                                        paymentMethod: widget.paymentMethod,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(campaigns.length, (index) {
          final selected = activePage == index;
          return Semantics(
            button: true,
            selected: selected,
            label: 'Show campaign ${index + 1} of ${campaigns.length}',
            child: InkWell(
              key: ValueKey('home-hero-page-$index'),
              borderRadius: AppRadius.pill,
              onTap: () => controller.animateToPage(
                index,
                duration: AppMotion.duration(context, milliseconds: 280),
                curve: Curves.easeOutCubic,
              ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: AnimatedContainer(
                    duration: AppMotion.duration(context),
                    width: selected ? 18 : 6,
                    height: 5,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.gold
                          : AppColors.champagne.withValues(alpha: .32),
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    ],
  );
}

class _HeroCampaign {
  const _HeroCampaign({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.product,
    this.textInImage = false,
  });
  final String image;
  final String title;
  final String subtitle;
  final Product? product;
  final bool textInImage;
}

/// Master-pack "Categories" screen: a 2x2 grid of photographic category cards.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;

  static const entries = <(String, String, String)>[
    (
      'Leather Polish',
      'Polish',
      'assets/runtime/categories/jimmy_wax_category_polish_v01.jpg',
    ),
    (
      'Cleaning Kit',
      'Kits',
      'assets/runtime/categories/jimmy_wax_category_care_kit_v01.jpg',
    ),
    (
      'Accessories',
      'Accessories',
      'assets/runtime/categories/jimmy_wax_category_accessories_v01.jpg',
    ),
    (
      'Gift Pack',
      'Gift Pack',
      'assets/runtime/categories/jimmy_wax_category_gift_pack_v01.jpg',
    ),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          sliver: SliverToBoxAdapter(
            child: Text(
              'Categories',
              style: Theme.of(context).textTheme.titleLarge,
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
            delegate: SliverChildBuilderDelegate((context, i) {
              final entry = entries[i];
              return CategoryArtwork(
                label: entry.$1,
                asset: entry.$3,
                selected: false,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CatalogScreen(
                      cart: cart,
                      favorites: favorites,
                      reviews: reviews,
                      order: order,
                      paymentMethod: paymentMethod,
                      initialFilter: entry.$2,
                      title: entry.$1,
                    ),
                  ),
                ),
              );
            }, childCount: entries.length),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .8,
            ),
          ),
        ),
      ],
    ),
  );
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.initialFilter = 'All',
    this.title,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  final String initialFilter;
  final String? title;
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late String filter = widget.initialFilter;
  String sortOrder = 'Featured';
  RangeValues? priceRange;

  Future<void> _openPriceFilter(
    RangeValues fullRange,
    RangeValues currentRange,
  ) async {
    final selected = await showModalBottomSheet<RangeValues>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => PriceFilterSheet(
        minPrice: fullRange.start,
        maxPrice: fullRange.end,
        initialRange: currentRange,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      priceRange =
          selected.start <= fullRange.start && selected.end >= fullRange.end
          ? null
          : selected;
    });
  }

  Future<void> _openSortSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SortProductsSheet(selected: sortOrder),
    );
    if (!mounted || selected == null) return;
    setState(() => sortOrder = selected);
  }

  @override
  Widget build(BuildContext context) {
    final minimum = products
        .map((product) => product.price)
        .reduce((a, b) => a < b ? a : b)
        .minorUnits;
    final maximum = products
        .map((product) => product.price)
        .reduce((a, b) => a > b ? a : b)
        .minorUnits;
    // The slider works in whole rupees; filtering compares exact paise.
    final fullRange = RangeValues(
      (minimum ~/ 100).toDouble(),
      ((maximum + 99) ~/ 100).toDouble(),
    );
    final activeRange = priceRange ?? fullRange;
    final shown = products
        .where(
          (product) =>
              (filter == 'All' || product.category == filter) &&
              product.price.minorUnits >= (activeRange.start * 100).round() &&
              product.price.minorUnits <= (activeRange.end * 100).round(),
        )
        .toList();
    switch (sortOrder) {
      case 'Price: low to high':
        shown.sort((a, b) => a.price.compareTo(b.price));
      case 'Price: high to low':
        shown.sort((a, b) => b.price.compareTo(a.price));
      case 'Name: A–Z':
        shown.sort((a, b) => a.name.compareTo(b.name));
    }
    const chips = ['All', 'Polish', 'Kits', 'Accessories', 'Gift Pack'];
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Back',
                    ),
                    Expanded(
                      child: Text(
                        widget.title ?? 'All products',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => showSearch(
                        context: context,
                        delegate: ProductSearchDelegate(
                          widget.cart,
                          widget.favorites,
                        ),
                      ),
                      icon: const Icon(Icons.search),
                      tooltip: 'Search products',
                    ),
                    ValueListenableBuilder<List<Product>>(
                      valueListenable: widget.cart,
                      builder: (context, items, _) => IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(toolbarHeight: 48),
                                body: Builder(
                                  builder: (cartContext) => CartScreen(
                                    cart: widget.cart,
                                    order: widget.order,
                                    paymentMethod: widget.paymentMethod,
                                    onStartShopping: () =>
                                        Navigator.pop(cartContext),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                        icon: CartBadge(count: items.length),
                        tooltip: 'Open cart',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height:
                    (MediaQuery.textScalerOf(context).scale(14) * 1.4 + 24)
                        .clamp(48.0, double.infinity) +
                    16,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 8,
                  ),
                  itemCount: chips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => CatalogChip(
                    label: chips[i],
                    selected: filter == chips[i],
                    onTap: () => setState(() => filter = chips[i]),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                4,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      shown.length == 1 ? '1 item' : '${shown.length} items',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: AppType.caption,
                      ),
                    ),
                    PremiumFilterSortPill(
                      key: const ValueKey('catalog-price-filter'),
                      label: 'Filter',
                      icon: Icons.tune,
                      selected: priceRange != null,
                      semanticsLabel: 'Filter by price',
                      onPressed: () => _openPriceFilter(fullRange, activeRange),
                    ),
                    PremiumFilterSortPill(
                      key: const ValueKey('catalog-sort'),
                      label: _sortLabel(sortOrder),
                      icon: Icons.swap_vert,
                      selected: sortOrder != 'Featured',
                      semanticsLabel: 'Sort products',
                      onPressed: _openSortSheet,
                    ),
                  ],
                ),
              ),
            ),
            if (shown.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.tune,
                  title: 'No care found in this range',
                  body: 'Adjust the category or price filter to see products.',
                  actionLabel: 'Reset filters',
                  onAction: () => setState(() {
                    filter = 'All';
                    priceRange = null;
                    sortOrder = 'Featured';
                  }),
                ),
              )
            else
              SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final minimumCardWidth =
                      MediaQuery.textScalerOf(
                            context,
                          ).scale(AppType.bodySmall) >
                          24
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
                      (width -
                          AppSpacing.md * 2 -
                          AppSpacing.sm * (columns - 1)) /
                      columns;
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xxl,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: AppSpacing.sm,
                        crossAxisSpacing: AppSpacing.sm,
                        mainAxisExtent: ProductTile.extentFor(
                          context,
                          cardWidth,
                        ),
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => ProductCard(
                          product: shown[i],
                          cart: widget.cart,
                          favorites: widget.favorites,
                          reviews: widget.reviews,
                          order: widget.order,
                          paymentMethod: widget.paymentMethod,
                        ),
                        childCount: shown.length,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  String _sortLabel(String value) => switch (value) {
    'Price: low to high' => 'Price ↑',
    'Price: high to low' => 'Price ↓',
    'Name: A–Z' => 'A–Z',
    _ => 'Featured',
  };
}

class PriceFilterSheet extends StatefulWidget {
  const PriceFilterSheet({
    super.key,
    required this.minPrice,
    required this.maxPrice,
    required this.initialRange,
  });
  final double minPrice;
  final double maxPrice;
  final RangeValues initialRange;

  @override
  State<PriceFilterSheet> createState() => _PriceFilterSheetState();
}

class _PriceFilterSheetState extends State<PriceFilterSheet> {
  late RangeValues selectedRange = widget.initialRange;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by price',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '₹${selectedRange.start.round()} – ₹${selectedRange.end.round()}',
            style: const TextStyle(
              color: AppColors.champagne,
              fontWeight: FontWeight.w700,
            ),
          ),
          RangeSlider(
            values: selectedRange,
            min: widget.minPrice,
            max: widget.maxPrice,
            divisions: ((widget.maxPrice - widget.minPrice) / 50).round().clamp(
              1,
              100,
            ),
            labels: RangeLabels(
              '₹${selectedRange.start.round()}',
              '₹${selectedRange.end.round()}',
            ),
            onChanged: (range) => setState(() => selectedRange = range),
          ),
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  RangeValues(widget.minPrice, widget.maxPrice),
                ),
                child: const Text('Reset'),
              ),
              const Spacer(),
              GoldButton(
                label: 'Apply filters',
                onTap: () => Navigator.pop(context, selectedRange),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class SortProductsSheet extends StatelessWidget {
  const SortProductsSheet({super.key, required this.selected});
  final String selected;
  static const options = [
    'Featured',
    'Price: low to high',
    'Price: high to low',
    'Name: A–Z',
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              'Sort products',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final option in options)
            ListTile(
              title: Text(option),
              trailing: Icon(
                option == selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: option == selected ? AppColors.gold : AppColors.muted,
              ),
              onTap: () => Navigator.pop(context, option),
            ),
        ],
      ),
    ),
  );
}

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.cart,
    required this.order,
    required this.paymentMethod,
    required this.reviews,
    this.favorites,
    this.repository,
    this.addresses,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  final ProductReviewStore reviews;
  final ValueNotifier<Set<String>>? favorites;
  final StoreRepository? repository;
  final ValueNotifier<List<Map<String, String>>>? addresses;
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int quantity = 1;
  String? _selectedVariant;
  Product get _product {
    final base = widget.product;
    final option = base.variants
        .where((v) => v.id == _selectedVariant)
        .firstOrNull;
    return option == null ? base : base.selectVariant(option);
  }

  void _toggleFavorite() {
    if (!requireSignedIn(context, action: 'save items to your wishlist')) {
      return;
    }
    final favorites = widget.favorites;
    if (favorites == null) return;
    final next = {...favorites.value};
    if (!next.add(_product.name)) next.remove(_product.name);
    favorites.value = next;
  }

  Future<void> _shareProduct(BuildContext buttonContext) async {
    final renderBox = buttonContext.findRenderObject() as RenderBox?;
    final sharePositionOrigin = renderBox == null
        ? null
        : renderBox.localToGlobal(Offset.zero) & renderBox.size;
    final text =
        '${_product.name}\n${_product.subtitle}\n${_product.price} · JIMMY WAX';
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          title: _product.name,
          text: text,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
      if (!mounted || result.status != ShareResultStatus.unavailable) return;
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product details copied to clipboard')),
      );
    } catch (_) {
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product details copied to clipboard')),
      );
    }
  }

  Future<void> _buyNow() async {
    if (!_product.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This product is currently out of stock.'),
        ),
      );
      return;
    }
    if (!await ensureSignedInForCheckout(context)) return;
    if (!mounted) return;
    final checkoutCart = ValueNotifier<List<Product>>(
      List.filled(quantity, _product),
    );
    final runtime = StoreRuntime.maybeOf(context);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          cart: checkoutCart,
          order: widget.order,
          paymentMethod: widget.paymentMethod,
          total: _product.price.times(quantity),
          repository: widget.repository ?? runtime?.repository,
          addresses: widget.addresses ?? runtime?.addresses,
        ),
      ),
    );
    checkoutCart.dispose();
  }

  Future<void> _openReviews() {
    final runtime = StoreRuntime.maybeOf(context);
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ProductReviewsScreen(
          product: _product,
          reviewStore: widget.reviews,
          canSubmitReview:
              runtime == null || runtime.repository.isAuthenticated,
          requireSignIn: () =>
              requireSignedIn(context, action: 'write a review'),
        ),
      ),
    );
  }

  Widget _favoriteAction() {
    final favorites = widget.favorites;
    if (favorites == null) return const SizedBox.shrink();
    return ValueListenableBuilder<Set<String>>(
      valueListenable: favorites,
      builder: (context, saved, _) {
        final selected = saved.contains(_product.name);
        return WishlistButton(
          selected: selected,
          productName: _product.name,
          onPressed: _toggleFavorite,
          iconSize: 24,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => StudioBundleBuilder(
    builder: (context, bundle) =>
        _buildDetail(context, bundle?.page('product')),
  );

  Widget _buildDetail(BuildContext context, ExpPage? page) => Scaffold(
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: ProductCardStyle.espresso.withValues(alpha: .94),
            leading: BackButton(onPressed: () => Navigator.pop(context)),
            actions: [
              IconButton(
                onPressed: () => _shareProduct(context),
                icon: const Icon(Icons.ios_share_outlined),
                tooltip: 'Share',
              ),
              _favoriteAction(),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StudioPageBlocks(pageKey: 'product'),
                  if (page?.showsNativeSection('gallery') != false) ...[
                    ProductImageGallery(product: _product),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                      decoration: ProductCardStyle.decorationForContext(
                        context,
                        radius: const BorderRadius.vertical(
                          top: Radius.circular(32),
                          bottom: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _product.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(_product.subtitle),
                          if (RegExp(
                            r'\d+\s?ml',
                            caseSensitive: false,
                          ).hasMatch(_product.subtitle)) ...[
                            const SizedBox(height: AppSpacing.sm),
                            ProductMetaChip(
                              icon: Icons.straighten_outlined,
                              label: RegExp(
                                r'\d+\s?ml',
                                caseSensitive: false,
                              ).firstMatch(_product.subtitle)!.group(0)!,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          ProductReviewSummary(
                            product: _product,
                            reviewStore: widget.reviews,
                            onTap: _openReviews,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _product.isAvailable
                                ? 'In stock · ${_product.stockQuantity} available'
                                : 'Currently out of stock',
                            style: TextStyle(
                              color: _product.isAvailable
                                  ? AppColors.champagne
                                  : AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (_product.variants.length > 1)
                            DropdownButtonFormField<String>(
                              key: ValueKey(_product.variantId),
                              initialValue: _product.variantId,
                              decoration: const InputDecoration(
                                labelText: 'Choose a variant',
                              ),
                              items: _product.variants
                                  .map(
                                    (v) => DropdownMenuItem(
                                      value: v.id,
                                      child: Text(
                                        '${v.title} · ${v.price}${v.availableQuantity > 0 ? '' : ' · unavailable'}',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) => setState(() {
                                _selectedVariant = value;
                                quantity = 1;
                              }),
                            ),
                          PriceBlock(product: _product),
                          const SizedBox(height: AppSpacing.xl),
                          const ProductBenefitsRow(),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton(
                            key: const ValueKey('product-buy-now'),
                            onPressed: _product.isAvailable
                                ? () => unawaited(_buyNow())
                                : null,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              foregroundColor: AppColors.champagne,
                              side: BorderSide(
                                color: AppColors.gold.withValues(alpha: .75),
                              ),
                            ),
                            child: Text(
                              'Buy now · ${_product.price.times(quantity)}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (page?.showsNativeSection('description') != false) ...[
                    const DetailBlock(
                      title: 'About this product',
                      body: 'A considered JIMMY WAX care essential.',
                    ),
                    DetailBlock(
                      title: 'Product description',
                      body: _product.description ?? _product.subtitle,
                    ),
                  ],
                  if (page?.showsNativeSection('key_benefits') != false &&
                      _product.keyBenefits.isNotEmpty)
                    ProductBulletSection(
                      title: 'Key benefits',
                      items: _product.keyBenefits,
                    ),
                  if (page?.showsNativeSection('suitable_surfaces') != false)
                    DetailBlock(
                      title: 'Suitable surfaces',
                      body:
                          _product.suitableSurfaces ??
                          'Follow the directions supplied with this item and test a discreet area first.',
                    ),
                  if (page?.showsNativeSection('box_contents') != false)
                    DetailBlock(
                      title: "What's in the box",
                      body:
                          _product.boxContents ??
                          'Included items are shown in the supplied product photograph.',
                    ),
                  if (page?.showsNativeSection('info_card') != false)
                    ProductInformationCard(product: _product),
                  const SizedBox(height: AppSpacing.md),
                  if (page?.showsNativeSection('delivery_estimate') != false)
                    DeliveryEstimateCard(
                      estimate: StoreRuntime.maybeOf(
                        context,
                      )?.settings.value.deliveryEstimate,
                    ),
                  const SizedBox(height: AppSpacing.md),
                  if (products.isNotEmpty &&
                      _product.name == products.first.name) ...[
                    const DetailBlock(
                      title: 'How to use',
                      body:
                          '1. Clean the surface  •  2. Apply a small amount  •  3. Spread evenly  •  4. Buff for shine',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 118,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: const [
                          GuideThumb(
                            asset:
                                'assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg',
                            label: 'Apply',
                          ),
                          SizedBox(width: 12),
                          GuideThumb(
                            asset:
                                'assets/runtime/education/twinkle_shine_apply_to_cloth_v01.jpg',
                            label: 'Buff',
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CareGuideScreen(
                            cart: widget.cart,
                            favorites: widget.favorites,
                            reviews: widget.reviews,
                            order: widget.order,
                            paymentMethod: widget.paymentMethod,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_outlined),
                      label: const Text('View full care guide'),
                    ),
                  ],
                  if (page?.showsNativeSection('reviews') != false)
                    ProductReviewPreview(
                      product: _product,
                      reviewStore: widget.reviews,
                      onOpen: _openReviews,
                    ),
                  const SizedBox(height: AppSpacing.md),
                  if (page?.showsNativeSection('related') != false)
                    RelatedProductsSection(
                      products: products
                          .where((product) => product.name != _product.name)
                          .toList(),
                      cart: widget.cart,
                      favorites: widget.favorites,
                      onOpen: (product) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            product: product,
                            cart: widget.cart,
                            favorites: widget.favorites,
                            reviews: widget.reviews,
                            order: widget.order,
                            paymentMethod: widget.paymentMethod,
                            repository: StoreRuntime.maybeOf(
                              context,
                            )?.repository,
                            addresses: StoreRuntime.maybeOf(context)?.addresses,
                          ),
                        ),
                      ),
                      onAdd: (product) =>
                          addProductToCart(context, widget.cart, product),
                      onToggleFavorite: widget.favorites == null
                          ? null
                          : (product) {
                              if (!requireSignedIn(
                                context,
                                action: 'save items to your wishlist',
                              )) {
                                return;
                              }
                              final next = {...widget.favorites!.value};
                              if (!next.add(product.name)) {
                                next.remove(product.name);
                              }
                              widget.favorites!.value = next;
                            },
                    ),
                  const SizedBox(height: AppSpacing.md),
                  if (page?.showsNativeSection('pairings') != false)
                    FrequentlyBoughtTogetherSection(
                      product: _product,
                      suggestions: products
                          .where((product) => product.name != _product.name)
                          .take(2)
                          .toList(),
                      cart: widget.cart,
                    ),
                  const SizedBox(height: 92),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    bottomSheet: SafeArea(
      top: false,
      child: Container(
        color: ProductCardStyle.espresso.withValues(alpha: .97),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          12,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            QuantityStepper(
              value: quantity,
              max: _product.stockQuantity,
              onChanged: (v) => setState(() => quantity = v),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GoldButton(
                expand: true,
                outline: true,
                shine: true,
                label: _product.isAvailable ? 'Add to Cart' : 'Out of stock',
                onTap: _product.isAvailable
                    ? () {
                        addProductToCart(
                          context,
                          widget.cart,
                          _product,
                          quantity: quantity,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Added to your cart')),
                        );
                      }
                    : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProductImageGallery extends StatefulWidget {
  const ProductImageGallery({super.key, required this.product});
  final Product product;

  @override
  State<ProductImageGallery> createState() => _ProductImageGalleryState();
}

class _ProductImageGalleryState extends State<ProductImageGallery> {
  late final PageController _pageController;
  int _activeIndex = 0;

  List<String> get _images => widget.product.gallery.isEmpty
      ? [widget.product.asset]
      : widget.product.gallery;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openFullScreen() async {
    final selectedIndex = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => FullScreenProductGallery(
          productName: widget.product.name,
          images: _images,
          initialIndex: _activeIndex,
        ),
      ),
    );
    if (!mounted || selectedIndex == null) return;
    _pageController.jumpToPage(selectedIndex);
    setState(() => _activeIndex = selectedIndex);
  }

  void _selectImage(int index) {
    _pageController.animateToPage(
      index,
      duration: AppMotion.duration(context, milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: AppRadius.large,
        child: AspectRatio(
          aspectRatio: 1.13,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                key: const ValueKey('product-gallery-pages'),
                controller: _pageController,
                itemCount: _images.length,
                onPageChanged: (index) => setState(() => _activeIndex = index),
                itemBuilder: (context, index) => ColoredBox(
                  color: AppColors.espresso,
                  child: experienceImage(
                    _images[index],
                    key: ValueKey('product-gallery-image-$index'),
                    fit: BoxFit.contain,
                    cacheWidth: 1080,
                    semanticLabel:
                        '${widget.product.name}, image ${index + 1} of ${_images.length}',
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: _GalleryBadge(
                  label: '${_activeIndex + 1} / ${_images.length}',
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Material(
                  color: AppColors.espresso.withValues(alpha: .78),
                  shape: const CircleBorder(),
                  child: IconButton(
                    key: const ValueKey('open-product-gallery'),
                    tooltip: 'View product images full screen',
                    onPressed: _openFullScreen,
                    icon: const Icon(Icons.fullscreen_rounded),
                    color: AppColors.cream,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (_images.length > 1) ...[
        const SizedBox(height: AppSpacing.sm),
        ProductGalleryThumbnails(
          images: _images,
          productName: widget.product.name,
          activeIndex: _activeIndex,
          onSelected: _selectImage,
        ),
      ],
    ],
  );
}

class FullScreenProductGallery extends StatefulWidget {
  const FullScreenProductGallery({
    super.key,
    required this.productName,
    required this.images,
    this.initialIndex = 0,
  });

  final String productName;
  final List<String> images;
  final int initialIndex;

  @override
  State<FullScreenProductGallery> createState() =>
      _FullScreenProductGalleryState();
}

class _FullScreenProductGalleryState extends State<FullScreenProductGallery> {
  late final PageController _pageController;
  late int _activeIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _activeIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop(_activeIndex);

  void _selectImage(int index) => _pageController.animateToPage(
    index,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.espresso,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('close-product-gallery'),
                  tooltip: 'Close image viewer',
                  onPressed: _close,
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 12),
                _GalleryBadge(
                  label: '${_activeIndex + 1} / ${widget.images.length}',
                  key: const ValueKey('fullscreen-gallery-page-count'),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              key: const ValueKey('fullscreen-product-gallery-pages'),
              controller: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _activeIndex = index),
              itemBuilder: (context, index) => ColoredBox(
                color: AppColors.espresso,
                child: Center(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 3,
                    child: experienceImage(
                      widget.images[index],
                      key: ValueKey('fullscreen-product-gallery-image-$index'),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      cacheWidth: 1440,
                      semanticLabel:
                          '${widget.productName}, image ${index + 1} of ${widget.images.length}',
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.images.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: ProductGalleryThumbnails(
                images: widget.images,
                productName: widget.productName,
                activeIndex: _activeIndex,
                onSelected: _selectImage,
              ),
            ),
        ],
      ),
    ),
  );
}

class ProductGalleryThumbnails extends StatelessWidget {
  const ProductGalleryThumbnails({
    super.key,
    required this.images,
    required this.productName,
    required this.activeIndex,
    required this.onSelected,
  });

  final List<String> images;
  final String productName;
  final int activeIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 66,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: images.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final selected = index == activeIndex;
        return Semantics(
          button: true,
          label: 'Show image ${index + 1} of $productName',
          selected: selected,
          child: Material(
            color: AppColors.surface,
            borderRadius: AppRadius.small,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('product-gallery-thumbnail-$index'),
              onTap: () => onSelected(index),
              child: Container(
                width: 92,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.small,
                  border: Border.all(
                    color: selected ? AppColors.gold : AppColors.softSurface,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: AppRadius.small,
                  child: experienceImage(
                    images[index],
                    fit: BoxFit.cover,
                    cacheWidth: 240,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _GalleryBadge extends StatelessWidget {
  const _GalleryBadge({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.espresso.withValues(alpha: .82),
      borderRadius: AppRadius.pill,
      border: Border.all(color: AppColors.gold.withValues(alpha: .45)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.cream,
        fontSize: AppType.caption,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Re-applies the status-bar inset to a tab body whose empty state runs
/// edge to edge under the status bar.
class _TopInset extends StatelessWidget {
  const _TopInset({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
    child: child,
  );
}

class CartScreen extends StatelessWidget {
  const CartScreen({
    super.key,
    required this.cart,
    required this.order,
    required this.paymentMethod,
    required this.onStartShopping,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  final VoidCallback onStartShopping;
  Widget _emptyCart() => MascotEmptyState(
    art: MascotSceneArt.emptyCart,
    artKey: 'empty-cart-art',
    title: 'Your Cart is Empty',
    body: 'Add your first shoe-care essential and bring back the shine.',
    actionLabel: 'Start Shopping',
    onAction: onStartShopping,
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ValueListenableBuilder<List<Product>>(
      valueListenable: cart,
      builder: (context, items, _) {
        if (items.isEmpty) {
          return StudioBundleBuilder(
            builder: (context, bundle) =>
                bundle?.page('cart')?.blocks.isNotEmpty == true
                ? SingleChildScrollView(
                    child: Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: StudioPageBlocks(pageKey: 'cart'),
                        ),
                        SizedBox(
                          height: MediaQuery.sizeOf(context).height * .72,
                          child: _emptyCart(),
                        ),
                      ],
                    ),
                  )
                : _emptyCart(),
          );
        }
        final quantities = <String, int>{};
        final cartProducts = <Product>[];
        String lineKey(Product product) => '${product.id}:${product.variantId}';
        for (final item in items) {
          quantities.update(
            lineKey(item),
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          if (!cartProducts.any(
            (product) => lineKey(product) == lineKey(item),
          )) {
            cartProducts.add(item);
          }
        }
        final total = Money.sum(items.map((item) => item.price));
        final runtime = StoreRuntime.maybeOf(context);
        final settings = runtime?.settings.value;
        final shipping = settings?.shippingFor(total) ?? const Money.zero();
        return _TopInset(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'My Cart (${items.length})',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => cart.value = [],
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Clear cart',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  children: [
                    const StudioPageBlocks(pageKey: 'cart'),
                    for (final product in cartProducts)
                      CartItem(
                        product: product,
                        quantity: quantities[lineKey(product)]!,
                        onQuantityChanged: (quantity) {
                          final copy = items
                              .where(
                                (item) => lineKey(item) != lineKey(product),
                              )
                              .toList();
                          copy.addAll(List.filled(quantity, product));
                          cart.value = copy;
                        },
                        remove: () => cart.value = items
                            .where((item) => lineKey(item) != lineKey(product))
                            .toList(),
                      ),
                    const CouponTile(),
                    SummaryCard(
                      total: total,
                      shipping: shipping,
                      codFee:
                          settings?.codFeeFor('Cash on Delivery') ??
                          const Money.zero(),
                      gstRateBps: settings?.gstRateBps ?? 0,
                      gstIncluded: settings?.taxInclusive ?? true,
                    ),
                    if (settings?.canCheckout != true)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                        child: Text(
                          'Ordering opens after the store confirms stock, shipping and payment policies.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: AppType.caption,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label: settings?.canCheckout == true
                            ? 'Proceed to Checkout'
                            : 'Checkout unavailable',
                        onTap: settings?.canCheckout == true
                            ? () async {
                                // Guests sign in with their phone only now.
                                if (!await ensureSignedInForCheckout(context)) {
                                  return;
                                }
                                if (!context.mounted) return;
                                unawaited(
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CheckoutScreen(
                                        cart: cart,
                                        order: order,
                                        paymentMethod: paymentMethod,
                                        onContinueShopping: onStartShopping,
                                        // The guest cart may have merged with
                                        // the account's during sign-in.
                                        total: Money.sum(
                                          cart.value.map((item) => item.price),
                                        ),
                                        repository: runtime?.repository,
                                        addresses: runtime?.addresses,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.order,
    required this.paymentMethod,
    required this.total,
    this.repository,
    this.addresses,
    this.onContinueShopping,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  final Money total;
  final StoreRepository? repository;
  final ValueNotifier<List<Map<String, String>>>? addresses;
  final VoidCallback? onContinueShopping;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int stage = 0;
  bool placingOrder = false;
  String? orderError;
  final reviewScroll = ScrollController();
  final addressForm = GlobalKey<FormState>();
  final deliveryAddress = <String, String>{};
  bool _seededFromLocation = false;
  CouponApplication? coupon;

  @override
  void initState() {
    super.initState();
    // Every checkout starts without a coupon, so a code left on the server cart from an earlier visit
    // can never change the total behind the customer's back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final repository =
          widget.repository ?? StoreRuntime.maybeOf(context)?.repository;
      if (repository != null && repository.isAuthenticated) {
        repository.removeCoupon().catchError((_) {});
      }
    });
  }

  Money _shipping(BuildContext context) => coupon?.freeShipping == true
      ? const Money.zero()
      : (StoreRuntime.maybeOf(
              context,
            )?.settings.value.shippingFor(widget.total) ??
            const Money.zero());

  Money _payable(BuildContext context) =>
      widget.total -
      (coupon?.discount ?? const Money.zero()) +
      _shipping(context) +
      (StoreRuntime.maybeOf(
            context,
          )?.settings.value.codFeeFor(widget.paymentMethod.value) ??
          const Money.zero());

  Future<String?> _applyCoupon(String code) async {
    final repository =
        widget.repository ?? StoreRuntime.maybeOf(context)?.repository;
    if (repository == null) return 'Store connection is unavailable.';
    if (!repository.isAuthenticated) return 'Sign in to use a coupon.';
    try {
      final applied = await repository.applyCoupon(
        code,
        List.unmodifiable(widget.cart.value),
      );
      if (mounted) setState(() => coupon = applied);
      return null;
    } catch (error) {
      return describeError(error);
    }
  }

  Future<void> _removeCoupon() async {
    final repository =
        widget.repository ?? StoreRuntime.maybeOf(context)?.repository;
    try {
      await repository?.removeCoupon();
    } catch (_) {}
    if (mounted) setState(() => coupon = null);
  }

  @override
  void dispose() {
    reviewScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seededFromLocation) return;
    _seededFromLocation = true;
    // The area the customer already chose saves typing three fields. They
    // remain editable, and nothing is overwritten once the form has values.
    final area = StoreRuntime.maybeOf(context)?.location?.current;
    if (area != null && area.hasPin) {
      if (area.city.isNotEmpty) {
        deliveryAddress.putIfAbsent('city', () => area.city);
      }
      if (area.state.isNotEmpty) {
        deliveryAddress.putIfAbsent('state', () => area.state);
      }
      deliveryAddress.putIfAbsent('pin', () => area.pin);
    }
  }

  Future<void> _placeOrder() async {
    if (placingOrder) return;
    final runtime = StoreRuntime.maybeOf(context);
    final repository = widget.repository ?? runtime?.repository;
    if (repository == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store connection is unavailable.')),
      );
      return;
    }
    if (!repository.isAuthenticated) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => StoreAuthScreen(repository: repository),
        ),
      );
      return;
    }
    if (runtime != null && runtime.settings.value.ordersPaused) {
      final note = runtime.settings.value.pauseMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            note.isEmpty
                ? 'Orders are paused for a short while. Please try again soon.'
                : note,
          ),
        ),
      );
      return;
    }
    if (runtime != null && !runtime.settings.value.canCheckout) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Checkout is not enabled by the store yet.'),
        ),
      );
      return;
    }
    setState(() {
      placingOrder = true;
      orderError = null;
    });
    try {
      final address = await repository.saveAddress(deliveryAddress);
      final savedAddresses = widget.addresses ?? runtime?.addresses;
      final nextAddresses = [...?savedAddresses?.value];
      final existing = nextAddresses.indexWhere(
        (item) => item['id'] == address['id'],
      );
      if (existing == -1) {
        nextAddresses.add(address);
      } else {
        nextAddresses[existing] = address;
      }
      savedAddresses?.value = List.unmodifiable(nextAddresses);
      final created = await repository.placeOrder(
        addressId: address['id']!,
        paymentMethod: widget.paymentMethod.value,
        cart: List.unmodifiable(widget.cart.value),
        catalog: List.unmodifiable(products),
      );
      if (created.paymentPending) {
        // Online payment: the order exists and holds the stock; it only counts once the SERVER confirms the payment.
        final payments = onlinePaymentsOf(repository);
        if (payments == null) {
          throw const FormatException('Online payment is not available.');
        }
        if (!mounted) return;
        final paid = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                OnlinePaymentScreen(payments: payments, order: created),
          ),
        );
        if (paid != true) {
          if (!mounted) return;
          setState(() {
            orderError =
                'Payment was not completed. Your items stay reserved for a short while; place the order again to retry.';
          });
          return;
        }
      }
      widget.order.value = created;
      widget.cart.value = [];
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(
            order: created,
            onContinueShopping: widget.onContinueShopping,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        orderError = 'Order could not be placed: ${describeError(error)}';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !reviewScroll.hasClients) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          reviewScroll.jumpTo(0);
        } else {
          reviewScroll.animateTo(
            0,
            duration: AppMotion.duration(context),
            curve: Curves.easeOutCubic,
          );
        }
      });
    } finally {
      if (mounted) setState(() => placingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: stage == 0 && !placingOrder,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && stage > 0 && !placingOrder) setState(() => stage--);
    },
    child: OrderSubmissionOverlay(
      submitting: placingOrder,
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Text(
            'Checkout',
            style: TextStyle(
              fontFamily: stage == 2 ? 'JimmyEditorial' : null,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: Colors.transparent,
          leading: BackButton(
            onPressed: placingOrder
                ? null
                : () {
                    if (stage > 0) {
                      setState(() => stage--);
                    } else {
                      Navigator.pop(context);
                    }
                  },
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CheckoutProgress(stage: stage),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(stage),
                    duration: AppMotion.duration(context, milliseconds: 240),
                    tween: Tween(begin: 0, end: 1),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 6 * (1 - value)),
                        child: child,
                      ),
                    ),
                    child: switch (stage) {
                      0 => AddressStage(
                        formKey: addressForm,
                        initialValues: deliveryAddress,
                        onFieldChanged: (key, value) =>
                            deliveryAddress[key] = value,
                      ),
                      1 => PaymentStage(
                        selected: widget.paymentMethod.value,
                        couponCard: CouponCard(
                          applied: coupon,
                          onApply: _applyCoupon,
                          onRemove: _removeCoupon,
                          light: true,
                        ),
                        onChanged: (value) => setState(() {
                          widget.paymentMethod.value = value;
                        }),
                      ),
                      _ => CheckoutReview(
                        scrollController: reviewScroll,
                        errorMessage: orderError,
                        total: widget.total,
                        shipping: _shipping(context),
                        discount: coupon?.discount ?? const Money.zero(),
                        couponCard: CouponCard(
                          applied: coupon,
                          onApply: _applyCoupon,
                          onRemove: _removeCoupon,
                        ),
                        codFee:
                            StoreRuntime.maybeOf(context)?.settings.value
                                .codFeeFor(widget.paymentMethod.value) ??
                            const Money.zero(),
                        gstRateBps:
                            StoreRuntime.maybeOf(
                              context,
                            )?.settings.value.gstRateBps ??
                            0,
                        gstIncluded:
                            StoreRuntime.maybeOf(
                              context,
                            )?.settings.value.taxInclusive ??
                            true,
                        address: deliveryAddress,
                        payment: widget.paymentMethod.value,
                        items: widget.cart.value,
                        onEditAddress: () => setState(() => stage = 0),
                        onEditPayment: () => setState(() => stage = 1),
                      ),
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GoldButton(
                  shine: true,
                  expand: true,
                  pill: true,
                  cornerRadius: 20,
                  trailingIcon: Icons.arrow_forward,
                  label: stage == 0
                      ? 'Continue to payment'
                      : stage == 1
                      ? 'Continue to review'
                      : placingOrder
                      ? 'Placing order…'
                      : 'Place order · ${_payable(context)}',
                  onTap: placingOrder
                      ? null
                      : () {
                          if (stage == 0 &&
                              !(addressForm.currentState?.validate() ??
                                  false)) {
                            return;
                          }
                          if (stage < 2) {
                            FocusScope.of(context).unfocus();
                            setState(() => stage += 1);
                          } else {
                            _placeOrder();
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.repository,
    required this.cart,
    required this.favorites,
    required this.addresses,
    required this.paymentMethod,
    required this.notificationSettings,
    required this.userEmail,
    required this.openTab,
  });
  final StoreRepository repository;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ValueNotifier<List<Map<String, String>>> addresses;
  final ValueNotifier<String> paymentMethod;
  final ValueNotifier<Map<String, bool>> notificationSettings;
  final ValueNotifier<String?> userEmail;
  final ValueChanged<int> openTab;
  @override
  Widget build(BuildContext context) => StudioBundleBuilder(
    builder: (context, bundle) => _buildAccount(context, bundle),
  );

  Widget _buildAccount(
    BuildContext context,
    ExperienceBundle? bundle,
  ) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text('My Account', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.lg),
        ValueListenableBuilder<String?>(
          valueListenable: userEmail,
          builder: (context, email, _) => SurfaceCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.elevated,
                child: Icon(Icons.person_outline, color: AppColors.champagne),
              ),
              title: Text(
                email ?? 'Welcome to JIMMY WAX',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                email == null
                    ? 'Sign in to sync your cart, wishlist and orders'
                    : 'Your account and store preferences are synced',
              ),
              trailing: TextButton(
                onPressed: () async {
                  if (email == null) {
                    await openSignIn(context, repository, openTab: openTab);
                  } else {
                    try {
                      await repository.signOut();
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Could not sign out: ${describeError(error)}',
                          ),
                        ),
                      );
                    }
                  }
                },
                child: Text(email == null ? 'Sign in' : 'Sign out'),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (repository is CustomerServices) ...[
          ListTile(
            leading: const Icon(Icons.manage_accounts),
            title: const Text('Account & data'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CustomerAccountScreen(repository: repository),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notification inbox'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CustomerNotificationScreen(
                  service: repository as CustomerServices,
                  preferences: notificationSettings,
                ),
              ),
            ),
          ),
        ],
        if (bundle?.navigation['profileMenu'] is List)
          StudioProfileMenu(
            items: (bundle!.navigation['profileMenu'] as List)
                .whereType<Map>()
                .map(studioMap)
                .toList(),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.large,
              border: Border.all(color: AppColors.softSurface),
            ),
            child: Column(
              children: [
                for (final item in const [
                  (Icons.receipt_long_outlined, 'My Orders'),
                  (Icons.location_on_outlined, 'My Addresses'),
                  (Icons.favorite_border, 'Wishlist'),
                  (Icons.credit_card_outlined, 'Payment Methods'),
                  (Icons.notifications_none, 'Notifications'),
                  (Icons.help_outline, 'Help & Support'),
                  (Icons.info_outline, 'About JIMMY WAX'),
                  (Icons.description_outlined, 'Terms'),
                  (Icons.privacy_tip_outlined, 'Privacy'),
                ])
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Icon(item.$1, color: AppColors.champagne),
                    title: Text(item.$2),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: switch (item.$2) {
                      'My Orders' => () => openTab(3),
                      'My Addresses' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SavedAddressesScreen(addresses: addresses),
                        ),
                      ),
                      'Wishlist' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WishlistScreen(
                            cart: cart,
                            favorites: favorites,
                            openTab: openTab,
                          ),
                        ),
                      ),
                      'Payment Methods' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PaymentPreferencesScreen(
                            paymentMethod: paymentMethod,
                          ),
                        ),
                      ),
                      'Notifications' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotificationPreferencesScreen(
                            settings: notificationSettings,
                          ),
                        ),
                      ),
                      'Help & Support' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HelpSupportScreen(openTab: openTab),
                        ),
                      ),
                      'About JIMMY WAX' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AboutBrandScreen(),
                        ),
                      ),
                      'Terms' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SetupRequiredPolicyScreen(
                            title: 'Terms',
                            policyName: 'Terms of Service',
                          ),
                        ),
                      ),
                      'Privacy' => () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SetupRequiredPolicyScreen(
                            title: 'Privacy',
                            policyName: 'Privacy Policy',
                          ),
                        ),
                      ),
                      _ => null,
                    },
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

class StoreAuthScreen extends StatefulWidget {
  const StoreAuthScreen({super.key, required this.repository});
  final StoreRepository repository;

  @override
  State<StoreAuthScreen> createState() => _StoreAuthScreenState();
}

class _StoreAuthScreenState extends State<StoreAuthScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  bool createAccount = false;
  bool saving = false;
  String? message;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      message = null;
    });
    try {
      if (createAccount) {
        await widget.repository.signUp(
          emailController.text,
          passwordController.text,
          nameController.text,
        );
        if (!mounted) return;
        if (widget.repository.isAuthenticated) {
          Navigator.pop(context);
        } else {
          setState(
            () => message =
                'Check your inbox to confirm your email, then sign in.',
          );
        }
      } else {
        await widget.repository.signIn(
          emailController.text,
          passwordController.text,
        );
        if (mounted) Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) setState(() => message = describeError(error));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Your JIMMY WAX account'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(
              createAccount ? 'Create account' : 'Sign in',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Your saved cart, addresses, wishlist and order history are private to your account.',
            ),
            const SizedBox(height: AppSpacing.lg),
            if (createAccount) ...[
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Enter your name' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (value) => value == null || !value.contains('@')
                  ? 'Enter a valid email'
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
              validator: (value) => (value?.length ?? 0) < 10
                  ? 'Use at least 10 characters'
                  : null,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: const TextStyle(color: AppColors.champagne),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            GoldButton(
              expand: true,
              label: saving
                  ? 'Please wait…'
                  : createAccount
                  ? 'Create account'
                  : 'Sign in',
              onTap: saving ? null : () => unawaited(_submit()),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () => setState(() {
                      createAccount = !createAccount;
                      message = null;
                    }),
              child: Text(
                createAccount
                    ? 'I already have an account'
                    : 'Create a new account',
              ),
            ),
            if (widget.repository is CustomerServices)
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CustomerRecoveryScreen(
                            service: widget.repository as CustomerServices,
                          ),
                        ),
                      ),
                child: const Text('Forgot password or verify email'),
              ),
          ],
        ),
      ),
    ),
  );
}

class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key, required this.addresses});
  final ValueNotifier<List<Map<String, String>>> addresses;

  Future<void> _editAddress(
    BuildContext context, {
    int? index,
    Map<String, String>? existing,
  }) async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => AddAddressScreen(initialAddress: existing),
      ),
    );
    if (result == null || !context.mounted) return;
    final runtime = StoreRuntime.maybeOf(context);
    if (runtime == null || !runtime.repository.isAuthenticated) {
      if (runtime != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in to save delivery addresses.')),
        );
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => StoreAuthScreen(repository: runtime.repository),
          ),
        );
      }
      return;
    }
    Map<String, String> savedAddress;
    try {
      savedAddress = await runtime.repository.saveAddress(result);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save address: ${describeError(error)}'),
          ),
        );
      }
      return;
    }
    final next = [...addresses.value];
    if (index == null) {
      next.add(savedAddress);
    } else {
      next[index] = savedAddress;
    }
    addresses.value = List.unmodifiable(next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('My Addresses'),
      backgroundColor: Colors.transparent,
    ),
    floatingActionButton: ValueListenableBuilder<List<Map<String, String>>>(
      valueListenable: addresses,
      builder: (context, saved, _) => saved.isEmpty
          ? const SizedBox.shrink()
          : FloatingActionButton.extended(
              onPressed: () => _editAddress(context),
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.espresso,
              icon: const Icon(Icons.add),
              label: const Text('Add address'),
            ),
    ),
    body: SafeArea(
      child: ValueListenableBuilder<List<Map<String, String>>>(
        valueListenable: addresses,
        builder: (context, saved, _) => saved.isEmpty
            ? EmptyState(
                icon: Icons.location_on_outlined,
                title: 'No saved addresses',
                body: 'Add a delivery address to make checkout quicker.',
                actionLabel: 'Add address',
                onAction: () => _editAddress(context),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  for (var index = 0; index < saved.length; index++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    saved[index]['name'] ?? 'Delivery address',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit address',
                                  onPressed: () => _editAddress(
                                    context,
                                    index: index,
                                    existing: saved[index],
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: AppColors.champagne,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove address',
                                  onPressed: () async {
                                    final runtime = StoreRuntime.maybeOf(
                                      context,
                                    );
                                    final id = saved[index]['id'];
                                    if (runtime != null && id != null) {
                                      try {
                                        await runtime.repository.deleteAddress(
                                          id,
                                        );
                                      } catch (error) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Could not remove address: ${describeError(error)}',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                    }
                                    final next = [...saved]..removeAt(index);
                                    addresses.value = next;
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              [
                                    saved[index]['phone'],
                                    saved[index]['address'],
                                    saved[index]['landmark'],
                                    saved[index]['city'],
                                    saved[index]['state'],
                                    saved[index]['pin'],
                                  ]
                                  .whereType<String>()
                                  .where((value) => value.isNotEmpty)
                                  .join('\n'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    ),
  );
}

class AddAddressScreen extends StatefulWidget {
  const AddAddressScreen({super.key, this.initialAddress});
  final Map<String, String>? initialAddress;

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final formKey = GlobalKey<FormState>();
  late final Map<String, String> address = {...?widget.initialAddress};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.initialAddress == null ? 'Add Address' : 'Edit Address',
      ),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: AddressStage(
              formKey: formKey,
              initialValues: address,
              onFieldChanged: (key, value) => address[key] = value,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: GoldButton(
              expand: true,
              label: 'Save address',
              onTap: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, Map<String, String>.of(address));
                }
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class PaymentPreferencesScreen extends StatelessWidget {
  const PaymentPreferencesScreen({super.key, required this.paymentMethod});
  final ValueNotifier<String> paymentMethod;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Payment Methods'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose your checkout default. No card or account details are stored here.',
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: paymentMethod,
                builder: (context, selected, _) => RadioGroup<String>(
                  groupValue: selected,
                  onChanged: (value) {
                    if (value != null) paymentMethod.value = value;
                  },
                  child: ListView(
                    children: [
                      for (final item in paymentOptionsFor(context))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SurfaceCard(
                            child: RadioListTile<String>(
                              contentPadding: EdgeInsets.zero,
                              value: item.$1,
                              activeColor: AppColors.gold,
                              secondary: Icon(
                                item.$2,
                                color: AppColors.champagne,
                              ),
                              title: Text(item.$1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class NotificationPreferencesScreen extends StatelessWidget {
  const NotificationPreferencesScreen({super.key, required this.settings});
  final ValueNotifier<Map<String, bool>> settings;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: ValueListenableBuilder<Map<String, bool>>(
        valueListenable: settings,
        builder: (context, values, _) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const Text(
              'Choose the update categories you prefer. Delivery depends on the store notification service.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final entry in values.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    value: entry.value,
                    activeThumbColor: AppColors.gold,
                    title: Text(entry.key),
                    onChanged: (enabled) {
                      settings.value = {...values, entry.key: enabled};
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key, required this.openTab});
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) => StudioBundleBuilder(
    builder: (context, bundle) => _buildHelp(context, bundle),
  );

  Widget _buildHelp(BuildContext context, ExperienceBundle? bundle) => Scaffold(
    appBar: AppBar(
      title: const Text('Help & Support'),
      backgroundColor: Colors.transparent,
    ),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (bundle != null) StudioHelpContent(bundle: bundle),
        const Text(
          'Quick answers for your JIMMY WAX app experience.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: AppSpacing.md),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.wifi_off, color: AppColors.champagne),
            title: const Text('Connection help'),
            subtitle: const Text(
              'Steps to try when you cannot reach the store',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ConnectionHelpScreen()),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const _HelpAnswer(
          question: 'Where can I follow an order?',
          answer:
              'Open My Orders in the bottom navigation. Orders placed in this app show their current timeline there.',
        ),
        const _HelpAnswer(
          question: 'How do I update a delivery address?',
          answer:
              'Open My Account, choose My Addresses, then add or edit a saved address.',
        ),
        const _HelpAnswer(
          question: 'Can I change my checkout method?',
          answer:
              'Yes. Set a default in My Account → Payment Methods, or select a different method during checkout. No payment credentials are stored.',
        ),
        const _HelpAnswer(
          question: 'How do I find a product?',
          answer:
              'Use Search products in Categories to search the available polish, kits and accessories.',
        ),
        const SizedBox(height: AppSpacing.md),
        GoldButton(
          expand: true,
          label: 'Open My Orders',
          onTap: () {
            Navigator.pop(context);
            openTab(3);
          },
        ),
      ],
    ),
  );
}

class ConnectionHelpScreen extends StatelessWidget {
  const ConnectionHelpScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Connection help'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Image.asset(
            'assets/runtime/states/jimmy_wax_no_connection_v01.webp',
            key: const ValueKey('no-connection-art'),
            height: 250,
            fit: BoxFit.contain,
            semanticLabel: 'A gold wireless signal with a broken upper arc',
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Having trouble connecting?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Check that Wi-Fi or mobile data is on, then return to shopping to try again. Online ordering and delivery services still need to be connected for this app preview.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          GoldButton(
            expand: true,
            label: 'Back to Help',
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
  );
}

class _HelpAnswer extends StatelessWidget {
  const _HelpAnswer({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: SurfaceCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        iconColor: AppColors.gold,
        collapsedIconColor: AppColors.muted,
        children: [Text(answer)],
      ),
    ),
  );
}

class AboutBrandScreen extends StatelessWidget {
  const AboutBrandScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('About JIMMY WAX'),
      backgroundColor: Colors.transparent,
    ),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ClipRRect(
          borderRadius: AppRadius.large,
          child: Image.asset(
            products.first.asset,
            height: 220,
            fit: BoxFit.cover,
            semanticLabel: 'Authentic Twinkle Shine leather polish photography',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('JIMMY WAX', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'TWINKLE SHINE',
          style: TextStyle(
            color: AppColors.champagne,
            letterSpacing: 2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Explore the JIMMY WAX leather-care range through authentic product photography and a considered, easy-to-follow shopping experience.',
        ),
      ],
    ),
  );
}

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({
    super.key,
    required this.cart,
    required this.favorites,
    required this.openTab,
  });
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Wishlist'),
      backgroundColor: Colors.transparent,
    ),
    body: SafeArea(
      child: ValueListenableBuilder<Set<String>>(
        valueListenable: favorites,
        builder: (context, savedNames, _) {
          final saved = products
              .where((product) => savedNames.contains(product.name))
              .toList();
          if (saved.isEmpty) {
            return EmptyState(
              imageAsset:
                  'assets/runtime/states/jimmy_wax_empty_wishlist_v01.webp',
              imageKey: 'empty-wishlist-art',
              imageSemanticLabel:
                  'A polished cognac leather shoe beneath a gold heart',
              title: 'Your wishlist is empty',
              body:
                  'Save the care you love and find it here when you are ready.',
              actionLabel: 'Explore care',
              onAction: () {
                Navigator.pop(context);
                openTab(1);
              },
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'Saved for later · ${saved.length}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final product in saved)
                WishlistItem(
                  product: product,
                  cart: cart,
                  favorites: favorites,
                ),
            ],
          );
        },
      ),
    ),
  );
}

class WishlistItem extends StatelessWidget {
  const WishlistItem({
    super.key,
    required this.product,
    required this.cart,
    required this.favorites,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: SurfaceCard(
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.small,
            child: experienceImage(
              product.asset,
              width: 82,
              height: 82,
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
                const SizedBox(height: 4),
                Text(
                  product.subtitle,
                  style: const TextStyle(fontSize: AppType.caption),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.price}',
                  style: const TextStyle(
                    color: AppColors.champagne,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: product.isAvailable
                      ? () {
                          addProductToCart(context, cart, product);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} added to cart'),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                  label: Text(product.isAvailable ? 'Add to cart' : 'Sold out'),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove ${product.name} from wishlist',
            onPressed: () {
              if (!requireSignedIn(context, action: 'manage your wishlist')) {
                return;
              }
              final next = {...favorites.value}..remove(product.name);
              favorites.value = next;
            },
            icon: const Icon(Icons.favorite, color: AppColors.error),
          ),
        ],
      ),
    ),
  );
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.cart, required this.favorites});
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _field = TextEditingController();
  String _query = '';
  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _search(String value) {
    _field.text = value;
    setState(() => _query = value);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final results = products
        .where(
          (p) => '${p.name} ${p.subtitle} ${p.category}'.toLowerCase().contains(
            query,
          ),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Search JIMMY WAX')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _field,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Search products',
                        hintText: 'Product, kit or care need',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close),
                                onPressed: () => _search(''),
                              ),
                        filled: true,
                        fillColor: AppColors.elevated,
                        border: const OutlineInputBorder(
                          borderRadius: AppRadius.standard,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (query.isEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            [
                                  'Leather polish',
                                  'Care kits',
                                  'Brush',
                                  'Gift pack',
                                ]
                                .map(
                                  (t) => ActionChip(
                                    label: Text(t),
                                    onPressed: () => _search(t),
                                  ),
                                )
                                .toList(),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        '${results.length} ${results.length == 1 ? 'product' : 'products'}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (results.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.search_off,
                  title: 'No results found',
                  body: 'Try another product or care need.',
                  actionLabel: 'Clear search',
                  onAction: () => _search(''),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => CompactProduct(
                      product: results[index],
                      cart: widget.cart,
                      favorites: widget.favorites,
                    ),
                    childCount: results.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class ProductSearchDelegate extends SearchDelegate {
  ProductSearchDelegate(this.cart, this.favorites);
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear)),
  ];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back),
  );
  @override
  Widget buildResults(BuildContext context) => results();
  @override
  Widget buildSuggestions(BuildContext context) => results();
  Widget results() {
    final items = products
        .where(
          (p) =>
              p.name.toLowerCase().contains(query.toLowerCase()) ||
              p.category.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    return items.isEmpty
        ? EmptyState(
            icon: Icons.search_off,
            title: 'No matching care found',
            body: 'Try polish, kits or accessories.',
            actionLabel: 'Clear search',
            onAction: _clearSearch,
          )
        : ListView(
            children: items
                .map(
                  (p) => CompactProduct(
                    product: p,
                    cart: cart,
                    favorites: favorites,
                  ),
                )
                .toList(),
          );
  }

  void _clearSearch() => query = '';
}

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({
    super.key,
    required this.order,
    this.onContinueShopping,
  });
  final PurchaseOrder order;
  final VoidCallback? onContinueShopping;

  @override
  Widget build(BuildContext context) => OrderSuccessView(
    order: order,
    deliveryEstimate: StoreRuntime.maybeOf(
      context,
    )?.settings.value.deliveryEstimate,
    onTrackOrder: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TrackingScreen(order: order)),
    ),
    onContinueShopping: () {
      Navigator.of(context).popUntil((route) => route.isFirst);
      onContinueShopping?.call();
    },
  );
}

class SurfaceBackdrop extends StatelessWidget {
  const SurfaceBackdrop({super.key});
  @override
  Widget build(BuildContext context) => const AppBackdrop();
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, this.placeholder});
  final String? placeholder;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: AppRadius.standard,
    ),
    child: Row(
      children: [
        const Icon(Icons.search, color: AppColors.espresso),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            placeholder ?? 'Search products…',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.onCreamSecondary),
          ),
        ),
      ],
    ),
  );
}

class CartBadge extends StatelessWidget {
  const CartBadge({super.key, required this.count, this.filled = false});
  final int count;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      filled ? Icons.shopping_bag : Icons.shopping_bag_outlined,
    );
    return Badge(
      isLabelVisible: count > 0,
      label: AnimatedSwitcher(
        duration: AppMotion.duration(context, milliseconds: 240),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Text('$count', key: ValueKey(count)),
      ),
      child: icon,
    );
  }
}

/// Four discovery shortcuts stay in one row at normal text sizes. Large text
/// gives them enough horizontal space to retain their complete names.
class CategoryShortcutStrip extends StatelessWidget {
  const CategoryShortcutStrip({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: 'Accessories', style: AppType.captionStyle()),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      )..layout();
      final minimumWidth =
          (painter.width + 4).clamp(72.0, double.infinity) * children.length;
      painter.dispose();
      final rowWidth = minimumWidth.clamp(
        constraints.maxWidth,
        double.infinity,
      );
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: rowWidth,
          child: Row(children: children),
        ),
      );
    },
  );
}

class CategoryShortcut extends StatelessWidget {
  const CategoryShortcut({
    super.key,
    required this.image,
    required this.label,
    required this.tap,
    this.photoRegion,
  });
  final String image;
  final String label;
  final VoidCallback tap;
  final Rect? photoRegion;
  @override
  Widget build(BuildContext context) => PressFeedback(
    child: InkWell(
      onTap: tap,
      borderRadius: AppRadius.standard,
      child: Column(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: ClipRRect(
              borderRadius: AppRadius.small,
              child: ArtworkPhoto(
                image: image,
                region: photoRegion,
                semanticLabel: '$label category artwork',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppType.captionStyle(color: AppColors.text),
          ),
        ],
      ),
    ),
  );
}

class CategoryArtwork extends StatelessWidget {
  const CategoryArtwork({
    super.key,
    required this.label,
    required this.asset,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String asset;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label category',
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.standard,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: AppRadius.standard,
          border: Border.all(
            color: selected
                ? AppColors.gold
                : AppColors.champagne.withValues(alpha: .2),
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              semanticLabel: 'Authentic JIMMY WAX $label photography',
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.espresso.withValues(alpha: .86),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 8,
              bottom: 12,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.cream,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xxl, bottom: AppSpacing.sm),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (action != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action!,
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: AppType.bodySmall,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else if (action != null)
          Text(
            action!,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: AppType.bodySmall,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    ),
  );
}

class CatalogChip extends StatelessWidget {
  const CatalogChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$label filter',
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.warmGold : AppColors.elevated,
          borderRadius: AppRadius.pill,
          border: Border.all(
            color: selected
                ? AppColors.warmGold
                : AppColors.champagne.withValues(alpha: .2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.espresso : AppColors.muted,
          ),
        ),
      ),
    ),
  );
}

/// Master-pack list row: photo left, details middle, gold "Add +" bottom right.
class ProductRowCard extends StatelessWidget {
  const ProductRowCard({
    super.key,
    required this.product,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: AppRadius.standard,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          cart: cart,
          favorites: favorites,
          reviews: reviews,
          order: order,
          paymentMethod: paymentMethod,
        ),
      ),
    ),
    child: SurfaceCard(
      warm: true,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            height: 104,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: AppRadius.small,
                    child: experienceImage(
                      product.asset,
                      fit: BoxFit.cover,
                      semanticLabel: product.name,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: ValueListenableBuilder<Set<String>>(
                    valueListenable: favorites,
                    builder: (_, saved, _) => WishlistButton(
                      selected: saved.contains(product.name),
                      productName: product.name,
                      discBackground: AppColors.espresso.withValues(alpha: .8),
                      onPressed: () {
                        if (!requireSignedIn(
                          context,
                          action: 'save items to your wishlist',
                        )) {
                          return;
                        }
                        final next = {...saved};
                        saved.contains(product.name)
                            ? next.remove(product.name)
                            : next.add(product.name);
                        favorites.value = next;
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(product.name, style: AppType.cardTitle()),
                const SizedBox(height: AppSpacing.xxs),
                Text(product.subtitle, style: AppType.captionStyle()),
                RatingRow(product: product),
                const SizedBox(height: AppSpacing.xs),
                Text('${product.price}', style: AppType.price()),
                const SizedBox(height: AppSpacing.xs),
                CartAddButton(
                  product: product,
                  cart: cart,
                  expand: true,
                  onAdd: () => addProductToCart(context, cart, product),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  @override
  Widget build(BuildContext context) => ProductTile(
    product: product,
    cart: cart,
    favorites: favorites,
    onOpen: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          cart: cart,
          favorites: favorites,
          reviews: reviews,
          order: order,
          paymentMethod: paymentMethod,
        ),
      ),
    ),
    onAdd: () => addProductToCart(context, cart, product),
    onToggleFavorite: () {
      if (!requireSignedIn(context, action: 'save items to your wishlist')) {
        return;
      }
      final next = {...favorites.value};
      if (!next.add(product.name)) next.remove(product.name);
      favorites.value = next;
    },
  );
}

class CompactProduct extends StatelessWidget {
  const CompactProduct({
    super.key,
    required this.product,
    required this.cart,
    required this.favorites,
  });
  final Product product;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: SurfaceCard(
      warm: true,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.small,
            child: experienceImage(
              product.asset,
              width: 94,
              height: 94,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  product.subtitle,
                  style: const TextStyle(fontSize: AppType.caption),
                ),
                const SizedBox(height: 8),
                RatingRow(product: product),
                Text(
                  '${product.price}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          CartAddButton(
            product: product,
            cart: cart,
            expand: false,
            onAdd: () => addProductToCart(context, cart, product),
          ),
        ],
      ),
    ),
  );
}

class RatingRow extends StatelessWidget {
  const RatingRow({super.key, required this.product});
  final Product product;
  @override
  Widget build(BuildContext context) {
    if (product.rating == null || product.reviews == null) {
      return const SizedBox.shrink();
    }
    return Row(
      children: [
        const Icon(Icons.star, color: AppColors.gold, size: 16),
        const SizedBox(width: 4),
        Text(
          '${product.rating} (${product.reviews} reviews)',
          style: const TextStyle(
            fontSize: AppType.caption,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class PriceBlock extends StatelessWidget {
  const PriceBlock({super.key, required this.product});
  final Product product;
  @override
  Widget build(BuildContext context) {
    final discountPercent = product.mrp > product.price
        ? product.price.percentOff(product.mrp)
        : 0;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${product.price}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 32),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${product.mrp}',
            style: const TextStyle(
              color: AppColors.subtle,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ),
        if (discountPercent > 0) ...[
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: StatusPill(label: '$discountPercent% OFF'),
          ),
        ],
      ],
    );
  }
}

class ProductBenefitsRow extends StatelessWidget {
  const ProductBenefitsRow({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    children: [
      _IconBenefit(icon: Icons.verified_outlined, label: 'Premium\nShine'),
      _IconBenefit(icon: Icons.shield_outlined, label: 'Protects\nLeather'),
      _IconBenefit(icon: Icons.brush_outlined, label: 'Easy\nApplication'),
      _IconBenefit(icon: Icons.schedule_outlined, label: 'Long\nLasting'),
    ],
  );
}

class _IconBenefit extends StatelessWidget {
  const _IconBenefit({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: AppColors.gold, size: 28),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: AppType.caption,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

class BenefitsRow extends StatelessWidget {
  const BenefitsRow({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      Expanded(
        child: Benefit(
          image:
              'assets/runtime/products/twinkle_shine_polish_and_brown_shoe_v01.jpg',
          label: 'Premium\nshine',
        ),
      ),
      Expanded(
        child: Benefit(
          image: 'assets/runtime/products/jimmy_wax_black_shoe_care_v01.jpg',
          label: 'Leather\ncare',
        ),
      ),
      Expanded(
        child: Benefit(
          image:
              'assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg',
          label: 'Apply\nevenly',
        ),
      ),
      Expanded(
        child: Benefit(
          image:
              'assets/runtime/education/twinkle_shine_apply_to_cloth_v01.jpg',
          label: 'Buff with\ncloth',
        ),
      ),
    ],
  );
}

class Benefit extends StatelessWidget {
  const Benefit({super.key, required this.image, required this.label});
  final String image;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 60,
        height: 60,
        padding: const EdgeInsets.all(2),
        decoration: ProductCardStyle.decorationFor(
          radius: AppRadius.small,
          quiet: true,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            image,
            fit: BoxFit.cover,
            semanticLabel: '$label benefit',
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(label, textAlign: TextAlign.center, style: AppType.captionStyle()),
    ],
  );
}

class PromoCard extends StatelessWidget {
  const PromoCard({
    super.key,
    required this.image,
    required this.product,
    required this.actionLabel,
    required this.cart,
    required this.favorites,
    required this.reviews,
    required this.order,
    required this.paymentMethod,
  });
  final String image;
  final Product product;
  final String actionLabel;
  final ValueNotifier<List<Product>> cart;
  final ValueNotifier<Set<String>> favorites;
  final ProductReviewStore reviews;
  final ValueNotifier<PurchaseOrder?> order;
  final ValueNotifier<String> paymentMethod;
  @override
  Widget build(BuildContext context) => Container(
    height: 230,
    decoration: const BoxDecoration(
      borderRadius: AppRadius.large,
      color: AppColors.surface,
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(image, fit: BoxFit.cover),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              GoldButton(
                label: actionLabel,
                compact: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailScreen(
                      product: product,
                      cart: cart,
                      favorites: favorites,
                      reviews: reviews,
                      order: order,
                      paymentMethod: paymentMethod,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class GuideCard extends StatelessWidget {
  const GuideCard({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.large,
    child: SurfaceCard(
      warm: true,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.small,
            child: Image.asset(
              'assets/runtime/education/twinkle_shine_apply_to_cloth_v01.jpg',
              height: 92,
              width: 120,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Make every step shine',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  'A simple four-step leather-care ritual.',
                  style: TextStyle(fontSize: AppType.caption),
                ),
                SizedBox(height: 8),
                Text(
                  'Read the guide →',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.tier = SurfaceTier.raised,
    this.warm = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final SurfaceTier tier;
  final bool warm;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: warm
        ? ProductCardStyle.decorationFor(quiet: true)
        : AppSurface.decoration(context: context, tier: tier),
    child: child,
  );
}

class DetailBlock extends StatelessWidget {
  const DetailBlock({super.key, required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(body, style: const TextStyle(height: 1.45)),
      ],
    ),
  );
}

class GuideThumb extends StatelessWidget {
  const GuideThumb({super.key, required this.asset, required this.label});
  final String asset;
  final String label;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ClipRRect(
        borderRadius: AppRadius.small,
        child: Image.asset(asset, width: 160, height: 118, fit: BoxFit.cover),
      ),
      Positioned(
        left: 8,
        bottom: 8,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    ],
  );
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.max,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final int? max;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    decoration: BoxDecoration(
      color: ProductCardStyle.espresso,
      borderRadius: AppRadius.pill,
      border: Border.all(
        color: ProductCardStyle.rimGold.withValues(alpha: .62),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
          tooltip: 'Decrease quantity',
        ),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
        IconButton(
          onPressed: max == null || value < max!
              ? () => onChanged(value + 1)
              : null,
          icon: const Icon(Icons.add),
          tooltip: 'Increase quantity',
        ),
      ],
    ),
  );
}

class CartItem extends StatelessWidget {
  const CartItem({
    super.key,
    required this.product,
    required this.quantity,
    required this.onQuantityChanged,
    required this.remove,
  });
  final Product product;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback remove;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SurfaceCard(
      warm: true,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.small,
            child: experienceImage(
              product.asset,
              height: 86,
              width: 86,
              fit: BoxFit.cover,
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
                const SizedBox(height: 4),
                Text(
                  product.subtitle,
                  style: const TextStyle(fontSize: AppType.caption),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${product.price}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    CartQuantityStepper(
                      product: product,
                      value: quantity,
                      onChanged: onQuantityChanged,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.standard,
            onPressed: remove,
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            tooltip: 'Remove ${product.name}',
          ),
        ],
      ),
    ),
  );
}

class CartQuantityStepper extends StatelessWidget {
  const CartQuantityStepper({
    super.key,
    required this.product,
    required this.value,
    required this.onChanged,
  });
  final Product product;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    decoration: BoxDecoration(
      color: ProductCardStyle.espresso,
      borderRadius: AppRadius.pill,
      border: Border.all(
        color: ProductCardStyle.rimGold.withValues(alpha: .62),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.standard,
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove, size: 16),
          tooltip: 'Decrease quantity of ${product.name}',
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: AppType.caption,
            ),
          ),
        ),
        IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.standard,
          onPressed: value < product.stockQuantity
              ? () => onChanged(value + 1)
              : null,
          icon: const Icon(Icons.add, size: 16),
          tooltip: 'Increase quantity of ${product.name}',
        ),
      ],
    ),
  );
}

class CouponTile extends StatelessWidget {
  const CouponTile({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 12),
    child: SurfaceCard(
      warm: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.percent, color: AppColors.gold),
        title: const Text('Apply a coupon'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppColors.surface,
          isScrollControlled: true,
          builder: (_) => const CouponSetupSheet(),
        ),
      ),
    ),
  );
}

class CouponSetupSheet extends StatelessWidget {
  const CouponSetupSheet({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Coupon code', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Coupon validation is not configured yet. Add the store’s official codes, eligibility rules and savings before enabling offers.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    ),
  );
}

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.total,
    this.shipping = const Money(4000),
    this.codFee = const Money.zero(),
    this.discount = const Money.zero(),
    this.gstRateBps = 0,
    this.gstIncluded = true,
    this.bare = false,
  });
  final Money total;
  final Money shipping;

  /// Coupon discount on items (zero when none).
  final Money discount;

  /// Cash on Delivery handling fee (zero for other payment methods).
  final Money codFee;
  final int gstRateBps;
  final bool gstIncluded;
  final bool bare;
  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!bare)
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        if (!bare) const SizedBox(height: 12),
        SummaryLine(label: 'Subtotal', value: total.format()),
        if (!discount.isZero)
          SummaryLine(label: 'Coupon discount', value: '-${discount.format()}'),
        SummaryLine(
          label: 'Shipping',
          value: shipping.isZero ? 'FREE' : shipping.format(),
        ),
        if (!codFee.isZero)
          SummaryLine(label: 'Cash on Delivery fee', value: codFee.format()),
        const SizedBox(height: 8),
        const Divider(),
        const SizedBox(height: 8),
        SummaryLine(
          label: 'Total',
          value: (total - discount + shipping + codFee).format(),
          strong: true,
        ),
        if (gstRateBps > 0 && gstIncluded)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Inclusive of ${_gstPercent(gstRateBps)}% GST',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: AppType.caption,
              ),
            ),
          ),
      ],
    );
    return bare ? content : SurfaceCard(warm: true, child: content);
  }
}

String _gstPercent(int bps) =>
    bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(2);

class SummaryLine extends StatelessWidget {
  const SummaryLine({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: strong ? 20 : 14,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
      color: strong ? AppColors.text : AppColors.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: style.copyWith(color: AppColors.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutProgress extends StatelessWidget {
  const CheckoutProgress({super.key, required this.stage});
  final int stage;
  @override
  Widget build(BuildContext context) {
    Widget line(bool done) => Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: 17),
        child: Container(
          height: 1.5,
          color: AppColors.gold.withValues(alpha: done ? 1 : .8),
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: StageDot(
            number: '1',
            label: 'Address',
            active: stage == 0,
            done: stage > 0,
          ),
        ),
        line(stage > 0),
        Expanded(
          child: StageDot(
            number: '2',
            label: 'Payment',
            active: stage == 1,
            done: stage > 1,
          ),
        ),
        line(stage > 1),
        Expanded(
          child: StageDot(
            number: '3',
            label: 'Review',
            active: stage >= 2,
            done: false,
          ),
        ),
      ],
    );
  }
}

class StageDot extends StatelessWidget {
  const StageDot({
    super.key,
    required this.number,
    required this.label,
    required this.active,
    this.done = false,
  });
  final String number;
  final String label;
  final bool active;
  final bool done;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      AnimatedContainer(
        duration: AppMotion.duration(context),
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done || (active && number != '3')
              ? AppColors.gold
              : const Color(0x33071325),
          border: Border.all(
            color: active || done
                ? AppColors.gold
                : AppColors.champagne.withValues(alpha: .24),
            width: 1.5,
          ),
        ),
        child: Text(
          number,
          style: TextStyle(
            color: done || (active && number != '3')
                ? AppColors.espresso
                : AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: TextStyle(
          fontSize: AppType.caption,
          color: active && number == '3'
              ? AppColors.text
              : active || done
              ? AppColors.gold
              : AppColors.muted,
        ),
      ),
    ],
  );
}

/// Address collection with an optional delivery-area lookup.
///
/// A PIN only identifies an area, never a home.  When Ola Maps is configured
/// we resolve the PIN into city/state and leave the house, street and landmark
/// for the customer to enter. This keeps the useful part of location assist
/// while avoiding an inaccurate "full address" claim.
class AddressStage extends StatefulWidget {
  const AddressStage({
    super.key,
    required this.formKey,
    required this.onFieldChanged,
    this.initialValues = const {},
  });
  final GlobalKey<FormState> formKey;
  final void Function(String key, String value) onFieldChanged;
  final Map<String, String> initialValues;

  @override
  State<AddressStage> createState() => _AddressStageState();
}

class _AddressStageState extends State<AddressStage> {
  late final TextEditingController _pinController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  Timer? _pinLookupDebounce;
  String _lastResolvedPin = '';
  bool _isLookingUp = false;
  bool _isUsingCurrentLocation = false;
  bool _cityEdited = false;
  bool _stateEdited = false;
  String? _deliveryAreaMessage;
  bool _deliveryAreaIsError = false;

  @override
  void initState() {
    super.initState();
    _pinController = TextEditingController(text: widget.initialValues['pin']);
    _cityController = TextEditingController(text: widget.initialValues['city']);
    _stateController = TextEditingController(
      text: widget.initialValues['state'],
    );
    // A previously chosen delivery area should be apparent before the
    // customer reaches the editable fields below. This also explains why
    // city/state/PIN have already been filled rather than looking like a
    // surprising form default.
    final savedArea = <String>[
      widget.initialValues['city']?.trim() ?? '',
      widget.initialValues['state']?.trim() ?? '',
    ].where((value) => value.isNotEmpty).join(', ');
    if (savedArea.isNotEmpty && _pinController.text.trim().isNotEmpty) {
      _lastResolvedPin = _pinController.text.trim();
      _deliveryAreaMessage = 'Saved delivery area: $savedArea.';
    }
  }

  @override
  void dispose() {
    _pinLookupDebounce?.cancel();
    _pinController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  LocationController? get _location => StoreRuntime.maybeOf(context)?.location;

  bool get _canResolveDeliveryArea => _location?.enabled == true;

  void _pinChanged(String value) {
    final pin = value.trim();
    widget.onFieldChanged('pin', pin);
    _pinLookupDebounce?.cancel();
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin) || !_canResolveDeliveryArea) {
      if (_deliveryAreaMessage != null) {
        setState(() {
          _deliveryAreaMessage = null;
          _deliveryAreaIsError = false;
        });
      }
      return;
    }
    if (pin == _lastResolvedPin) return;
    _pinLookupDebounce = Timer(const Duration(milliseconds: 450), () {
      _resolvePin(pin);
    });
  }

  Future<void> _resolvePin(String pin) async {
    final controller = _location;
    if (controller == null ||
        !controller.enabled ||
        pin != _pinController.text.trim()) {
      return;
    }
    setState(() {
      _isLookingUp = true;
      _deliveryAreaMessage = null;
      _deliveryAreaIsError = false;
    });
    try {
      final resolved = await controller.usePin(pin);
      if (!mounted || pin != _pinController.text.trim()) return;
      _lastResolvedPin = pin;
      _applyResolvedArea(resolved, source: 'PIN code');
    } on OlaFailure catch (failure) {
      if (!mounted || pin != _pinController.text.trim()) return;
      setState(() {
        _deliveryAreaMessage = switch (failure.kind) {
          OlaFailureKind.network =>
            'Couldn’t look up this PIN. Add city and state manually.',
          OlaFailureKind.notFound =>
            'We couldn’t match this PIN. Check it or add city and state manually.',
          _ => 'PIN lookup is unavailable. Add city and state manually.',
        };
        _deliveryAreaIsError = true;
      });
    } finally {
      if (mounted && pin == _pinController.text.trim()) {
        setState(() => _isLookingUp = false);
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    final controller = _location;
    if (controller == null || !controller.enabled) return;
    setState(() {
      _isUsingCurrentLocation = true;
      _deliveryAreaMessage = null;
      _deliveryAreaIsError = false;
    });
    try {
      final resolved = await controller.useCurrentLocation();
      if (!mounted) return;
      _lastResolvedPin = resolved.pin;
      _applyResolvedArea(resolved, source: 'Current location');
    } on LocationFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _deliveryAreaMessage = switch (failure.kind) {
          LocationFailureKind.serviceDisabled =>
            'Turn on location, or enter your PIN instead.',
          LocationFailureKind.deniedForever =>
            'Location is blocked for JIMMY WAX. Enter your PIN instead.',
          _ => 'We couldn’t read your location. Enter your PIN instead.',
        };
        _deliveryAreaIsError = true;
      });
    } on OlaFailure {
      if (!mounted) return;
      setState(() {
        _deliveryAreaMessage =
            'We couldn’t find a delivery area. Enter your PIN instead.';
        _deliveryAreaIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isUsingCurrentLocation = false);
    }
  }

  void _applyResolvedArea(DeliveryLocation resolved, {required String source}) {
    if (resolved.pin.isNotEmpty) {
      _pinController.text = resolved.pin;
      widget.onFieldChanged('pin', resolved.pin);
    }
    if (!_cityEdited && resolved.city.isNotEmpty) {
      _cityController.text = resolved.city;
      widget.onFieldChanged('city', resolved.city);
    }
    if (!_stateEdited && resolved.state.isNotEmpty) {
      _stateController.text = resolved.state;
      widget.onFieldChanged('state', resolved.state);
    }
    final pieces = [
      resolved.area,
      resolved.city,
      resolved.state,
    ].where((value) => value.isNotEmpty).toList();
    setState(() {
      _deliveryAreaMessage = pieces.isEmpty
          ? '$source found. Please complete your address below.'
          : '$source found: ${pieces.join(', ')}.';
      _deliveryAreaIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) => Form(
    key: widget.formKey,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: ListView(
      children: [
        CheckoutCreamPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_canResolveDeliveryArea)
                const Text(
                  'Delivery address',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
              if (!_canResolveDeliveryArea) const SizedBox(height: 4),
              if (!_canResolveDeliveryArea)
                const Text(
                  'Start with your PIN. We’ll fill the delivery area; you add the exact address.',
                ),
              const SizedBox(height: AppSpacing.md),
              if (_canResolveDeliveryArea) ...[
                CheckoutAddressMap(
                  controller: _location!,
                  busy: _isUsingCurrentLocation,
                  onUseCurrent: _useCurrentLocation,
                  message: _deliveryAreaMessage,
                  isError: _deliveryAreaIsError,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _AddressField(
                label: 'Full name',
                fieldKey: 'name',
                initialValue: widget.initialValues['name'],
                onChanged: widget.onFieldChanged,
                validator: _required,
              ),
              _AddressField(
                label: 'Phone number',
                fieldKey: 'phone',
                initialValue: widget.initialValues['phone'],
                onChanged: widget.onFieldChanged,
                keyboard: TextInputType.phone,
                validator: (v) => v == null || !isValidIndianMobile(v.trim())
                    ? 'Enter a valid phone number'
                    : null,
              ),
              _AddressField(
                label: 'PIN code',
                fieldKey: 'pin',
                controller: _pinController,
                onChanged: (_, value) => _pinChanged(value),
                keyboard: TextInputType.number,
                suffix: _isLookingUp
                    ? const Padding(
                        padding: EdgeInsets.all(15),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.gold,
                          ),
                        ),
                      )
                    : null,
                validator: (v) =>
                    v == null || !RegExp(r'^[1-9][0-9]{5}$').hasMatch(v.trim())
                    ? 'Enter a 6-digit PIN code'
                    : null,
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _AddressField(
                      label: 'City',
                      fieldKey: 'city',
                      controller: _cityController,
                      onChanged: (key, value) {
                        _cityEdited = true;
                        widget.onFieldChanged(key, value);
                      },
                      validator: _required,
                    ),
                    _AddressField(
                      label: 'State',
                      fieldKey: 'state',
                      controller: _stateController,
                      onChanged: (key, value) {
                        _stateEdited = true;
                        widget.onFieldChanged(key, value);
                      },
                      validator: _required,
                    ),
                  ];
                  if (MediaQuery.textScalerOf(context).scale(16) > 22) {
                    return Column(children: fields);
                  }
                  return Row(
                    children: [
                      Expanded(child: fields[0]),
                      const SizedBox(width: 12),
                      Expanded(child: fields[1]),
                    ],
                  );
                },
              ),
              _AddressField(
                label: 'House / flat and street',
                fieldKey: 'address',
                initialValue: widget.initialValues['address'],
                onChanged: widget.onFieldChanged,
                validator: _required,
              ),
              _AddressField(
                label: 'Landmark (optional)',
                fieldKey: 'landmark',
                initialValue: widget.initialValues['landmark'],
                onChanged: widget.onFieldChanged,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Delivery option',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              SurfaceCard(
                warm: true,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.gold,
                  ),
                  title: Text('Standard delivery'),
                  subtitle: Text(
                    StoreRuntime.maybeOf(
                          context,
                        )?.settings.value.deliveryEstimate ??
                        'Delivery estimate unavailable',
                  ),
                  trailing: Text(
                    Money(
                      StoreRuntime.maybeOf(
                            context,
                          )?.settings.value.shippingFeePaise ??
                          0,
                    ).format(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

class _AddressField extends StatelessWidget {
  const _AddressField({
    required this.label,
    required this.fieldKey,
    required this.onChanged,
    this.initialValue,
    this.controller,
    this.keyboard,
    this.validator,
    this.suffix,
  });
  final String label;
  final String fieldKey;
  final void Function(String key, String value) onChanged;
  final String? initialValue;
  final TextEditingController? controller;
  final TextInputType? keyboard;
  final FormFieldValidator<String>? validator;
  final Widget? suffix;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      label: label,
      textField: true,
      child: TextFormField(
        key: ValueKey('address-$fieldKey'),
        controller: controller,
        initialValue: initialValue,
        keyboardType: keyboard,
        inputFormatters: fieldKey == 'phone' || fieldKey == 'pin'
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(fieldKey == 'phone' ? 10 : 6),
              ]
            : null,
        validator: validator,
        textInputAction: TextInputAction.next,
        onChanged: (value) => onChanged(fieldKey, value.trim()),
        style: const TextStyle(
          color: CheckoutStyle.ink,
          fontSize: 16,
          height: 1.4,
        ),
        decoration: InputDecoration(
          labelText: label,
          errorStyle: const TextStyle(color: Color(0xFFAD261C), fontSize: 12),
          prefixIcon: Icon(
            switch (fieldKey) {
              'name' => Icons.person_outline,
              'phone' => Icons.phone_outlined,
              'pin' => Icons.location_on_outlined,
              'address' => Icons.home_outlined,
              'landmark' => Icons.flag_outlined,
              _ => Icons.place_outlined,
            },
            color: const Color(0xFF775022),
            size: 22,
          ),
          suffixIcon: suffix,
          filled: true,
          fillColor: const Color(0xFFFFFAF2),
          labelStyle: const TextStyle(
            color: CheckoutStyle.secondary,
            fontSize: 14,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: AppRadius.small,
            borderSide: BorderSide(color: CheckoutStyle.edge),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadius.small,
            borderSide: BorderSide(color: CheckoutStyle.edge),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadius.small,
            borderSide: BorderSide(color: AppColors.gold),
          ),
        ),
      ),
    ),
  );
}

class CheckoutReview extends StatelessWidget {
  const CheckoutReview({
    super.key,
    required this.total,
    required this.shipping,
    required this.address,
    required this.payment,
    this.items = const [],
    this.onEditAddress,
    this.onEditPayment,
    this.codFee = const Money.zero(),
    this.discount = const Money.zero(),
    this.couponCard,
    this.gstRateBps = 0,
    this.gstIncluded = true,
    this.scrollController,
    this.errorMessage,
  });
  final Money total, shipping, codFee, discount;
  final Widget? couponCard;
  final int gstRateBps;
  final bool gstIncluded;
  final Map<String, String> address;
  final String payment;
  final List<Product> items;
  final VoidCallback? onEditAddress, onEditPayment;
  final ScrollController? scrollController;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final lines = <String, (Product, int)>{};
    for (final item in items) {
      final key = '${item.id}:${item.variantId}';
      lines.update(
        key,
        (line) => (line.$1, line.$2 + 1),
        ifAbsent: () => (item, 1),
      );
    }
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        if (errorMessage != null) ...[
          Semantics(
            liveRegion: true,
            child: SurfaceCard(warm: true, child: Text(errorMessage!)),
          ),
          const SizedBox(height: 12),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: 2.22,
            child: Image.asset(
              'assets/runtime/banners/jimmy_wax_checkout_review_hero.png',
              fit: BoxFit.cover,
              cacheWidth: 1000,
              semanticLabel:
                  'Almost there! Review your order and place it. Jimmy Wax leather care essentials.',
            ),
          ),
        ),
        const SizedBox(height: 8),
        SurfaceCard(
          warm: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in lines.entries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final line = entry.value;
                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.$1.cardTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: ProductCardStyle.ivory,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Qty ${line.$2} · ${line.$1.price} each',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: ProductCardStyle.secondary,
                            ),
                          ),
                          if (MediaQuery.textScalerOf(context).scale(16) >
                              22) ...[
                            const SizedBox(height: 4),
                            Text(
                              line.$1.price.times(line.$2).format(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: ProductCardStyle.ivory,
                              ),
                            ),
                          ],
                        ],
                      );
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ProductCardStyle.rimGold.withValues(
                                  alpha: .55,
                                ),
                              ),
                            ),
                            child: experienceImage(
                              line.$1.asset,
                              fit: BoxFit.cover,
                              cacheWidth: 160,
                              excludeFromSemantics: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: details),
                          if (MediaQuery.textScalerOf(context).scale(16) <=
                              22) ...[
                            const SizedBox(width: 8),
                            Text(
                              line.$1.price.times(line.$2).format(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: ProductCardStyle.ivory,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                if (entry.key != lines.keys.last)
                  const Divider(color: Color(0x666B4923), height: 1),
              ],
              const SizedBox(height: 10),
              if (couponCard != null) ...[
                couponCard!,
                const SizedBox(height: 10),
              ],
              SummaryCard(
                total: total,
                shipping: shipping,
                codFee: codFee,
                discount: discount,
                gstRateBps: gstRateBps,
                gstIncluded: gstIncluded,
                bare: true,
              ),
              const Divider(color: Color(0x666B4923), height: 24),
              const CheckoutTrustBenefits(),
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                collapsedShape: const Border(),
                shape: const Border(),
                iconColor: AppColors.gold,
                collapsedIconColor: AppColors.gold,
                title: const Text(
                  'Delivery & payment',
                  style: TextStyle(fontSize: 14, color: ProductCardStyle.ivory),
                ),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${address['name'] ?? ''}\n${compactDeliveryAddress(address)}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: ProductCardStyle.secondary,
                          ),
                        ),
                      ),
                      if (onEditAddress != null)
                        TextButton(
                          onPressed: onEditAddress,
                          child: const Text('Edit'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 20,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          payment,
                          style: const TextStyle(
                            fontSize: 14,
                            color: ProductCardStyle.secondary,
                          ),
                        ),
                      ),
                      if (onEditPayment != null)
                        TextButton(
                          onPressed: onEditPayment,
                          child: const Text('Edit'),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CouponCard extends StatefulWidget {
  const CouponCard({
    super.key,
    required this.applied,
    required this.onApply,
    required this.onRemove,
    this.light = false,
  });
  final CouponApplication? applied;
  final Future<String?> Function(String code) onApply;
  final Future<void> Function() onRemove;
  final bool light;
  @override
  State<CouponCard> createState() => _CouponCardState();
}

class _CouponCardState extends State<CouponCard> {
  final controller = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = controller.text.trim();
    if (code.length < 3 || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final problem = await widget.onApply(code);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = problem;
      if (problem == null) controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final applied = widget.applied;
    final content = applied != null
        ? Row(
            children: [
              const Icon(Icons.local_offer_outlined, color: AppColors.gold),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  applied.freeShipping
                      ? '${applied.code} · free shipping'
                      : '${applied.code} · you save ${applied.discount.format()}',
                ),
              ),
              TextButton(
                onPressed: widget.onRemove,
                child: const Text('Remove'),
              ),
            ],
          )
        : ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            shape: const Border(),
            collapsedShape: const Border(),
            title: const Text(
              'Have a coupon code?',
              style: TextStyle(fontSize: 16),
            ),
            leading: const Icon(
              Icons.local_offer_outlined,
              color: AppColors.gold,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _apply(),
                      decoration: const InputDecoration(
                        labelText: 'Coupon code',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  TextButton(
                    onPressed: busy ? null : _apply,
                    child: Text(busy ? 'Checking…' : 'Apply'),
                  ),
                ],
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error!,
                    style: const TextStyle(color: AppColors.champagne),
                  ),
                ),
            ],
          );
    if (!widget.light) {
      return SurfaceCard(
        warm: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: content,
      );
    }
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: CheckoutStyle.ink,
          displayColor: CheckoutStyle.ink,
        ),
        colorScheme: Theme.of(context).colorScheme.copyWith(
          onSurface: CheckoutStyle.ink,
          onSurfaceVariant: CheckoutStyle.secondary,
        ),
        dividerColor: CheckoutStyle.edge,
        inputDecorationTheme: const InputDecorationTheme(
          labelStyle: TextStyle(color: CheckoutStyle.secondary),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: CheckoutStyle.edge),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: CheckoutStyle.ink),
          child: content,
        ),
      ),
    );
  }
}

/// Payment methods the store currently offers (Cash on Delivery and/or online payment).
List<(String, IconData)> paymentOptionsFor(BuildContext context) {
  final settings = StoreRuntime.maybeOf(context)?.settings.value;
  return [
    if (settings?.codEnabled ?? true)
      ('Cash on Delivery', Icons.payments_outlined),
    if (settings?.onlinePaymentsEnabled ?? false)
      (kPayOnline, Icons.credit_card_outlined),
  ];
}

class PaymentStage extends StatelessWidget {
  const PaymentStage({
    super.key,
    required this.selected,
    required this.onChanged,
    this.couponCard,
  });
  final String selected;
  final ValueChanged<String> onChanged;
  final Widget? couponCard;

  @override
  Widget build(BuildContext context) => RadioGroup<String>(
    groupValue: selected,
    onChanged: (value) {
      if (value != null) onChanged(value);
    },
    child: ListView(
      children: [
        CheckoutCreamPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFFB57713),
                    size: 32,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment method',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: CheckoutStyle.ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Choose how you want to pay',
                          style: TextStyle(
                            fontSize: 14,
                            color: CheckoutStyle.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              for (final item in paymentOptionsFor(context))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AnimatedContainer(
                    duration: AppMotion.duration(context),
                    decoration: BoxDecoration(
                      color: selected == item.$1
                          ? const Color(0xFFFFEEC8)
                          : const Color(0xFFFFFAF2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected == item.$1
                            ? const Color(0xFFDAA032)
                            : CheckoutStyle.edge,
                        width: selected == item.$1 ? 1.4 : 1,
                      ),
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        unselectedWidgetColor: CheckoutStyle.secondary,
                        radioTheme: RadioThemeData(
                          fillColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? const Color(0xFFB77914)
                                : CheckoutStyle.secondary,
                          ),
                        ),
                      ),
                      child: RadioListTile<String>(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        controlAffinity: ListTileControlAffinity.trailing,
                        value: item.$1,
                        activeColor: const Color(0xFFB77914),
                        secondary: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCE1A1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item.$2,
                            color: const Color(0xFF8E5411),
                            size: 26,
                          ),
                        ),
                        title: Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: CheckoutStyle.ink,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            item.$1 == kPayOnline
                                ? 'UPI, cards and netbanking'
                                : 'Pay when it arrives',
                            style: const TextStyle(
                              fontSize: 14,
                              color: CheckoutStyle.secondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (couponCard != null) ...[
                const SizedBox(height: 8),
                couponCard!,
              ],
              const SizedBox(height: 10),
              const Text(
                'Your payment details are handled securely by the payment provider.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: CheckoutStyle.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.gold.withValues(alpha: .17),
      borderRadius: AppRadius.pill,
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.champagne,
        fontSize: AppType.caption,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    required this.label,
    required this.active,
    required this.last,
  });
  final String label;
  final bool active;
  final bool last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      children: [
        SizedBox(
          width: 32,
          child: Column(
            children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: active
                    ? AppColors.success
                    : AppColors.softSurface,
                child: Icon(
                  active ? Icons.check : Icons.circle_outlined,
                  size: 12,
                  color: active ? AppColors.espresso : AppColors.muted,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    color: active ? AppColors.success : AppColors.softSurface,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 26),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                color: active ? AppColors.text : AppColors.muted,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    this.imageAsset,
    this.imageKey = 'empty-state-art',
    this.imageSemanticLabel = 'Branded empty-state illustration',
    this.actionLabel,
    this.onAction,
    required this.title,
    required this.body,
  });
  final IconData? icon;
  final String? imageAsset;
  final String imageKey;
  final String imageSemanticLabel;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageAsset != null)
              StudioBrandSlot(
                slot: switch (imageKey) {
                  'empty-wishlist-art' => 'state.empty_wishlist',
                  'generic-error-art' => 'state.generic_error',
                  'no-connection-art' => 'state.no_connection',
                  _ => '',
                },
                fallback: Image.asset(
                  imageAsset!,
                  key: ValueKey(imageKey),
                  width: 260,
                  fit: BoxFit.contain,
                  semanticLabel: imageSemanticLabel,
                ),
              )
            else if (icon != null)
              Icon(icon!, size: 68, color: AppColors.gold),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(body, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              GoldButton(label: actionLabel!, onTap: onAction!),
            ],
          ],
        ),
      ),
    ),
  );
}
