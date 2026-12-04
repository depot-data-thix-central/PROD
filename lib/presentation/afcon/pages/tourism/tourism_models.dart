// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_models.dart
// 🧭 Modèles Tourisme CAN 2027
// ═══════════════════════════════════════════════════════════════════════════

enum TKind { site, circuit, guide, activity, agency, video }

extension TKindX on TKind {
  String get table => switch (this) {
        TKind.site => 'tourism_sites',
        TKind.circuit => 'tourism_circuits',
        TKind.guide => 'tourism_guides',
        TKind.activity => 'tourism_activities',
        TKind.agency => 'tourism_agencies',
        TKind.video => 'tourism_videos',
      };

  String get nameCol => (this == TKind.site || this == TKind.guide || this == TKind.agency) ? 'name' : 'title';

  String get imageCol => switch (this) {
        TKind.guide => 'photo_url',
        TKind.agency => 'logo_url',
        TKind.video => 'thumbnail',
        _ => 'image_url',
      };
}

// ─── Parsing défensif ───
String tS(Map m, String k, [String d = '']) => (m[k] ?? d).toString();

double tD(Map m, String k, [double d = 0]) {
  final v = m[k];
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? d;
}

int tI(Map m, String k, [int d = 0]) {
  final v = m[k];
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? d;
}

bool tB(Map m, String k) => m[k] == true;

List<String> tList(Map m, String k) {
  final v = m[k];
  if (v is List) return v.map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
  return const [];
}

String? youtubeThumb(String url) {
  final r = RegExp(r'(?:v=|youtu\.be/|embed/|shorts/)([A-Za-z0-9_-]{11})').firstMatch(url);
  return r == null ? null : 'https://img.youtube.com/vi/${r.group(1)}/hqdefault.jpg';
}

// ─── Élément générique affiché dans les cartes ───
class TItem {
  final TKind kind;
  final String id, title, subtitle, image, city, ownerId;
  final List<String> cities;
  final double price, rating, durH;
  final int discount, reviews, days;
  final bool wonder, spotlight, popular, verified;
  final String? video;
  final Map<String, dynamic> raw;

  const TItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.city,
    required this.ownerId,
    required this.cities,
    required this.price,
    required this.rating,
    required this.durH,
    required this.discount,
    required this.reviews,
    required this.days,
    required this.wonder,
    required this.spotlight,
    required this.popular,
    required this.verified,
    required this.video,
    required this.raw,
  });

  double? get oldPrice => discount > 0 && discount < 100 && price > 0 ? price * 100 / (100 - discount) : null;

  factory TItem.fromMap(TKind k, Map<String, dynamic> m) {
    final cities = switch (k) {
      TKind.circuit || TKind.guide => tList(m, 'cities'),
      _ => [tS(m, 'city')].where((e) => e.isNotEmpty).toList(),
    };
    var image = tS(m, k.imageCol);
    if (k == TKind.video && image.isEmpty) image = youtubeThumb(tS(m, 'url')) ?? '';

    final subtitle = switch (k) {
      TKind.site => [tS(m, 'city'), tS(m, 'country')].where((e) => e.isNotEmpty).join(', '),
      TKind.circuit => cities.join(' · '),
      TKind.guide => tList(m, 'languages').join(' · '),
      _ => tS(m, 'city'),
    };
    final price = switch (k) {
      TKind.guide => tD(m, 'price_per_day'),
      TKind.agency || TKind.video => 0.0,
      _ => tD(m, 'price_usd'),
    };
    final video = switch (k) {
      TKind.video => tS(m, 'url'),
      TKind.site || TKind.circuit => tS(m, 'video_url'),
      _ => '',
    };

    return TItem(
      kind: k,
      id: tS(m, 'id'),
      title: tS(m, k.nameCol),
      subtitle: subtitle,
      image: image,
      city: cities.isEmpty ? '' : cities.first,
      ownerId: tS(m, 'owner_id'),
      cities: cities,
      price: price,
      rating: tD(m, 'rating'),
      durH: tD(m, 'duration_h'),
      discount: tI(m, 'discount'),
      reviews: tI(m, 'reviews_count'),
      days: tI(m, 'days'),
      wonder: tB(m, 'is_wonder'),
      spotlight: tB(m, 'is_spotlight'),
      popular: tB(m, 'is_popular'),
      verified: tB(m, 'verified'),
      video: video.isEmpty ? null : video,
      raw: m,
    );
  }
}

// ─── Catalogue chargé une fois, sections dérivées côté client ───
class TCatalog {
  final List<TItem> sites, circuits, guides, activities, agencies, videos;
  const TCatalog({
    required this.sites,
    required this.circuits,
    required this.guides,
    required this.activities,
    required this.agencies,
    required this.videos,
  });

  List<TItem> get wonders => sites.where((e) => e.wonder).toList();
  List<TItem> get spotlight => [...sites, ...circuits, ...activities, ...guides].where((e) => e.spotlight).toList();
  List<TItem> get popular => [...sites, ...circuits, ...activities].where((e) => e.popular).toList();
  List<TItem> get promo => [...sites, ...circuits, ...activities].where((e) => e.discount > 0).toList();
}

class TFilter {
  final String query;
  final String? city;
  final TKind? kind;
  const TFilter({this.query = '', this.city, this.kind});

  bool get isActive => query.isNotEmpty || city != null;

  TFilter copyWith({String? query, String? city, TKind? kind, bool clearCity = false, bool clearKind = false}) => TFilter(
        query: query ?? this.query,
        city: clearCity ? null : (city ?? this.city),
        kind: clearKind ? null : (kind ?? this.kind),
      );
}

class THero {
  final String id, url;
  const THero(this.id, this.url);
  factory THero.fromMap(Map<String, dynamic> m) => THero(tS(m, 'id'), tS(m, 'url'));
}
