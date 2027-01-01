// Modèle unifié des 16 modules — extensible, non destructif.
// N'altère AUCUN modèle existant : adaptateurs en lecture seule.
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/models/opportunity_item.dart';

enum DiscoveryKind {
  learning, people, talent, project, program, competition, investor, mentor,
  partnership, mission, question, newMember, challenge, local, collection, deal,
}

// Ordre recommandé (cahier §5)
const kDiscoveryOrder = DiscoveryKind.values;

DiscoveryKind dscKindFrom(String s) =>
    DiscoveryKind.values.firstWhere((k) => k.name == s, orElse: () => DiscoveryKind.project);

String _s(dynamic v) => v == null ? '' : '$v';
DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');
double? _d(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
int? _i(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
List<String> _sl(dynamic v) => v is List ? v.map((e) => '$e').where((e) => e.isNotEmpty).toList() : const [];

class DiscoveryItem {
  final String id;
  final DiscoveryKind kind;
  final String title, subtitle, body;
  final String? imageUrl, avatarUrl, userId, location, country, city, language;
  final String? category, durationLabel, level, availability, externalUrl, ctaRoute, conditions;
  final List<String> tags;
  final double? price; final String currency; final bool? isFree;
  final bool verified, featured, certifying;
  final int? mutual, answerCount, participants;
  final DateTime? startsAt, deadline, createdAt;
  final String? connStatus, connRequestId; // people : none|pendingSent (réel serveur)
  final Map<String, dynamic> meta;

  const DiscoveryItem({
    required this.id, required this.kind, required this.title,
    this.subtitle = '', this.body = '', this.imageUrl, this.avatarUrl, this.userId,
    this.location, this.country, this.city, this.language, this.category,
    this.durationLabel, this.level, this.availability, this.externalUrl, this.ctaRoute,
    this.conditions, this.tags = const [], this.price, this.currency = 'USD', this.isFree,
    this.verified = false, this.featured = false, this.certifying = false,
    this.mutual, this.answerCount, this.participants,
    this.startsAt, this.deadline, this.createdAt, this.connStatus, this.connRequestId,
    this.meta = const {},
  });

  String get saveKey => 'dsc:${kind.name}:$id';
  bool get isPerson => userId != null && (kind == DiscoveryKind.people || kind == DiscoveryKind.talent || kind == DiscoveryKind.mentor || kind == DiscoveryKind.newMember);
  bool get isExpired => deadline != null && deadline!.isBefore(DateTime.now());
  String get shareUrl => 'https://thix.id/discover/${kind.name}/$id';

  String get ctaLabel => switch (kind) {
    DiscoveryKind.learning => "S'inscrire",
    DiscoveryKind.people || DiscoveryKind.newMember => 'Se connecter',
    DiscoveryKind.talent => 'Voir le profil',
    DiscoveryKind.project => 'Rejoindre le projet',
    DiscoveryKind.investor => 'Voir le profil',
    DiscoveryKind.program => isExpired ? 'Découvrir le programme' : 'Postuler',
    DiscoveryKind.competition => 'Participer',
    DiscoveryKind.mentor => 'Demander un accompagnement',
    DiscoveryKind.partnership => 'Proposer un partenariat',
    DiscoveryKind.mission => 'Participer',
    DiscoveryKind.question => 'Répondre',
    DiscoveryKind.challenge => 'Relever le défi',
    DiscoveryKind.local => 'Découvrir',
    DiscoveryKind.collection => 'Consulter',
    DiscoveryKind.deal => "Profiter de l'offre",
  };

  String get secondaryLabel => switch (kind) {
    DiscoveryKind.learning => 'Voir la formation',
    DiscoveryKind.project => 'Voir le projet',
    DiscoveryKind.mentor => 'Découvrir le mentor',
    DiscoveryKind.question => 'Voir les réponses',
    DiscoveryKind.mission || DiscoveryKind.local => "Découvrir l'initiative",
    _ => 'Détails',
  };

  // ─── Adaptateurs (lecture seule des sources existantes) ───
  factory DiscoveryItem.fromConnection(NetworkConnection c, {String? connStatus, String? requestId}) => DiscoveryItem(
    id: c.id, kind: DiscoveryKind.people, title: c.name, subtitle: c.title,
    avatarUrl: c.avatar, userId: c.id, mutual: c.mutualConnections,
    connStatus: connStatus ?? 'none', connRequestId: requestId,
  );

  factory DiscoveryItem.fromProfile(Map<String, dynamic> m, DiscoveryKind kind) => DiscoveryItem(
    id: _s(m['id']), kind: kind, title: _s(m['display_name']).isEmpty ? 'Membre THIX' : _s(m['display_name']),
    subtitle: _s(m['profession']), body: _s(m['bio']),
    avatarUrl: _s(m['avatar_url']).isEmpty ? null : _s(m['avatar_url']),
    userId: _s(m['id']),
    verified: m['is_verified'] == true,
    availability: _s(m['availability_status']).isEmpty ? null : _s(m['availability_status']),
    certifying: _s(m['certification_status']) == 'certified',
    createdAt: _dt(m['created_at']),
    language: _s(m['language']).isEmpty ? null : _s(m['language']),
  );

  factory DiscoveryItem.fromTraining(Map<String, dynamic> m) => DiscoveryItem(
    id: _s(m['id']), kind: DiscoveryKind.learning, title: _s(m['title']),
    subtitle: _s(m['instructor_name']).isEmpty ? 'THIX Learning' : _s(m['instructor_name']),
    body: _s(m['tagline']), imageUrl: _s(m['image_url']).isEmpty ? null : _s(m['image_url']),
    category: _s(m['category']).isEmpty ? 'Formation' : _s(m['category']),
    durationLabel: _s(m['duration_label']).isEmpty ? null : _s(m['duration_label']),
    level: _s(m['level']).isEmpty ? null : _s(m['level']),
    language: _s(m['language']).isEmpty ? null : _s(m['language']),
    price: m['is_free'] == true ? 0 : _d(m['price_amount']),
    currency: _s(m['currency']).isEmpty ? 'USD' : _s(m['currency']),
    isFree: m['is_free'] == true,
    certifying: m['certification_included'] == true,
    startsAt: _dt(m['starts_at']), deadline: _dt(m['deadline']),
    featured: m['is_featured'] == true,
    ctaRoute: _s(m['cta_route']).isEmpty ? null : _s(m['cta_route']),
    createdAt: _dt(m['created_at']),
    participants: _i(m['enrolled_count']),
  );

  factory DiscoveryItem.fromOpportunity(OpportunityItem o, DiscoveryKind kind) => DiscoveryItem(
    id: o.id, kind: kind, title: o.title, subtitle: o.organizer, body: o.description,
    imageUrl: o.imageAssetPath, category: o.category, location: o.location,
    deadline: o.deadline, externalUrl: (o.applyUrl ?? '').isEmpty ? null : o.applyUrl,
    tags: o.eligibility, createdAt: o.createdAt,
    conditions: o.eligibility.isEmpty ? null : o.eligibility.join(' · '),
    meta: {'reward': o.rewardLabel},
  );

  factory DiscoveryItem.fromRow(Map<String, dynamic> m) {
    final kind = dscKindFrom(_s(m['kind']));
    final profile = m['profile'];
    final p = profile is Map ? Map<String, dynamic>.from(profile) : null;
    return DiscoveryItem(
      id: _s(m['id']), kind: kind, title: _s(m['title']),
      subtitle: _s(m['organization']).isNotEmpty ? _s(m['organization']) : (p != null ? _s(p['display_name']) : ''),
      body: _s(m['description']),
      imageUrl: _s(m['image_url']).isEmpty ? null : _s(m['image_url']),
      avatarUrl: p != null && _s(p['avatar_url']).isNotEmpty ? _s(p['avatar_url']) : null,
      userId: _s(m['target_user_id']).isEmpty ? null : _s(m['target_user_id']),
      verified: p != null && p['is_verified'] == true,
      category: _s(m['category']).isEmpty ? null : _s(m['category']),
      tags: _sl(m['tags']),
      country: _s(m['country']).isEmpty ? null : _s(m['country']),
      city: _s(m['city']).isEmpty ? null : _s(m['city']),
      location: [_s(m['city']), _s(m['country'])].where((e) => e.isNotEmpty).join(', ').isEmpty ? null : [_s(m['city']), _s(m['country'])].where((e) => e.isNotEmpty).join(', '),
      language: _s(m['language']).isEmpty ? null : _s(m['language']),
      price: _d(m['price_amount']), currency: _s(m['currency']).isEmpty ? 'USD' : _s(m['currency']),
      isFree: m['is_free'] as bool?,
      durationLabel: _s(m['duration_label']).isEmpty ? null : _s(m['duration_label']),
      level: _s(m['level']).isEmpty ? null : _s(m['level']),
      externalUrl: _s(m['external_url']).isEmpty ? null : _s(m['external_url']),
      ctaRoute: _s(m['cta_route']).isEmpty ? null : _s(m['cta_route']),
      conditions: _s(m['conditions']).isEmpty ? null : _s(m['conditions']),
      startsAt: _dt(m['starts_at']), deadline: _dt(m['deadline']),
      featured: m['is_featured'] == true, createdAt: _dt(m['created_at']),
      meta: Map<String, dynamic>.from(m['meta'] as Map? ?? const {}),
    );
  }

  factory DiscoveryItem.fromQuestion(Map<String, dynamic> m) {
    final profile = m['profile'];
    final p = profile is Map ? Map<String, dynamic>.from(profile) : null;
    return DiscoveryItem(
      id: _s(m['id']), kind: DiscoveryKind.question, title: _s(m['title']),
      subtitle: p != null ? _s(p['display_name']) : 'Membre THIX',
      avatarUrl: p != null ? _s(m['profile']['avatar_url']) : null,
      body: _s(m['body']), category: _s(m['sector']).isEmpty ? null : _s(m['sector']),
      language: _s(m['language']).isEmpty ? null : _s(m['language']),
      answerCount: _i(m['answer_count']) ?? 0, createdAt: _dt(m['created_at']),
      userId: _s(m['user_id']).isEmpty ? null : _s(m['user_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'kind': kind.name, 'title': title, 'subtitle': subtitle, 'body': body,
    'image_url': imageUrl, 'avatar_url': avatarUrl, 'user_id': userId,
    'category': category, 'tags': tags, 'country': country, 'city': city,
    'language': language, 'price': price, 'currency': currency, 'is_free': isFree,
    'duration_label': durationLabel, 'level': level, 'external_url': externalUrl,
    'cta_route': ctaRoute, 'conditions': conditions, 'verified': verified,
    'starts_at': startsAt?.toIso8601String(), 'deadline': deadline?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(), 'meta': meta,
  };
}
