// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_repository.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../hotels/hotel_repository.dart' show hotelUid, PickedImg;
import 'restaurant_models.dart';

SupabaseClient get _db => Supabase.instance.client;

// ─── Filtres ───
class RFilter {
  final String query;
  final String? city, cuisine;
  final int maxLevel;
  final Set<String> features;
  final String sort; // recommended | price_asc | rating | distance

  const RFilter({
    this.query = '',
    this.city,
    this.cuisine,
    this.maxLevel = 4,
    this.features = const {},
    this.sort = 'recommended',
  });

  bool get isActive =>
      query.isNotEmpty || city != null || cuisine != null || maxLevel < 4 || features.isNotEmpty;

  RFilter copyWith({
    String? query,
    String? city,
    bool clearCity = false,
    String? cuisine,
    bool clearCuisine = false,
    int? maxLevel,
    Set<String>? features,
    String? sort,
  }) =>
      RFilter(
        query: query ?? this.query,
        city: clearCity ? null : (city ?? this.city),
        cuisine: clearCuisine ? null : (cuisine ?? this.cuisine),
        maxLevel: maxLevel ?? this.maxLevel,
        features: features ?? this.features,
        sort: sort ?? this.sort,
      );
}

final restaurantFilterProvider = StateProvider<RFilter>((ref) => const RFilter());

