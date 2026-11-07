import 'package:shared_preferences/shared_preferences.dart';

/// Stores only public catalog DTOs. Authentication, addresses, cart and orders
/// must never enter this cache; they keep their existing secure boundaries.
abstract interface class PublicCatalogCache {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SharedPreferencesPublicCatalogCache implements PublicCatalogCache {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);
  @override
  Future<void> write(String key, String value) async {
    await (await SharedPreferences.getInstance()).setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await (await SharedPreferences.getInstance()).remove(key);
  }
}
