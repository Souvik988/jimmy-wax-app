import '../money/money.dart';

class Product {
  const Product({
    required this.id,
    this.variantId = '',
    this.stockQuantity = 0,
    required this.name,
    required this.subtitle,
    this.listingTitle,
    this.listingSubtitle,
    this.listingPackLabel,
    this.listingRating,
    this.listingReviewCount,
    required this.price,
    required this.mrp,
    this.rating,
    this.reviews,
    required this.asset,
    this.gallery = const [],
    this.description,
    this.keyBenefits = const [],
    this.suitableSurfaces,
    this.boxContents,
    required this.category,
    this.variants = const [],
  });
  final String id;
  final String variantId;
  final int stockQuantity;
  bool get isAvailable => stockQuantity > 0;
  final String name;
  final String subtitle;

  /// Compact, commerce-specific metadata for dense two-column cards. The
  /// canonical [name] and [subtitle] remain the source for product details,
  /// search, receipts and accessibility.
  final String? listingTitle;
  final String? listingSubtitle;
  final String? listingPackLabel;
  final double? listingRating;
  final int? listingReviewCount;

  String get cardTitle => listingTitle ?? name;
  String get cardSubtitle => listingSubtitle ?? subtitle;
  String? get cardPackLabel => listingPackLabel;
  double? get cardRating => listingRating ?? rating;
  int? get cardReviewCount => listingReviewCount ?? reviews;
  final Money price;
  final Money mrp;
  final double? rating;
  final int? reviews;
  final String asset;
  final List<String> gallery;
  final String? description;
  final List<String> keyBenefits;
  final String? suitableSurfaces;
  final String? boxContents;
  final String category;
  final List<ProductVariant> variants;
  Product selectVariant(ProductVariant v) => Product(
    id: id,
    variantId: v.id,
    stockQuantity: v.availableQuantity,
    name: name,
    subtitle: v.title,
    listingTitle: listingTitle,
    listingSubtitle: listingSubtitle,
    listingPackLabel: listingPackLabel,
    listingRating: listingRating,
    listingReviewCount: listingReviewCount,
    price: v.price,
    mrp: v.mrp,
    rating: rating,
    reviews: reviews,
    asset: asset,
    gallery: gallery,
    description: description,
    keyBenefits: keyBenefits,
    suitableSurfaces: suitableSurfaces,
    boxContents: boxContents,
    category: category,
    variants: variants,
  );
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.title,
    required this.price,
    required this.mrp,
    required this.availableQuantity,
  });
  final String id, title;
  final Money price, mrp;
  final int availableQuantity;
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.items,
    required this.payable,
    required this.paymentMethod,
    required this.deliveryAddress,
    this.serverId,
    this.paymentPending = false,
    this.status = 'placed',
    this.paymentStatus = 'unpaid',
    this.createdAt,
    this.lines = const [],
  });

  /// Display id (the order number). The API identifies the order by [serverId].
  final String id;

  /// The API's order id; null for orders that only exist locally (previews, tests).
  final String? serverId;

  /// True while an online order still awaits a server-confirmed payment.
  final bool paymentPending;
  final String status, paymentStatus;
  final DateTime? createdAt;
  final List<OrderLineSnapshot> lines;
  final List<Product> items;
  final Money payable;
  final String paymentMethod;
  final Map<String, String> deliveryAddress;
}

class OrderLineSnapshot {
  const OrderLineSnapshot({
    required this.product,
    required this.quantity,
    this.orderItemId,
  });
  final Product product;
  final int quantity;
  final int? orderItemId;
}

/// Fixture catalog for widget tests only. Production catalog data is loaded from
/// the Express API and the app does not render this fixture when the backend is missing.
const sampleProducts = <Product>[
  Product(
    id: 'twinkle-shine-leather-polish',
    variantId: 'twinkle-shine-leather-polish',
    stockQuantity: 20,
    name: 'Twinkle Shine Leather Polish',
    subtitle: '100 ml · Premium finish',
    listingTitle: 'Leather Polish',
    listingSubtitle: 'Premium finish',
    listingPackLabel: '100 ml',
    listingRating: 4.8,
    listingReviewCount: 320,
    price: Money(29900),
    mrp: Money(39900),
    asset:
        'assets/runtime/products/twinkle_shine_polish_and_brown_shoe_v01.jpg',
    gallery: [
      'assets/runtime/products/twinkle_shine_polish_and_brown_shoe_v01.jpg',
      'assets/runtime/education/twinkle_shine_apply_to_sponge_v01.jpg',
      'assets/runtime/education/twinkle_shine_apply_to_cloth_v01.jpg',
    ],
    description:
        'A 100 ml leather polish for a straightforward shoe-care routine. Apply and buff according to the directions on pack.',
    keyBenefits: [
      'Premium shine',
      'Protects leather',
      'Easy application',
      'Long lasting',
    ],
    suitableSurfaces:
        'Use only on surfaces listed on the product label. Test a discreet area first.',
    boxContents: '1 × 100 ml bottle of Twinkle Shine Leather Polish.',
    category: 'Polish',
  ),
  Product(
    id: 'polish-cloth-kit',
    variantId: 'polish-cloth-kit',
    stockQuantity: 20,
    name: 'Polish + Cloth Kit',
    subtitle: 'Everything for a quick shine',
    listingPackLabel: 'Kit',
    listingRating: 4.7,
    listingReviewCount: 186,
    price: Money(49900),
    mrp: Money(59900),
    asset: 'assets/runtime/products/twinkle_shine_pouch_duo_v01.jpg',
    description: 'A compact care pairing for a quick shine.',
    keyBenefits: ['A quick care ritual', 'Polish and cloth kit'],
    suitableSurfaces:
        'Follow the directions supplied with each item and test a discreet area first.',
    boxContents:
        'The kit contents are shown in the supplied product photograph.',
    category: 'Kits',
  ),
  Product(
    id: 'complete-care-kit',
    variantId: 'complete-care-kit',
    stockQuantity: 20,
    name: 'Complete Care Kit',
    subtitle: 'Polish, cloth and essentials',
    listingPackLabel: 'Pack',
    listingRating: 4.8,
    listingReviewCount: 251,
    price: Money(79900),
    mrp: Money(99900),
    asset: 'assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg',
    description: 'A combined set of polish, cloth and care essentials.',
    keyBenefits: ['Care essentials together', 'A complete shoe-care kit'],
    suitableSurfaces:
        'Follow the directions supplied with each item and test a discreet area first.',
    boxContents: 'Polish, cloth and essentials, as listed in the catalog.',
    category: 'Kits',
  ),
  Product(
    id: 'black-shoe-care',
    variantId: 'black-shoe-care',
    stockQuantity: 20,
    name: 'Black Shoe Care',
    subtitle: 'A refined care ritual',
    listingPackLabel: '6 × 50 ml',
    listingRating: 4.6,
    listingReviewCount: 143,
    price: Money(39900),
    mrp: Money(49900),
    asset: 'assets/runtime/products/jimmy_wax_black_shoe_care_v01.jpg',
    description: 'A refined care presentation for black-shoe upkeep.',
    keyBenefits: ['Black-shoe care', 'A refined care ritual'],
    suitableSurfaces:
        'Follow the directions supplied with each item and test a discreet area first.',
    boxContents: 'The care items are shown in the supplied product photograph.',
    category: 'Accessories',
  ),
];