// ─── Liste ───
final restaurantsProvider = FutureProvider.autoDispose<List<AfconRestaurant>>((ref) async {
  final f = ref.watch(restaurantFilterProvider);
  var q = _db.from('afcon_restaurants').select().eq('status', 'approved');
  if (f.city != null) q = q.eq('city', f.city!);
  if (f.cuisine != null) q = q.contains('cuisines', [f.cuisine!]);
  if (f.maxLevel < 4) q = q.lte('price_level', f.maxLevel);
  if (f.features.isNotEmpty) q = q.contains('features', f.features.toList());
  final clean = f.query.replaceAll(RegExp(r'[,()%*]'), ' ').trim();
  if (clean.isNotEmpty) {
    var orStr = 'name.ilike.%$clean%,city.ilike.%$clean%,near_stadium.ilike.%$clean%,address.ilike.%$clean%';
    try {
      final d = await _db.from('afcon_restaurant_dishes').select('restaurant_id').ilike('name', '%$clean%').limit(50);
      final ids = d.map((e) => '${e['restaurant_id']}').toSet();
      if (ids.isNotEmpty) orStr += ',id.in.(${ids.join(',')})';
    } catch (_) {}
    q = q.or(orStr);
  }
  final List<Map<String, dynamic>> rows;
  switch (f.sort) {
    case 'price_asc':
      rows = await q.order('price_from', ascending: true);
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
  return rows.map(AfconRestaurant.fromMap).toList();
});

// ─── Catégories de l'accueil ───
const _dishSel = '*, afcon_restaurants!inner(name, city, cover_url, currency, status, rating, distance_km)';

Future<List<T>> _safe<T>(Future<List<T>> f) async {
  try {
    return await f;
  } catch (_) {
    return <T>[];
  }
}

final restaurantHomeProvider = FutureProvider.autoDispose<RHomeSections>((ref) async {
  Future<List<AfconRestaurant>> rq(String flag, String col) async {
    final rows = await _db
        .from('afcon_restaurants')
        .select()
        .eq('status', 'approved')
        .eq(flag, true)
        .order(col, ascending: false, nullsFirst: false)
        .limit(12);
    return rows.map(AfconRestaurant.fromMap).toList();
  }

  Future<List<RestaurantDish>> dq(String flag, String col) async {
    final rows = await _db
        .from('afcon_restaurant_dishes')
        .select(_dishSel)
        .eq('is_available', true)
        .eq('afcon_restaurants.status', 'approved')
        .eq(flag, true)
        .order(col, ascending: false, nullsFirst: false)
        .limit(12);
    return rows.map(RestaurantDish.fromMap).toList();
  }

  Future<List<RestaurantDish>> promo() async {
    final rows = await _db
        .from('afcon_restaurant_dishes')
        .select(_dishSel)
        .eq('is_available', true)
        .eq('afcon_restaurants.status', 'approved')
        .gt('discount_percent', 0)
        .order('discount_percent', ascending: false)
        .limit(30);
    return rows.map(RestaurantDish.fromMap).where((d) => d.isPromo).take(8).toList();
  }

  Future<List<RestaurantDish>> cheap() async {
    final rows = await _db
        .from('afcon_restaurant_dishes')
        .select(_dishSel)
        .eq('is_available', true)
        .eq('afcon_restaurants.status', 'approved')
        .order('price', ascending: true)
        .limit(60);
    final list = rows.map(RestaurantDish.fromMap).toList()..sort((a, b) => a.finalPrice.compareTo(b.finalPrice));
    return list.take(8).toList();
  }

  Future<List<AfconRestaurant>> near() async {
    final rows = await _db
        .from('afcon_restaurants')
        .select()
        .eq('status', 'approved')
        .not('distance_km', 'is', null)
        .order('distance_km', ascending: true)
        .limit(10);
    return rows.map(AfconRestaurant.fromMap).toList();
  }

  final r = await (
    _safe(rq('is_spotlight', 'spotlight_at')),
    _safe(dq('is_spotlight', 'spotlight_at')),
    _safe(rq('is_popular', 'popular_at')),
    _safe(dq('is_popular', 'popular_at')),
    _safe(dq('is_local', 'created_at')),
    _safe(dq('is_special', 'created_at')),
    _safe(promo()),
    _safe(cheap()),
    _safe(near()),
  ).wait;

  return RHomeSections(
    spotlight: [...r.$1.map(RHomeItem.fromRestaurant), ...r.$2.map(RHomeItem.fromDish)],
    popular: [...r.$3.map(RHomeItem.fromRestaurant), ...r.$4.map(RHomeItem.fromDish)],
    local: r.$5.map(RHomeItem.fromDish).toList(),
    special: r.$6.map(RHomeItem.fromDish).toList(),
    promo: r.$7.map(RHomeItem.fromDish).toList(),
    cheapest: r.$8.map(RHomeItem.fromDish).toList(),
    nearby: r.$9.map(RHomeItem.fromRestaurant).toList(),
  );
});

// ─── Détail & gestion ───
final restaurantProvider = FutureProvider.autoDispose.family<AfconRestaurant?, String>((ref, id) async {
  final row = await _db.from('afcon_restaurants').select().eq('id', id).maybeSingle();
  return row == null ? null : AfconRestaurant.fromMap(row);
});

final restaurantDishesProvider = FutureProvider.autoDispose.family<List<RestaurantDish>, String>((ref, id) async {
  final rows = await _db
      .from('afcon_restaurant_dishes')
      .select()
      .eq('restaurant_id', id)
      .order('created_at', ascending: false);
  return rows.map(RestaurantDish.fromMap).toList();
});

final restaurantHeroProvider = FutureProvider.autoDispose<List<RestaurantHeroImage>>((ref) async {
  final rows = await _db.from('afcon_restaurant_hero').select().order('sort_order', ascending: true);
  return rows.map(RestaurantHeroImage.fromMap).toList();
});

final myRestaurantsProvider = FutureProvider.autoDispose<List<AfconRestaurant>>((ref) async {
  final uid = hotelUid;
  if (uid == null) return [];
  final rows = await _db
      .from('afcon_restaurants')
      .select()
      .eq('owner_id', uid)
      .order('created_at', ascending: false);
  return rows.map(AfconRestaurant.fromMap).toList();
});

final adminRestaurantsProvider = FutureProvider.autoDispose<List<AfconRestaurant>>((ref) async {
  final rows = await _db.from('afcon_restaurants').select().order('created_at', ascending: false);
  return rows.map(AfconRestaurant.fromMap).toList();
});

final ownerDishCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final rs = await ref.watch(myRestaurantsProvider.future);
  if (rs.isEmpty) return 0;
  final rows = await _db
      .from('afcon_restaurant_dishes')
      .select('id')
      .inFilter('restaurant_id', rs.map((r) => r.id).toList());
  return rows.length;
});

