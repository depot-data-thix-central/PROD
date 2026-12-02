// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_repository.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'hotel_models.dart';

SupabaseClient get _db => Supabase.instance.client;
String? get hotelUid => _db.auth.currentUser?.id;
String? get hotelUserEmail => _db.auth.currentUser?.email;

class PickedImg {
  final Uint8List bytes;
  final String ext;
  const PickedImg(this.bytes, this.ext);
}

// ─── Filtres ───
class HotelFilter {
  final String query;
  final String? city;
  final int minStars;
  final double? maxPrice;
  final Set<String> amenities;
  final String sort; // recommended | price_asc | price_desc | rating | distance

  const HotelFilter({
    this.query = '',
    this.city,
    this.minStars = 0,
    this.maxPrice,
    this.amenities = const {},
    this.sort = 'recommended',
  });

  bool get isActive =>
      query.isNotEmpty || city != null || minStars > 0 || maxPrice != null || amenities.isNotEmpty;

  HotelFilter copyWith({
    String? query,
    String? city,
    bool clearCity = false,
    int? minStars,
    double? maxPrice,
    bool clearPrice = false,
    Set<String>? amenities,
    String? sort,
  }) =>
      HotelFilter(
        query: query ?? this.query,
        city: clearCity ? null : (city ?? this.city),
        minStars: minStars ?? this.minStars,
        maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
        amenities: amenities ?? this.amenities,
        sort: sort ?? this.sort,
      );
}

final hotelFilterProvider = StateProvider<HotelFilter>((ref) => const HotelFilter());

// ─── Providers ───
final hotelsProvider = FutureProvider.autoDispose<List<AfconHotel>>((ref) async {
  final f = ref.watch(hotelFilterProvider);
  var q = _db.from('afcon_hotels').select().eq('status', 'approved');
  if (f.city != null) q = q.eq('city', f.city!);
  if (f.minStars > 0) q = q.gte('stars', f.minStars);
  if (f.maxPrice != null) q = q.lte('price_from', f.maxPrice!);
  if (f.amenities.isNotEmpty) q = q.contains('amenities', f.amenities.toList());
  final clean = f.query.replaceAll(RegExp(r'[,()%*]'), ' ').trim();
  if (clean.isNotEmpty) {
    q = q.or('name.ilike.%$clean%,city.ilike.%$clean%,near_stadium.ilike.%$clean%,address.ilike.%$clean%');
  }
  final List<Map<String, dynamic>> rows;
  switch (f.sort) {
    case 'price_asc':
      rows = await q.order('price_from', ascending: true);
      break;
    case 'price_desc':
      rows = await q.order('price_from', ascending: false);
      break;
    case 'rating':
      rows = await q.order('rating', ascending: false);
      break;
    case 'distance':
      rows = await q.order('distance_km', ascending: true, nullsFirst: false);
      break;
    default:
      rows = await q.order('is_featured', ascending: false).order('rating', ascending: false);
  }
  return rows.map(AfconHotel.fromMap).toList();
});

final featuredHotelsProvider = FutureProvider.autoDispose<List<AfconHotel>>((ref) async {
  final rows = await _db
      .from('afcon_hotels')
      .select()
      .eq('status', 'approved')
      .eq('is_featured', true)
      .order('rating', ascending: false)
      .limit(8);
  return rows.map(AfconHotel.fromMap).toList();
});

final hotelDealsProvider = FutureProvider.autoDispose<List<HotelOffer>>((ref) async {
  final rows = await _db
      .from('afcon_hotel_offers')
      .select('*, afcon_hotels!inner(name, city, cover_url, currency, status)')
      .eq('is_active', true)
      .eq('afcon_hotels.status', 'approved')
      .order('discount_percent', ascending: false)
      .limit(12);
  return rows.map(HotelOffer.fromMap).where((o) => o.isValidNow).toList();
});

final hotelProvider = FutureProvider.autoDispose.family<AfconHotel?, String>((ref, id) async {
  final row = await _db.from('afcon_hotels').select().eq('id', id).maybeSingle();
  return row == null ? null : AfconHotel.fromMap(row);
});

final hotelOffersProvider = FutureProvider.autoDispose.family<List<HotelOffer>, String>((ref, hotelId) async {
  final rows = await _db
      .from('afcon_hotel_offers')
      .select()
      .eq('hotel_id', hotelId)
      .order('created_at', ascending: false);
  return rows.map(HotelOffer.fromMap).toList();
});

final hotelHeroProvider = FutureProvider.autoDispose<List<HotelHeroImage>>((ref) async {
  final rows = await _db.from('afcon_hotel_hero').select().order('sort_order', ascending: true);
  return rows.map(HotelHeroImage.fromMap).toList();
});

final isAdminProvider = FutureProvider<bool>((ref) async {
  if (hotelUid == null) return false;
  try {
    final r = await _db.rpc('afcon_is_admin');
    return r == true;
  } catch (_) {
    return false;
  }
});

