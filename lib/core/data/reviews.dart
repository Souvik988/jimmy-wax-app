import 'package:flutter/foundation.dart';

class ProductReview {
  const ProductReview({
    required this.rating,
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
    this.photoBytes,
    this.photoUrl,
    this.pendingModeration = false,
  });

  final int rating;
  final String title;
  final String body;
  final String author;
  final DateTime createdAt;
  final Uint8List? photoBytes;
  final String? photoUrl;
  final bool pendingModeration;

  ProductReview copyWith({
    String? author,
    String? photoUrl,
    bool clearPhotoUrl = false,
    bool? pendingModeration,
  }) => ProductReview(
    rating: rating,
    title: title,
    body: body,
    author: author ?? this.author,
    createdAt: createdAt,
    photoBytes: photoBytes,
    photoUrl: clearPhotoUrl ? null : photoUrl ?? this.photoUrl,
    pendingModeration: pendingModeration ?? this.pendingModeration,
  );
}

class ProductReviewStore extends ChangeNotifier {
  ProductReviewStore({this.submitter});

  final Future<ProductReview> Function(String productId, ProductReview review)?
  submitter;
  final Map<String, List<ProductReview>> _byProduct = {};

  List<ProductReview> forProduct(String productName) =>
      List.unmodifiable(_byProduct[productName] ?? const <ProductReview>[]);

  void add(String productName, ProductReview review) {
    final reviews = _byProduct.putIfAbsent(productName, () => []);
    reviews.insert(0, review);
    notifyListeners();
  }

  Future<void> submit(
    String productId,
    String productName,
    ProductReview review,
  ) async {
    final saved = submitter == null
        ? review
        : await submitter!(productId, review);
    add(productName, saved);
  }

  void replaceAll(Map<String, List<ProductReview>> reviewsByProductName) {
    _byProduct
      ..clear()
      ..addAll({
        for (final entry in reviewsByProductName.entries)
          entry.key: [...entry.value],
      });
    notifyListeners();
  }
}
