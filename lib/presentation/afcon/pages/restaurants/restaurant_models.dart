// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_models.dart
// ═══════════════════════════════════════════════════════════════════════════

List<String> _sl(dynamic v) => v is List ? v.map((e) => '$e').toList() : <String>[];
double _n(dynamic v, [double d = 0]) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? d);
double? _nn(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
DateTime _d(dynamic v) => DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime.now();
DateTime? _dn(dynamic v) => v == null ? null : DateTime.tryParse('$v');

/// "HH:mm" → minutes depuis minuit
int rMins(String t) {
  final p = t.split(':');
  if (p.length < 2) return 0;
  return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
}

String rLevel(int n) => List.filled(n.clamp(1, 4), '\$').join();

class AfconRestaurant {
  final String id, ownerId, name, country, city, currency, status, openTime, closeTime;
  final String? address, description, coverUrl, phone, whatsapp, email, nearStadium;
  final int priceLevel, reviewsCount;
  final double priceFrom, rating;
  final double? lat, lng, distanceKm;
  final List<String> gallery, cuisines, features;
  final bool isFeatured, isSpotlight, isPopular;
  final DateTime createdAt;

  const AfconRestaurant({
    required this.id, required this.ownerId, required this.name, required this.country, required this.city,
    required this.currency, required this.status, required this.openTime, required this.closeTime,
    required this.priceLevel, required this.reviewsCount, required this.priceFrom, required this.rating,
    required this.gallery, required this.cuisines, required this.features, required this.createdAt,
    this.isFeatured = false, this.isSpotlight = false, this.isPopular = false,
    this.address, this.description, this.coverUrl, this.phone, this.whatsapp, this.email,
    this.nearStadium, this.lat, this.lng, this.distanceKm,
  });

  factory AfconRestaurant.fromMap(Map<String, dynamic> m) => AfconRestaurant(
        id: '${m['id']}',
        ownerId: '${m['owner_id']}',
        name: '${m['name'] ?? ''}',
        country: '${m['country'] ?? 'ke'}',
        city: '${m['city'] ?? ''}',
        currency: '${m['currency'] ?? 'USD'}',
        status: '${m['status'] ?? 'pending'}',
        openTime: '${m['open_time'] ?? '10:00'}',
        closeTime: '${m['close_time'] ?? '22:00'}',
        priceLevel: (m['price_level'] as num?)?.toInt() ?? 2,
        reviewsCount: (m['reviews_count'] as num?)?.toInt() ?? 0,
        priceFrom: _n(m['price_from']),
        rating: _n(m['rating']),
        gallery: _sl(m['gallery']),
        cuisines: _sl(m['cuisines']),
        features: _sl(m['features']),
        isFeatured: m['is_featured'] == true,
        isSpotlight: m['is_spotlight'] == true,
        isPopular: m['is_popular'] == true,
        createdAt: _d(m['created_at']),
        address: m['address'] as String?,
        description: m['description'] as String?,
        coverUrl: m['cover_url'] as String?,
        phone: m['phone'] as String?,
        whatsapp: m['whatsapp'] as String?,
        email: m['email'] as String?,
        nearStadium: m['near_stadium'] as String?,
        lat: _nn(m['lat']),
        lng: _nn(m['lng']),
        distanceKm: _nn(m['distance_km']),
      );

  bool get isApproved => status == 'approved';
  String get flag => switch (country) { 'ke' => '🇰🇪', 'tz' => '🇹🇿', _ => '🇺🇬' };
  String get level => rLevel(priceLevel);

  List<String> get allImages => [
        if (coverUrl != null && coverUrl!.isNotEmpty) coverUrl!,
        ...gallery.where((g) => g.isNotEmpty && g != coverUrl),
      ];

  bool get isOpenNow {
    final n = DateTime.now();
    final cur = n.hour * 60 + n.minute;
    final o = rMins(openTime), c = rMins(closeTime);
    if (o == c) return true;
    return o < c ? (cur >= o && cur < c) : (cur >= o || cur < c);
  }
}

class RestaurantDish {
  final String id, restaurantId, name, category;
  final String? description, imageUrl, origin;
  final double price;
  final int discountPercent, spicy;
  final int? prepMinutes;
  final DateTime? promoUntil;
  final bool isLocal, isSpecial, isVeg, isAvailable, isSpotlight, isPopular;
  final String? restaurantName, restaurantCity, restaurantCover, restaurantCurrency;
  final double restaurantRating;
  final double? restaurantDistance;

  const RestaurantDish({
    required this.id, required this.restaurantId, required this.name, required this.category,
    required this.price, required this.discountPercent, required this.spicy,
    required this.isLocal, required this.isSpecial, required this.isVeg, required this.isAvailable,
    this.isSpotlight = false, this.isPopular = false,
    this.description, this.imageUrl, this.origin, this.prepMinutes, this.promoUntil,
    this.restaurantName, this.restaurantCity, this.restaurantCover, this.restaurantCurrency,
    this.restaurantRating = 0, this.restaurantDistance,
  });

  factory RestaurantDish.fromMap(Map<String, dynamic> m) {
    final r = m['afcon_restaurants'] as Map?;
    return RestaurantDish(
      id: '${m['id']}',
      restaurantId: '${m['restaurant_id']}',
      name: '${m['name'] ?? ''}',
      category: '${m['category'] ?? 'main'}',
      description: m['description'] as String?,
      imageUrl: m['image_url'] as String?,
      origin: m['origin'] as String?,
      price: _n(m['price']),
      discountPercent: (m['discount_percent'] as num?)?.toInt() ?? 0,
      spicy: (m['spicy'] as num?)?.toInt() ?? 0,
      prepMinutes: (m['prep_minutes'] as num?)?.toInt(),
      promoUntil: _dn(m['promo_until']),
      isLocal: m['is_local'] == true,
      isSpecial: m['is_special'] == true,
      isVeg: m['is_veg'] == true,
      isAvailable: m['is_available'] != false,
      isSpotlight: m['is_spotlight'] == true,
      isPopular: m['is_popular'] == true,
      restaurantName: r?['name'] as String?,
      restaurantCity: r?['city'] as String?,
      restaurantCover: r?['cover_url'] as String?,
      restaurantCurrency: r?['currency'] as String?,
      restaurantRating: _n(r?['rating']),
      restaurantDistance: _nn(r?['distance_km']),
    );
  }

  String? get cover => (imageUrl != null && imageUrl!.isNotEmpty) ? imageUrl : restaurantCover;

  bool get isPromo {
    if (discountPercent <= 0) return false;
    if (promoUntil == null) return true;
    final n = DateTime.now();
    return !DateTime(n.year, n.month, n.day).isAfter(promoUntil!);
  }

  double get finalPrice => isPromo ? price * (100 - discountPercent) / 100 : price;

  int? get promoDaysLeft {
    if (!isPromo || promoUntil == null) return null;
    final n = DateTime.now();
    return promoUntil!.difference(DateTime(n.year, n.month, n.day)).inDays;
  }
}

class RestaurantBooking {
  final String id, restaurantId, userId, guestName, guestPhone, time, status;
  final String? guestEmail, notes, restaurantName;
  final DateTime date, createdAt;
  final int guests;

  const RestaurantBooking({
    required this.id, required this.restaurantId, required this.userId, required this.guestName,
    required this.guestPhone, required this.time, required this.status, required this.date,
    required this.createdAt, required this.guests, this.guestEmail, this.notes, this.restaurantName,
  });

  factory RestaurantBooking.fromMap(Map<String, dynamic> m) => RestaurantBooking(
        id: '${m['id']}',
        restaurantId: '${m['restaurant_id']}',
        userId: '${m['user_id']}',
        guestName: '${m['guest_name'] ?? ''}',
        guestPhone: '${m['guest_phone'] ?? ''}',
        time: '${m['booking_time'] ?? ''}',
        status: '${m['status'] ?? 'pending'}',
        date: _dn(m['booking_date']) ?? DateTime.now(),
        createdAt: _d(m['created_at']),
        guests: (m['guests'] as num?)?.toInt() ?? 1,
        guestEmail: m['guest_email'] as String?,
        notes: m['notes'] as String?,
        restaurantName: (m['afcon_restaurants'] as Map?)?['name'] as String?,
      );
}

class RestaurantHeroImage {
  final String id, url;
  const RestaurantHeroImage({required this.id, required this.url});
  factory RestaurantHeroImage.fromMap(Map<String, dynamic> m) =>
      RestaurantHeroImage(id: '${m['id']}', url: '${m['image_url'] ?? ''}');
}

/// Élément unifié (restaurant OU plat) pour l'accueil.
class RHomeItem {
  final String restaurantId, title, subtitle, currency;
  final String? dishId, image;
  final double price, rating;
  final double? oldPrice, distanceKm;
  final int discount, spicy, level;
  final bool isLocal, isSpecial, isVeg, isSpotlight, isPopular;
  final bool? open;

  const RHomeItem({
    required this.restaurantId, required this.title, required this.subtitle, required this.currency,
    required this.price, required this.rating, required this.discount, required this.spicy,
    required this.level, required this.isLocal, required this.isSpecial, required this.isVeg,
    required this.isSpotlight, required this.isPopular,
    this.dishId, this.image, this.oldPrice, this.distanceKm, this.open,
  });

  bool get isDish => dishId != null;
  String get id => dishId ?? restaurantId;

  factory RHomeItem.fromRestaurant(AfconRestaurant r) => RHomeItem(
        restaurantId: r.id,
        title: r.name,
        subtitle: '${r.city} · ${r.level}',
        currency: r.currency,
        image: r.coverUrl,
        price: r.priceFrom,
        rating: r.rating,
        distanceKm: r.distanceKm,
        discount: 0,
        spicy: 0,
        level: r.priceLevel,
        isLocal: r.cuisines.contains('local'),
        isSpecial: false,
        isVeg: false,
        isSpotlight: r.isSpotlight,
        isPopular: r.isPopular,
        open: r.isOpenNow,
      );

  factory RHomeItem.fromDish(RestaurantDish d) => RHomeItem(
        restaurantId: d.restaurantId,
        dishId: d.id,
        title: d.name,
        subtitle: '${d.restaurantName ?? ''} · ${d.restaurantCity ?? ''}',
        currency: d.restaurantCurrency ?? 'USD',
        image: d.cover,
        price: d.finalPrice,
        oldPrice: d.isPromo ? d.price : null,
        rating: d.restaurantRating,
        distanceKm: d.restaurantDistance,
        discount: d.isPromo ? d.discountPercent : 0,
        spicy: d.spicy,
        level: 0,
        isLocal: d.isLocal,
        isSpecial: d.isSpecial,
        isVeg: d.isVeg,
        isSpotlight: d.isSpotlight,
        isPopular: d.isPopular,
      );
}

class RHomeSections {
  final List<RHomeItem> spotlight, popular, local, special, promo, cheapest, nearby;
  const RHomeSections({
    this.spotlight = const [], this.popular = const [], this.local = const [],
    this.special = const [], this.promo = const [], this.cheapest = const [], this.nearby = const [],
  });
}
