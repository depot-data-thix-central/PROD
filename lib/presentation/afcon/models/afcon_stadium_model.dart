// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_stadium_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏟️ STADE — 3 pays co-organisateurs : Kenya · Ouganda · Tanzanie
// ─ Coordonnées validées (lat ∈ [-90,90], lon ∈ [-180,180])
// ─ Capacité formatée avec séparateur de milliers
// ─ hasCoordinates : garde-fou avant tout lancement de navigation GPS
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart';
import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

class AfconStadium {
  final String id;
  final String name;
  final String city;
  final AfconCountry country;
  final int capacity;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final String? description;
  final bool isHostStadium;
  final DateTime? inaugurationDate;

  const AfconStadium({
    required this.id,
    required this.name,
    required this.city,
    required this.country,
    this.capacity = 0,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.description,
    this.isHostStadium = false,
    this.inaugurationDate,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconStadium.fromJson(Map<String, dynamic> json) {
    final coords = afconMap(json['coordinates'] ?? json['location']);
    final lat = afconDoubleOrNull(json['latitude'] ?? coords['lat']);
    final lon = afconDoubleOrNull(json['longitude'] ?? coords['lng'] ?? coords['lon']);

    return AfconStadium(
      id: afconString(json['id'] ?? json['stadiumId']),
      name: AfconSanitizer.sanitizeLine(
        afconString(json['name']),
        maxLength: 120,
      ),
      city: AfconSanitizer.sanitizeLine(
        afconString(json['city']),
        maxLength: 80,
      ),
      country: AfconCountry.parse(json['country'] ?? json['countryCode']),
      capacity: afconInt(json['capacity']).clamp(0, 200000),
      latitude: (lat != null && lat >= -90 && lat <= 90) ? lat : null,
      longitude: (lon != null && lon >= -180 && lon <= 180) ? lon : null,
      imageUrl: AfconSanitizer.sanitizeMediaUrl(
        afconStringOrNull(json['imageUrl'] ?? json['image']),
      ),
      description: AfconSanitizer.sanitizeText(
        afconString(json['description']),
        maxLength: 1200,
      ).nullIfEmpty,
      isHostStadium: afconBool(json['isHostStadium'] ?? json['main']),
      inaugurationDate: afconDateOrNull(
        json['inaugurationDate'] ?? json['openedAt'],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'city': city,
        'country': country.toJson(),
        'capacity': capacity,
        'latitude': latitude,
        'longitude': longitude,
        'imageUrl': imageUrl,
        'description': description,
        'isHostStadium': isHostStadium,
        'inaugurationDate': afconDateToJson(inaugurationDate),
      };

  // ═════════════════════════════════════════════════════════════════════
  // 📊 INDICATEURS
  // ═════════════════════════════════════════════════════════════════════

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get hasImage => (imageUrl ?? '').isNotEmpty;

  /// « 60 000 places » — séparateur espace insécable fine.
  String get formattedCapacity {
    if (capacity <= 0) return 'Capacité non communiquée';
    final digits = capacity.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '$buffer places';
  }

  /// Capacité abrégée : « 60K ».
  String get shortCapacity {
    if (capacity <= 0) return '—';
    if (capacity >= 1000) return '${(capacity / 1000).round()}K';
    return '$capacity';
  }

  /// Estimation de remplissage utilisée pour les jauges d'affluence.
  double get estimatedOccupancyRate => isHostStadium ? 0.95 : 0.75;

  int get estimatedAttendance => (capacity * estimatedOccupancyRate).round();

  /// URL de navigation universelle (Google Maps / Plans).
  String? get directionsUrl {
    if (!hasCoordinates) return null;
    return 'https://www.google.com/maps/dir/?api=1'
        '&destination=$latitude,$longitude';
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconStadium copyWith({
    String? id,
    String? name,
    String? city,
    AfconCountry? country,
    int? capacity,
    Object? latitude = kAfconUnset,
    Object? longitude = kAfconUnset,
    Object? imageUrl = kAfconUnset,
    Object? description = kAfconUnset,
    bool? isHostStadium,
    Object? inaugurationDate = kAfconUnset,
  }) =>
      AfconStadium(
        id: id ?? this.id,
        name: name ?? this.name,
        city: city ?? this.city,
        country: country ?? this.country,
        capacity: capacity ?? this.capacity,
        latitude: afconResolve<double>(latitude, this.latitude),
        longitude: afconResolve<double>(longitude, this.longitude),
        imageUrl: afconResolve<String>(imageUrl, this.imageUrl),
        description: afconResolve<String>(description, this.description),
        isHostStadium: isHostStadium ?? this.isHostStadium,
        inaugurationDate:
            afconResolve<DateTime>(inaugurationDate, this.inaugurationDate),
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconStadium &&
          other.id == id &&
          other.name == name &&
          other.city == city &&
          other.country == country &&
          other.capacity == capacity &&
          other.latitude == latitude &&
          other.longitude == longitude &&
          other.imageUrl == imageUrl &&
          other.description == description &&
          other.isHostStadium == isHostStadium &&
          other.inaugurationDate == inaugurationDate;

  @override
  int get hashCode => Object.hashAll([
        id, name, city, country, capacity, latitude, longitude,
        imageUrl, description, isHostStadium, inaugurationDate,
      ]);

  @override
  String toString() =>
      'AfconStadium($id, $name, $city, ${country.code}, $capacity)';
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => trim().isEmpty ? null : this;
}
