/// Strict parser for the app's own deep-link surface.
///
/// Links are translated into the same action shape used by Experience Studio
/// blocks. Unknown, malformed and query-bearing links are ignored rather than
/// being treated as arbitrary navigation requests.
Map<String, dynamic>? experienceActionForLink(String raw) {
  // Uri normalizes dot segments, so inspect the unmodified value before
  // parsing it; `product/../cart` must never become an accepted cart route.
  if (raw.contains('..') || raw.contains('\\') || raw.contains('%')) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null ||
      uri.scheme != 'jimmywax' ||
      uri.host != 'app' ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  final segments = uri.pathSegments;
  if (segments.isEmpty || segments.length > 2) return null;
  final target = segments.length == 2 ? segments[1] : segments.first;
  if (!RegExp(r'^[A-Za-z0-9_-]{1,120}$').hasMatch(target)) return null;

  if (segments.length == 2) {
    return switch (segments.first) {
      'product' => {'type': 'product', 'productId': target},
      'category' => {'type': 'category', 'categoryId': target},
      'collection' => {'type': 'collection', 'slug': target},
      _ => null,
    };
  }

  const screens = {
    'home',
    'categories',
    'cart',
    'orders',
    'profile',
    'search',
    'wishlist',
    'addresses',
    'help',
    'about',
    'care_guide',
  };
  return screens.contains(target) ? {'type': 'screen', 'screen': target} : null;
}
