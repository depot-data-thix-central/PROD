// lib/models/hub_mix_item.dart
// Modèle unifié du « Mix Intelligent » + adaptateurs depuis les modèles EXISTANTS du dépôt.
import 'package:thix_id/models/news_article.dart';
import 'package:thix_id/models/event_model.dart';
import 'package:thix_id/models/opportunity_item.dart';
import 'package:thix_id/models/media_content.dart';

enum MixKind { market, info, event, formation, opportunity, poll, video }

MixKind mixKindFrom(String s) =>
    MixKind.values.firstWhere((k) => k.name == s, orElse: () => MixKind.info);

class MixPollOption {
  final String id;
  final String label;
  const MixPollOption(this.id, this.label);
  factory MixPollOption.fromJson(Map<String, dynamic> m) =>
      MixPollOption('${m['id']}', '${m['label'] ?? ''}');
  Map<String, dynamic> toJson() => {'id': id, 'label': label};
}

String _s(dynamic v) => v == null ? '' : '$v';
DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');
double? _d(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
int? _i(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
List<String> _sl(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];

class HubMixItem {
  final String id;
  final MixKind kind;
  final String title, subtitle, body, authorName;
  final String? imageUrl, videoUrl, authorAvatar, location, ctaRoute, externalUrl;
  final List<String> badges, tags;
  final double? price, rating;
  final String currency;
  final DateTime? startsAt, endsAt, deadline;
  final int? seatsTotal, seatsTaken, reviewsCount;
  final bool featured;
  final List<MixPollOption> pollOptions;
  final Map<String, dynamic> meta;
  final DateTime createdAt;

  const HubMixItem({
    required this.id, required this.kind, required this.title,
    this.subtitle = '', this.body = '', this.authorName = '',
    this.imageUrl, this.videoUrl, this.authorAvatar, this.location,
    this.ctaRoute, this.externalUrl, this.badges = const [], this.tags = const [],
    this.price, this.rating, this.currency = 'USD',
    this.startsAt, this.endsAt, this.deadline,
    this.seatsTotal, this.seatsTaken, this.reviewsCount,
    this.featured = false, this.pollOptions = const [], this.meta = const {},
    required this.createdAt,
  });

  String get saveKey => '${kind.name}:$id';
  String get shareUrl => 'https://thix.id/hub/${kind.name}/$id';
  int? get seatsLeft => (seatsTotal != null && seatsTaken != null) ? seatsTotal! - seatsTaken! : null;

  String get defaultRoute => switch (kind) {
    MixKind.market => '/market', MixKind.info => '/thix-info',
    MixKind.event => '/thix-event', MixKind.formation => '/education',
    MixKind.opportunity => '/opportunities', MixKind.poll => '/network',
    MixKind.video => '/thix-media',
  };

  String get ctaLabel => switch (kind) {
    MixKind.market => 'Commander', MixKind.info => "Lire l'article",
    MixKind.event => 'Voir / Réserver', MixKind.formation => 'Voir / Réserver',
    MixKind.opportunity => 'Saisir', MixKind.poll => 'Voter', MixKind.video => 'Regarder',
  };

  String get reason => _s(meta['reason']).isNotEmpty ? _s(meta['reason']) : switch (kind) {
    MixKind.market => 'À la une · sélection THIX Market',
    MixKind.info => 'À la une · rédaction THIX Info',
    MixKind.event => 'Événement populaire près de vous',
    MixKind.formation => 'Formation recommandée pour votre profil',
    MixKind.opportunity => 'Opportunité récente · correspond à votre activité',
    MixKind.poll => 'Sondage de la communauté THIX Pro',
    MixKind.video => 'Vidéo tendance sur THIX Dia',
  };

  /// Indicateurs d'urgence / dates limites (étiquettes dynamiques).
  String? get urgencyLabel {
    final now = DateTime.now();
    if (deadline != null) {
      final d = deadline!.difference(now);
      if (d.isNegative) return 'Expiré';
      if (d.inHours < 24) return 'Expire dans ${d.inHours} h';
      if (d.inDays <= 3) return 'Expire dans ${d.inDays} j';
    }
    final left = seatsLeft;
    if (left != null && left <= 0) return 'Complet';
    if (left != null && left <= 5) return 'Dernières places';
    if (endsAt != null) {
      final d = endsAt!.difference(now);
      if (!d.isNegative && d.inHours < 24) return 'Se termine bientôt';
    }
    return null;
  }

  // ─── ADAPTATEURS DEPUIS LES MODÈLES EXISTANTS ───
  factory HubMixItem.fromNews(NewsArticle a) => HubMixItem(
    id: a.id, kind: MixKind.info, title: a.title, subtitle: a.summary ?? '',
    body: a.content, imageUrl: a.imageUrl, authorName: 'THIX Info',
    badges: [if (a.isFeatured) 'verified', if (a.isBreaking) 'breaking'],
    tags: [a.category], featured: a.isFeatured, createdAt: a.publishedAt,
    meta: {'views': a.viewsCount, 'category': a.category},
  );

  factory HubMixItem.fromEvent(Event e) => HubMixItem(
    id: e.id, kind: MixKind.event, title: e.title, subtitle: e.location,
    body: e.description, imageUrl: e.imageUrl ?? e.bannerUrl,
    authorName: e.organizerName ?? 'THIX Events', authorAvatar: null,
    badges: [if (e.isFeatured) 'verified'], tags: [e.category],
    price: e.isFree ? 0 : e.price, currency: e.priceCurrency,
    location: e.city, startsAt: e.startDate, endsAt: e.endDate,
    seatsTotal: e.capacity,
    seatsTaken: (e.capacity != null && e.remainingTickets != null) ? e.capacity! - e.remainingTickets! : null,
    featured: e.isFeatured, createdAt: e.createdAt,
    meta: {'views': e.viewsCount, 'likes': e.likesCount, 'is_free': e.isFree},
  );

  factory HubMixItem.fromOpportunity(OpportunityItem o) => HubMixItem(
    id: o.id, kind: MixKind.opportunity, title: o.title, subtitle: o.organizer,
    body: o.description, imageUrl: o.imageAssetPath, authorName: o.organizer,
    location: o.location, deadline: o.deadline, tags: [o.category],
    externalUrl: (o.applyUrl ?? '').isEmpty ? null : o.applyUrl,
    createdAt: o.createdAt,
    meta: {'reward': o.rewardLabel, 'deadline_label': o.deadlineLabel, 'eligibility': o.eligibility},
  );

  factory HubMixItem.fromProduct(Map<String, dynamic> m) {
    final shop = m['shop'];
    final shopName = shop is Map ? _s(shop['name']) : (shop is List && shop.isNotEmpty ? _s(shop.first['name']) : '');
    final old = _d(m['price']); final disc = _d(m['discount_price']);
    return HubMixItem(
      id: _s(m['id']), kind: MixKind.market, title: _s(m['title']),
      subtitle: _s(m['brand']).isNotEmpty ? _s(m['brand']) : shopName,
      imageUrl: _s(m['image_url']).isEmpty ? null : _s(m['image_url']),
      authorName: shopName.isEmpty ? 'THIX Market' : shopName,
      badges: const ['company'], price: disc ?? old, currency: _s(m['currency']).isEmpty ? 'USD' : _s(m['currency']),
      location: _s(m['city']).isEmpty ? null : _s(m['city']),
      featured: m['is_featured'] == true, createdAt: _dt(m['created_at']) ?? DateTime.now(),
      meta: {'stock': _i(m['stock']), if (disc != null && old != null) 'old_price': old},
    );
  }

  factory HubMixItem.fromTraining(Map<String, dynamic> m) => HubMixItem(
    id: _s(m['id']), kind: MixKind.formation, title: _s(m['title']),
    subtitle: _s(m['instructor_name']), imageUrl: _s(m['image_url']).isEmpty ? null : _s(m['image_url']),
    authorName: _s(m['instructor_name']).isEmpty ? 'THIX Learning' : _s(m['instructor_name']),
    authorAvatar: _s(m['instructor_avatar']).isEmpty ? null : _s(m['instructor_avatar']),
    badges: [if (m['certification_included'] == true) 'certified', 'trainer'],
    tags: [_s(m['category']).isEmpty ? 'Formation' : _s(m['category'])],
    price: m['is_free'] == true ? 0 : _d(m['price_amount']),
    currency: _s(m['currency']).isEmpty ? 'USD' : _s(m['currency']),
    rating: _d(m['rating']), reviewsCount: _i(m['reviews_count']),
    seatsTotal: _i(m['seats_total']), seatsTaken: _i(m['enrolled_count']),
    startsAt: _dt(m['starts_at']), deadline: _dt(m['deadline']),
    featured: m['is_featured'] == true,
    ctaRoute: _s(m['cta_route']).isEmpty ? null : _s(m['cta_route']),
    createdAt: _dt(m['created_at']) ?? DateTime.now(),
    meta: {'level': _s(m['level']), 'delivery': _s(m['delivery_mode'])},
  );

  factory HubMixItem.fromMedia(MediaContent m) => HubMixItem(
    id: m.id, kind: MixKind.video, title: m.title, subtitle: m.subtitle ?? '',
    imageUrl: m.coverUrl.isEmpty ? null : m.coverUrl,
    videoUrl: m.videoUrl.isEmpty ? null : m.videoUrl,
    authorName: 'THIX Dia', badges: [if (m.isTrending) 'trending'],
    tags: [m.type], createdAt: m.createdAt,
    meta: {'views': m.viewCount, 'likes': m.likeCount},
  );

  factory HubMixItem.fromMediaRow(Map<String, dynamic> m) => HubMixItem(
    id: _s(m['id']), kind: MixKind.video, title: _s(m['title']),
    imageUrl: _s(m['cover_url']).isEmpty ? null : _s(m['cover_url']),
    videoUrl: _s(m['video_url']).isEmpty ? null : _s(m['video_url']),
    authorName: 'THIX Dia', tags: [_s(m['type'])],
    createdAt: _dt(m['created_at']) ?? DateTime.now(),
    meta: {'views': _i(m['view_count']) ?? 0},
  );

  factory HubMixItem.fromPoll(Map<String, dynamic> m) => HubMixItem(
    id: _s(m['id']), kind: MixKind.poll, title: _s(m['question']),
    authorName: _s(m['author_name']).isEmpty ? 'THIX Pro' : _s(m['author_name']),
    authorAvatar: _s(m['author_avatar']).isEmpty ? null : _s(m['author_avatar']),
    badges: _sl(m['badges']), endsAt: _dt(m['ends_at']),
    pollOptions: (m['options'] as List? ?? const [])
        .map((e) => MixPollOption.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    createdAt: _dt(m['created_at']) ?? DateTime.now(),
  );

  // ─── Sérialisation (snapshots favoris) ───
  Map<String, dynamic> toJson() => {
    'id': id, 'kind': kind.name, 'title': title, 'subtitle': subtitle, 'body': body,
    'author_name': authorName, 'image_url': imageUrl, 'video_url': videoUrl,
    'author_avatar': authorAvatar, 'location': location, 'cta_route': ctaRoute,
    'external_url': externalUrl, 'badges': badges, 'tags': tags, 'price': price,
    'rating': rating, 'currency': currency,
    'starts_at': startsAt?.toIso8601String(), 'ends_at': endsAt?.toIso8601String(),
    'deadline': deadline?.toIso8601String(), 'seats_total': seatsTotal,
    'seats_taken': seatsTaken, 'reviews_count': reviewsCount, 'featured': featured,
    'poll_options': pollOptions.map((e) => e.toJson()).toList(), 'meta': meta,
    'created_at': createdAt.toIso8601String(),
  };

  factory HubMixItem.fromJson(Map<String, dynamic> m) => HubMixItem(
    id: _s(m['id']), kind: mixKindFrom(_s(m['kind'])), title: _s(m['title']),
    subtitle: _s(m['subtitle']), body: _s(m['body']), authorName: _s(m['author_name']),
    imageUrl: _s(m['image_url']).isEmpty ? null : _s(m['image_url']),
    videoUrl: _s(m['video_url']).isEmpty ? null : _s(m['video_url']),
    authorAvatar: _s(m['author_avatar']).isEmpty ? null : _s(m['author_avatar']),
    location: _s(m['location']).isEmpty ? null : _s(m['location']),
    ctaRoute: _s(m['cta_route']).isEmpty ? null : _s(m['cta_route']),
    externalUrl: _s(m['external_url']).isEmpty ? null : _s(m['external_url']),
    badges: _sl(m['badges']), tags: _sl(m['tags']), price: _d(m['price']),
    rating: _d(m['rating']), currency: _s(m['currency']).isEmpty ? 'USD' : _s(m['currency']),
    startsAt: _dt(m['starts_at']), endsAt: _dt(m['ends_at']), deadline: _dt(m['deadline']),
    seatsTotal: _i(m['seats_total']), seatsTaken: _i(m['seats_taken']),
    reviewsCount: _i(m['reviews_count']), featured: m['featured'] == true,
    pollOptions: (m['poll_options'] as List? ?? const [])
        .map((e) => MixPollOption.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    meta: Map<String, dynamic>.from(m['meta'] as Map? ?? const {}),
    createdAt: _dt(m['created_at']) ?? DateTime.now(),
  );
}
