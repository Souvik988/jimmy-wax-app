import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'delivery_location.dart';
import 'location_provider.dart';
import 'ola_maps_client.dart';

/// Owns the customer's delivery area: asks the device for a fix, resolves it
/// through Ola Maps, persists the result and tells the storefront whether the
/// area is deliverable.
///
/// Location is optional: browsing never depends on it. When no Ola key is
/// configured the controller is [enabled] = false and the UI hides every
/// location surface instead of pretending.
class LocationController extends ChangeNotifier {
  LocationController({
    required this.ola,
    required this.provider,
    this.serviceability,
  });

  static const _locationKey = 'delivery_location_v1';
  static const _promptSeenKey = 'location_prompt_seen_v1';

  final OlaMapsClient ola;
  final LocationProvider provider;

  /// Asks the backend whether a PIN is deliverable; null result means the
  /// backend does not know (no claim is shown).
  Future<bool?> Function(String pin)? serviceability;

  DeliveryLocation? _current;
  bool _promptSeen = false;
  bool? _serviceable;
  bool _restored = false;

  DeliveryLocation? get current => _current;

  /// true: we deliver here, false: not yet, null: unknown / not checked.
  bool? get serviceable => _serviceable;

  bool get enabled => ola.isConfigured;
  bool get restored => _restored;

  /// The first-run location pop-up is shown once, and only when nothing is
  /// saved yet.
  bool get shouldPrompt =>
      enabled && _restored && _current == null && !_promptSeen;

  Future<void> restore() async {
    if (!enabled) {
      // Feature off (no Ola key): nothing to restore, no storage access.
      _restored = true;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      _current = DeliveryLocation.tryDecode(prefs.getString(_locationKey));
      _promptSeen = prefs.getBool(_promptSeenKey) ?? false;
    } catch (_) {
      // Storage unavailable: behave as a first run for this session.
    }
    _restored = true;
    notifyListeners();
    final location = _current;
    if (location != null) await _refreshServiceability(location);
  }

  Future<void> markPromptSeen() async {
    if (_promptSeen) return;
    _promptSeen = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_promptSeenKey, true);
    } catch (_) {}
  }

  /// GPS → Ola reverse geocode. Throws [LocationFailure] or [OlaFailure].
  Future<DeliveryLocation> useCurrentLocation() async {
    final point = await provider.currentPosition();
    final resolved = await ola.reverseGeocode(
      point.latitude,
      point.longitude,
      source: LocationSource.gps,
    );
    await _set(resolved);
    return resolved;
  }

  Future<List<PlaceSuggestion>> search(String query) => ola.autocomplete(
    query,
    nearLatitude: _current?.latitude,
    nearLongitude: _current?.longitude,
  );

  Future<DeliveryLocation> choose(PlaceSuggestion suggestion) async {
    final resolved = await ola.reverseGeocode(
      suggestion.latitude,
      suggestion.longitude,
      source: LocationSource.search,
    );
    await _set(resolved);
    return resolved;
  }

  Future<DeliveryLocation> usePin(String pin) async {
    final resolved = await ola.geocodePin(pin);
    await _set(resolved);
    return resolved;
  }

  Future<void> clear() async {
    _current = null;
    _serviceable = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_locationKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _set(DeliveryLocation location) async {
    _current = location;
    _serviceable = null;
    _promptSeen = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_locationKey, location.encode());
      await prefs.setBool(_promptSeenKey, true);
    } catch (_) {}
    await _refreshServiceability(location);
  }

  Future<void> _refreshServiceability(DeliveryLocation location) async {
    final check = serviceability;
    if (check == null || !location.hasPin) return;
    bool? result;
    try {
      result = await check(location.pin);
    } catch (_) {
      result = null;
    }
    // A newer selection may have replaced this one while we waited.
    if (!identical(_current, location)) return;
    _serviceable = result;
    notifyListeners();
  }
}
