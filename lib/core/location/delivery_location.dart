import 'dart:convert';

/// Where a [DeliveryLocation] came from.
enum LocationSource { gps, search, pin }

/// The customer's delivery area, resolved through Ola Maps. Only what the
/// storefront needs is kept: a human label, city/state, PIN and coordinates
/// (used for nothing else than distance/serviceability on the server later).
class DeliveryLocation {
  const DeliveryLocation({
    required this.city,
    required this.state,
    required this.pin,
    required this.latitude,
    required this.longitude,
    required this.source,
    this.area = '',
    this.formattedAddress = '',
  });

  /// City or district ("Kolkata").
  final String city;
  final String state;

  /// 6-digit PIN code, or empty when the provider could not resolve one.
  final String pin;
  final double latitude;
  final double longitude;
  final LocationSource source;

  /// Neighbourhood / sub-locality ("Bowbazar"), may be empty.
  final String area;
  final String formattedAddress;

  /// Short header label: "Kolkata, 700012" (or just the city without a PIN).
  String get label {
    final place = city.isNotEmpty ? city : (area.isNotEmpty ? area : state);
    return pin.isEmpty ? place : '$place, $pin';
  }

  bool get hasPin => RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin);

  Map<String, Object?> toJson() => {
    'city': city,
    'state': state,
    'pin': pin,
    'lat': latitude,
    'lng': longitude,
    'source': source.name,
    'area': area,
    'address': formattedAddress,
  };

  String encode() => jsonEncode(toJson());

  static DeliveryLocation? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final lat = (map['lat'] as num?)?.toDouble();
      final lng = (map['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return DeliveryLocation(
        city: '${map['city'] ?? ''}',
        state: '${map['state'] ?? ''}',
        pin: '${map['pin'] ?? ''}',
        latitude: lat,
        longitude: lng,
        source: LocationSource.values.firstWhere(
          (s) => s.name == map['source'],
          orElse: () => LocationSource.search,
        ),
        area: '${map['area'] ?? ''}',
        formattedAddress: '${map['address'] ?? ''}',
      );
    } catch (_) {
      return null;
    }
  }
}