final ownerRBookingsProvider = FutureProvider.autoDispose<List<RestaurantBooking>>((ref) async {
  final rs = await ref.watch(myRestaurantsProvider.future);
  if (rs.isEmpty) return [];
  final rows = await _db
      .from('afcon_restaurant_bookings')
      .select('*, afcon_restaurants(name)')
      .inFilter('restaurant_id', rs.map((r) => r.id).toList())
      .order('booking_date', ascending: true);
  return rows.map(RestaurantBooking.fromMap).toList();
});

final myRBookingsProvider = FutureProvider.autoDispose<List<RestaurantBooking>>((ref) async {
  final uid = hotelUid;
  if (uid == null) return [];
  final rows = await _db
      .from('afcon_restaurant_bookings')
      .select('*, afcon_restaurants(name)')
      .eq('user_id', uid)
      .order('booking_date', ascending: false);
  return rows.map(RestaurantBooking.fromMap).toList();
});

void refreshRestaurants(WidgetRef ref) {
  ref.invalidate(restaurantsProvider);
  ref.invalidate(restaurantHomeProvider);
  ref.invalidate(myRestaurantsProvider);
  ref.invalidate(adminRestaurantsProvider);
  ref.invalidate(restaurantDishesProvider);
  ref.invalidate(ownerDishCountProvider);
}

// ─── Actions ───
class RestaurantRepo {
  RestaurantRepo._();

  static Future<String> uploadImage(PickedImg img, String folder) async {
    final path = '$folder/${DateTime.now().microsecondsSinceEpoch}.${img.ext}';
    final mime = img.ext == 'jpg' ? 'jpeg' : img.ext;
    await _db.storage
        .from('afcon-restaurants')
        .uploadBinary(path, img.bytes, fileOptions: FileOptions(contentType: 'image/$mime'));
    return _db.storage.from('afcon-restaurants').getPublicUrl(path);
  }

  // Restaurants
  static Future<void> saveRestaurant(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _db.from('afcon_restaurants').insert(data);
    } else {
      await _db.from('afcon_restaurants').update(data).eq('id', id);
    }
  }

  static Future<void> deleteRestaurant(String id) => _db.from('afcon_restaurants').delete().eq('id', id);
  static Future<void> moderate(String id, String status) =>
      _db.from('afcon_restaurants').update({'status': status}).eq('id', id);
  static Future<void> setFeatured(String id, bool v) =>
      _db.from('afcon_restaurants').update({'is_featured': v}).eq('id', id);

  /// Admin : « À l'affiche » / « Les plus populaires » (restaurant ou plat).
  /// field = is_spotlight | is_popular (verrouillé côté base pour les non-admins)
  static Future<void> setFlag(bool isDish, String id, String field, bool v) =>
      _db.from(isDish ? 'afcon_restaurant_dishes' : 'afcon_restaurants').update({field: v}).eq('id', id);

  // Plats
  static Future<void> saveDish(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await _db.from('afcon_restaurant_dishes').insert(data);
    } else {
      await _db.from('afcon_restaurant_dishes').update(data).eq('id', id);
    }
  }

  static Future<void> setDishAvailable(String id, bool v) =>
      _db.from('afcon_restaurant_dishes').update({'is_available': v}).eq('id', id);
  static Future<void> deleteDish(String id) => _db.from('afcon_restaurant_dishes').delete().eq('id', id);

  // Réservations de table
  static Future<void> createBooking(Map<String, dynamic> data) => _db.from('afcon_restaurant_bookings').insert(data);
  static Future<void> setBookingStatus(String id, String status) =>
      _db.from('afcon_restaurant_bookings').update({'status': status}).eq('id', id);

  // Hero (admin)
  static Future<void> addHero(List<PickedImg> imgs) async {
    var order = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (final img in imgs) {
      final url = await uploadImage(img, 'hero');
      await _db.from('afcon_restaurant_hero').insert({'image_url': url, 'sort_order': order++});
    }
  }

  static Future<void> deleteHero(String id) => _db.from('afcon_restaurant_hero').delete().eq('id', id);
}