final myHotelsProvider = FutureProvider.autoDispose<List<AfconHotel>>((ref) async {
  final uid = hotelUid;
  if (uid == null) return [];
  final rows = await _db
      .from('afcon_hotels')
      .select()
      .eq('owner_id', uid)
      .order('created_at', ascending: false);
  return rows.map(AfconHotel.fromMap).toList();
});

final adminHotelsProvider = FutureProvider.autoDispose<List<AfconHotel>>((ref) async {
  final rows = await _db.from('afcon_hotels').select().order('created_at', ascending: false);
  return rows.map(AfconHotel.fromMap).toList();
});

final ownerBookingsProvider = FutureProvider.autoDispose<List<HotelBooking>>((ref) async {
  final hotels = await ref.watch(myHotelsProvider.future);
  if (hotels.isEmpty) return [];
  final rows = await _db
      .from('afcon_hotel_bookings')
      .select('*, afcon_hotels(name)')
      .inFilter('hotel_id', hotels.map((h) => h.id).toList())
      .order('created_at', ascending: false);
  return rows.map(HotelBooking.fromMap).toList();
});

final myBookingsProvider = FutureProvider.autoDispose<List<HotelBooking>>((ref) async {
  final uid = hotelUid;
  if (uid == null) return [];
  final rows = await _db
      .from('afcon_hotel_bookings')
      .select('*, afcon_hotels(name)')
      .eq('user_id', uid)
      .order('created_at', ascending: false);
  return rows.map(HotelBooking.fromMap).toList();
});

void refreshHotels(WidgetRef ref) {
  ref.invalidate(hotelsProvider);
  ref.invalidate(featuredHotelsProvider);
  ref.invalidate(hotelDealsProvider);
  ref.invalidate(myHotelsProvider);
  ref.invalidate(adminHotelsProvider);
}

// ─── Actions ───
class HotelRepo {
  HotelRepo._();

  static Future<List<PickedImg>> pick({bool multiple = false}) async {
    final picker = ImagePicker();
    final List<XFile> files;
    if (multiple) {
      files = await picker.pickMultiImage(imageQuality: 85, maxWidth: 1920);
    } else {
      final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1920);
      files = f == null ? <XFile>[] : [f];
    }
    final out = <PickedImg>[];
    for (final f in files) {
      final raw = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : 'jpg';
      final ext = ['jpg', 'jpeg', 'png', 'webp'].contains(raw) ? raw : 'jpg';
      out.add(PickedImg(await f.readAsBytes(), ext));
    }
    return out;
  }

  static Future<String> uploadImage(PickedImg img, String folder) async {
    final path = '$folder/${DateTime.now().microsecondsSinceEpoch}.${img.ext}';
    final mime = img.ext == 'jpg' ? 'jpeg' : img.ext;
    await _db.storage
        .from('afcon-hotels')
        .uploadBinary(path, img.bytes, fileOptions: FileOptions(contentType: 'image/$mime'));
    return _db.storage.from('afcon-hotels').getPublicUrl(path);
  }

  // Hôtels
  static Future<void> saveHotel(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _db.from('afcon_hotels').insert(data);
    } else {
      await _db.from('afcon_hotels').update(data).eq('id', id);
    }
  }

  static Future<void> deleteHotel(String id) => _db.from('afcon_hotels').delete().eq('id', id);
  static Future<void> moderate(String id, String status) =>
      _db.from('afcon_hotels').update({'status': status}).eq('id', id);
  static Future<void> setFeatured(String id, bool v) =>
      _db.from('afcon_hotels').update({'is_featured': v}).eq('id', id);

  // Offres
  static Future<void> saveOffer(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _db.from('afcon_hotel_offers').insert(data);
    } else {
      await _db.from('afcon_hotel_offers').update(data).eq('id', id);
    }
  }

  static Future<void> setOfferActive(String id, bool v) =>
      _db.from('afcon_hotel_offers').update({'is_active': v}).eq('id', id);
  static Future<void> deleteOffer(String id) => _db.from('afcon_hotel_offers').delete().eq('id', id);

  // Réservations
  static Future<void> createBooking(Map<String, dynamic> data) => _db.from('afcon_hotel_bookings').insert(data);
  static Future<void> setBookingStatus(String id, String status) =>
      _db.from('afcon_hotel_bookings').update({'status': status}).eq('id', id);

  // Hero (admin)
  static Future<void> addHero(List<PickedImg> imgs) async {
    var order = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (final img in imgs) {
      final url = await uploadImage(img, 'hero');
      await _db.from('afcon_hotel_hero').insert({'image_url': url, 'sort_order': order++});
    }
  }

  static Future<void> deleteHero(String id) => _db.from('afcon_hotel_hero').delete().eq('id', id);
}
