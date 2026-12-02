// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_models.dart  (v2)
// ═══════════════════════════════════════════════════════════════════════════

List<String> _strList(dynamic v) => v is List ? v.map((e) => '$e').toList() : <String>[];
double _num(dynamic v, [double d = 0]) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? d);
double? _numN(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
DateTime _dt(dynamic v) => DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime.now();
DateTime? _dtN(dynamic v) => v == null ? null : DateTime.tryParse('$v');

class AfconHotel {
  final String id, ownerId, name, country, city, currency, status, checkIn, checkOut;
  final String? address, description, coverUrl, phone, whatsapp, email, nearStadium, policies;
  final int stars, reviewsCount;
  final double priceFrom, rating;
  final double? lat, lng, distanceKm;
  final List<String> gallery, amenities;
  final bool isFeatured, isSpotlight, isTopBooked;
  final DateTime createdAt;

  const AfconHotel({
    required this.id, required this.ownerId, required this.name, required this.country, required this.city,
    required this.currency, required this.status, required this.checkIn, required this.checkOut,
    required this.stars, required this.reviewsCount, required this.priceFrom, required this.rating,
    required this.gallery, required this.amenities, required this.isFeatured, required this.createdAt,
    this.isSpotlight = false, this.isTopBooked = false,
    this.address, this.description, this.coverUrl, this.phone, this.whatsapp, this.email,
    this.nearStadium, this.policies, this.lat, this.lng, this.distanceKm,
  });

  factory AfconHotel.fromMap(Map<String, dynamic> m) => AfconHotel(
        id: '${m['id']}',
        ownerId: '${m['owner_id']}',
        name: '${m['name'] ?? ''}',
        country: '${m['country'] ?? 'ke'}',
        city: '${m['city'] ?? ''}',
        currency: '${m['currency'] ?? 'USD'}',
        status: '${m['status'] ?? 'pending'}',
        checkIn: '${m['check_in'] ?? '14:00'}',
        checkOut: '${m['check_out'] ?? '11:00'}',
        stars: (m['stars'] as num?)?.toInt() ?? 3,
        reviewsCount: (m['reviews_count'] as num?)?.toInt() ?? 0,
        priceFrom: _num(m['price_from']),
        rating: _num(m['rating']),
        gallery: _strList(m['gallery']),
        amenities: _strList(m['amenities']),
        isFeatured: m['is_featured'] == true,
        isSpotlight: m['is_spotlight'] == true,
        isTopBooked: m['is_top_booked'] == true,
        createdAt: _dt(m['created_at']),
        address: m['address'] as String?,
        description: m['description'] as String?,
        coverUrl: m['cover_url'] as String?,
        phone: m['phone'] as String?,
        whatsapp: m['whatsapp'] as String?,
        email: m['email'] as String?,
        nearStadium: m['near_stadium'] as String?,
        policies: m['policies'] as String?,
        lat: _numN(m['lat']),
        lng: _numN(m['lng']),
        distanceKm: _numN(m['distance_km']),
      );

  bool get isApproved => status == 'approved';

  List<String> get allImages => [
        if (coverUrl != null && coverUrl!.isNotEmpty) coverUrl!,
        ...gallery.where((g) => g.isNotEmpty && g != coverUrl),
      ];

  String get flag => switch (country) { 'ke' => '🇰🇪', 'tz' => '🇹🇿', _ => '🇺🇬' };
}

class HotelRoom {
  final String id, hotelId, name;
  final String? roomType, description, beds;
  final double pricePerNight;
  final int discountPercent, capacity, quantity;
  final int? sizeM2;
  final DateTime? promoUntil;
  final List<String> images, amenities;
  final bool isActive, isSpotlight, isTopBooked;
  final String? hotelName, hotelCity, hotelCover, hotelCurrency;
  final int hotelStars;
  final double hotelRating;
  final double? hotelDistance;

  const HotelRoom({
    required this.id, required this.hotelId, required this.name, required this.pricePerNight,
    required this.discountPercent, required this.capacity, required this.quantity,
    required this.images, required this.amenities, required this.isActive,
    this.isSpotlight = false, this.isTopBooked = false,
    this.roomType, this.description, this.beds, this.sizeM2, this.promoUntil,
    this.hotelName, this.hotelCity, this.hotelCover, this.hotelCurrency,
    this.hotelStars = 0, this.hotelRating = 0, this.hotelDistance,
  });

  factory HotelRoom.fromMap(Map<String, dynamic> m) {
    final h = m['afcon_hotels'] as Map?;
    return HotelRoom(
      id: '${m['id']}',
      hotelId: '${m['hotel_id']}',
      name: '${m['name'] ?? ''}',
      roomType: m['room_type'] as String?,
      description: m['description'] as String?,
      beds: m['beds'] as String?,
      sizeM2: (m['size_m2'] as num?)?.toInt(),
      pricePerNight: _num(m['price_per_night']),
      discountPercent: (m['discount_percent'] as num?)?.toInt() ?? 0,
      capacity: (m['capacity'] as num?)?.toInt() ?? 2,
      quantity: (m['quantity'] as num?)?.toInt() ?? 1,
      promoUntil: _dtN(m['promo_until']),
      images: _strList(m['images']),
      amenities: _strList(m['amenities']),
      isActive: m['is_active'] != false,
      isSpotlight: m['is_spotlight'] == true,
      isTopBooked: m['is_top_booked'] == true,
      hotelName: h?['name'] as String?,
      hotelCity: h?['city'] as String?,
      hotelCover: h?['cover_url'] as String?,
      hotelCurrency: h?['currency'] as String?,
      hotelStars: (h?['stars'] as num?)?.toInt() ?? 0,
      hotelRating: _num(h?['rating']),
      hotelDistance: _numN(h?['distance_km']),
    );
  }

  String? get cover => images.isEmpty ? null : images.first;

  bool get isPromo {
    if (discountPercent <= 0) return false;
    if (promoUntil == null) return true;
    final n = DateTime.now();
    return !DateTime(n.year, n.month, n.day).isAfter(promoUntil!);
  }

  double get finalPrice => isPromo ? pricePerNight * (100 - discountPercent) / 100 : pricePerNight;

  int? get promoDaysLeft {
    if (!isPromo || promoUntil == null) return null;
    final n = DateTime.now();
    return promoUntil!.difference(DateTime(n.year, n.month, n.day)).inDays;
  }
}

/// Élément unifié (hôtel OU chambre) affiché dans les catégories de l'accueil.
class HomeItem {
  final String hotelId, title, subtitle, currency;
  final String? roomId, image;
  final double price, rating;
  final double? oldPrice, distanceKm;
  final int discount, stars;
  final bool isSpotlight, isTopBooked;
  final int? daysLeft;

  const HomeItem({
    required this.hotelId, required this.title, required this.subtitle, required this.currency,
    required this.price, required this.rating, required this.discount, required this.stars,
    required this.isSpotlight, required this.isTopBooked,
    this.roomId, this.image, this.oldPrice, this.distanceKm, this.daysLeft,
  });

  bool get isRoom => roomId != null;
  String get id => roomId ?? hotelId;

  factory HomeItem.fromHotel(AfconHotel h) => HomeItem(
        hotelId: h.id,
        title: h.name,
        subtitle: h.stars > 0 ? '${'★' * h.stars} · ${h.city}' : h.city,
        currency: h.currency,
        image: h.coverUrl,
        price: h.priceFrom,
        rating: h.rating,
        distanceKm: h.distanceKm,
        discount: 0,
        stars: h.stars,
        isSpotlight: h.isSpotlight,
        isTopBooked: h.isTopBooked,
      );

  factory HomeItem.fromRoom(HotelRoom r) => HomeItem(
        hotelId: r.hotelId,
        roomId: r.id,
        title: r.name,
        subtitle: '${r.hotelName ?? ''} · ${r.hotelCity ?? ''}',
        currency: r.hotelCurrency ?? 'USD',
        image: r.cover ?? r.hotelCover,
        price: r.finalPrice,
        oldPrice: r.isPromo ? r.pricePerNight : null,
        rating: r.hotelRating,
        distanceKm: r.hotelDistance,
        discount: r.isPromo ? r.discountPercent : 0,
        stars: r.hotelStars,
        isSpotlight: r.isSpotlight,
        isTopBooked: r.isTopBooked,
        daysLeft: r.promoDaysLeft,
      );
}

class HomeSections {
  final List<HomeItem> spotlight, topBooked, promo, cheapest, nearby;
  const HomeSections({
    this.spotlight = const [], this.topBooked = const [], this.promo = const [],
    this.cheapest = const [], this.nearby = const [],
  });
}

class HotelOffer {
  final String id, hotelId, title;
  final String? roomType, description, imageUrl;
  final double pricePerNight;
  final int discountPercent;
  final List<String> includes;
  final DateTime? validFrom, validTo;
  final bool isActive;
  final String? hotelName, hotelCity, hotelCover, hotelCurrency;

  const HotelOffer({
    required this.id, required this.hotelId, required this.title, required this.pricePerNight,
    required this.discountPercent, required this.includes, required this.isActive,
    this.roomType, this.description, this.imageUrl, this.validFrom, this.validTo,
    this.hotelName, this.hotelCity, this.hotelCover, this.hotelCurrency,
  });

  factory HotelOffer.fromMap(Map<String, dynamic> m) {
    final h = m['afcon_hotels'] as Map?;
    return HotelOffer(
      id: '${m['id']}',
      hotelId: '${m['hotel_id']}',
      title: '${m['title'] ?? ''}',
      roomType: m['room_type'] as String?,
      description: m['description'] as String?,
      imageUrl: m['image_url'] as String?,
      pricePerNight: _num(m['price_per_night']),
      discountPercent: (m['discount_percent'] as num?)?.toInt() ?? 0,
      includes: _strList(m['includes']),
      validFrom: _dtN(m['valid_from']),
      validTo: _dtN(m['valid_to']),
      isActive: m['is_active'] != false,
      hotelName: h?['name'] as String?,
      hotelCity: h?['city'] as String?,
      hotelCover: h?['cover_url'] as String?,
      hotelCurrency: h?['currency'] as String?,
    );
  }

  double get finalPrice => pricePerNight * (100 - discountPercent) / 100;

  bool get isValidNow {
    if (!isActive) return false;
    final n = DateTime.now();
    final t = DateTime(n.year, n.month, n.day);
    if (validFrom != null && t.isBefore(validFrom!)) return false;
    if (validTo != null && t.isAfter(validTo!)) return false;
    return true;
  }
}

class HotelBooking {
  final String id, hotelId, userId, guestName, guestPhone, currency, status;
  final String? offerId, roomId, guestEmail, notes, hotelName, roomName;
  final DateTime checkIn, checkOut, createdAt;
  final int guests, rooms;
  final double totalPrice;

  const HotelBooking({
    required this.id, required this.hotelId, required this.userId, required this.guestName,
    required this.guestPhone, required this.currency, required this.status, required this.checkIn,
    required this.checkOut, required this.createdAt, required this.guests, required this.rooms,
    required this.totalPrice, this.offerId, this.roomId, this.guestEmail, this.notes,
    this.hotelName, this.roomName,
  });

  factory HotelBooking.fromMap(Map<String, dynamic> m) => HotelBooking(
        id: '${m['id']}',
        hotelId: '${m['hotel_id']}',
        userId: '${m['user_id']}',
        guestName: '${m['guest_name'] ?? ''}',
        guestPhone: '${m['guest_phone'] ?? ''}',
        currency: '${m['currency'] ?? 'USD'}',
        status: '${m['status'] ?? 'pending'}',
        checkIn: _dtN(m['check_in']) ?? DateTime.now(),
        checkOut: _dtN(m['check_out']) ?? DateTime.now(),
        createdAt: _dt(m['created_at']),
        guests: (m['guests'] as num?)?.toInt() ?? 1,
        rooms: (m['rooms'] as num?)?.toInt() ?? 1,
        totalPrice: _num(m['total_price']),
        offerId: m['offer_id'] as String?,
        roomId: m['room_id'] as String?,
        guestEmail: m['guest_email'] as String?,
        notes: m['notes'] as String?,
        hotelName: (m['afcon_hotels'] as Map?)?['name'] as String?,
        roomName: (m['afcon_hotel_rooms'] as Map?)?['name'] as String?,
      );

  int get nights => checkOut.difference(checkIn).inDays;
}

class HotelHeroImage {
  final String id, url;
  final int sortOrder;
  const HotelHeroImage({required this.id, required this.url, required this.sortOrder});

  factory HotelHeroImage.fromMap(Map<String, dynamic> m) => HotelHeroImage(
        id: '${m['id']}',
        url: '${m['image_url'] ?? ''}',
        sortOrder: (m['sort_order'] as num?)?.toInt() ?? 0,
      );
}
