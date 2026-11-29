// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_news_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📰 ACTUALITÉ — sanitization XSS appliquée à la lecture ET à l'écriture
// ─ sanitizedTitle / sanitizedBody : sortie sûre quelle que soit la source
// ─ readingTimeMinutes : 250 mots/minute sur le texte extrait
// ─ imageUrl validée (http/https) : aucun chargement d'URL piégée
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

class AfconNews {
  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String? author;
  final DateTime publishedAt;
  final List<String> relatedTeamIds;
  final List<String> relatedMatchIds;
  final List<String> tags;
  final bool isBreakingNews;
  final bool isFeatured;
  final int viewsCount;
  final int likesCount;
  final String? category;
  final bool isPublished;

  const AfconNews({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    this.author,
    required this.publishedAt,
    this.relatedTeamIds = const [],
    this.relatedMatchIds = const [],
    this.tags = const [],
    this.isBreakingNews = false,
    this.isFeatured = false,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.category,
    this.isPublished = false,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconNews.fromJson(Map<String, dynamic> json) {
    return AfconNews(
      id: afconString(json['id'] ?? json['articleId']),
      title: AfconSanitizer.sanitizeLine(
        afconString(json['title'] ?? json['headline']),
        maxLength: 220,
      ),
      // Le HTML est conservé tel quel : la sanitization est appliquée
      // à la lecture via sanitizedBody (source unique de vérité UI).
      body: afconString(json['body'] ?? json['content']),
      imageUrl: AfconSanitizer.sanitizeMediaUrl(
        afconStringOrNull(json['imageUrl'] ?? json['image'] ?? json['cover']),
      ),
      author: AfconSanitizer.sanitizeLine(
        afconString(json['author'] ?? json['byline']),
        maxLength: 80,
      ).nullIfEmpty,
      publishedAt: afconDate(
        json['publishedAt'] ?? json['createdAt'] ?? json['date'],
      ),
      relatedTeamIds: afconStringList(json['relatedTeamIds'] ?? json['teams']),
      relatedMatchIds: afconStringList(json['relatedMatchIds'] ?? json['matches']),
      tags: afconStringList(json['tags'])
          .map((t) => AfconSanitizer.sanitizeLine(t, maxLength: 40))
          .where((t) => t.isNotEmpty)
          .toList(growable: false),
      isBreakingNews: afconBool(json['isBreakingNews'] ?? json['breaking']),
      isFeatured: afconBool(json['isFeatured'] ?? json['featured']),
      viewsCount: afconInt(json['viewsCount'] ?? json['views']).clamp(0, 1 << 31),
      likesCount: afconInt(json['likesCount'] ?? json['likes']).clamp(0, 1 << 31),
      category: AfconSanitizer.sanitizeLine(
        afconString(json['category']),
        maxLength: 40,
      ).nullIfEmpty,
      isPublished: afconBool(json['isPublished'] ?? json['published']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': sanitizedTitle,
        'body': sanitizedBody,
        'imageUrl': imageUrl,
        'author': author,
        'publishedAt': publishedAt.toUtc().toIso8601String(),
        'relatedTeamIds': relatedTeamIds,
        'relatedMatchIds': relatedMatchIds,
        'tags': tags,
        'isBreakingNews': isBreakingNews,
        'isFeatured': isFeatured,
        'viewsCount': viewsCount,
        'likesCount': likesCount,
        'category': category,
        'isPublished': isPublished,
      };

  // ═════════════════════════════════════════════════════════════════════
  // 🛡️ SORTIES SÛRES
  // ═════════════════════════════════════════════════════════════════════

  String get sanitizedTitle => AfconSanitizer.sanitizeLine(title, maxLength: 220);

  String get sanitizedBody => AfconSanitizer.sanitizeHtml(body);

  /// Texte brut extrait du HTML sanitizé (recherche, résumé, partage).
  String get plainBody => AfconSanitizer.sanitizeText(body, maxLength: 20000);

  String get excerpt {
    final text = plainBody;
    if (text.length <= 180) return text;
    final cut = text.substring(0, 180);
    final lastSpace = cut.lastIndexOf(' ');
    return '${lastSpace > 120 ? cut.substring(0, lastSpace) : cut}…';
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📊 INDICATEURS
  // ═════════════════════════════════════════════════════════════════════

  int get readingTimeMinutes {
    final words = plainBody.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (words == 0) return 1;
    return (words / 250).ceil().clamp(1, 60);
  }

  bool get hasImage => (imageUrl ?? '').isNotEmpty;

  bool get isFresh =>
      DateTime.now().difference(publishedAt) < const Duration(hours: 6);

  Duration get age => DateTime.now().difference(publishedAt);

  /// Score de tendance : engagement amorti par l'ancienneté.
  double get trendingScore {
    final hours = age.inMinutes / 60.0;
    final gravity = (hours + 2) * (hours + 2);
    return (viewsCount + likesCount * 12) / gravity;
  }

  bool matchesTag(String tag) =>
      tags.any((t) => t.toLowerCase() == tag.toLowerCase());

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconNews copyWith({
    String? id,
    String? title,
    String? body,
    Object? imageUrl = kAfconUnset,
    Object? author = kAfconUnset,
    DateTime? publishedAt,
    List<String>? relatedTeamIds,
    List<String>? relatedMatchIds,
    List<String>? tags,
    bool? isBreakingNews,
    bool? isFeatured,
    int? viewsCount,
    int? likesCount,
    Object? category = kAfconUnset,
    bool? isPublished,
  }) =>
      AfconNews(
        id: id ?? this.id,
        title: title ?? this.title,
        body: body ?? this.body,
        imageUrl: afconResolve<String>(imageUrl, this.imageUrl),
        author: afconResolve<String>(author, this.author),
        publishedAt: publishedAt ?? this.publishedAt,
        relatedTeamIds: relatedTeamIds ?? this.relatedTeamIds,
        relatedMatchIds: relatedMatchIds ?? this.relatedMatchIds,
        tags: tags ?? this.tags,
        isBreakingNews: isBreakingNews ?? this.isBreakingNews,
        isFeatured: isFeatured ?? this.isFeatured,
        viewsCount: viewsCount ?? this.viewsCount,
        likesCount: likesCount ?? this.likesCount,
        category: afconResolve<String>(category, this.category),
        isPublished: isPublished ?? this.isPublished,
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconNews &&
          other.id == id &&
          other.title == title &&
          other.body == body &&
          other.imageUrl == imageUrl &&
          other.author == author &&
          other.publishedAt == publishedAt &&
          afconListEquals(other.relatedTeamIds, relatedTeamIds) &&
          afconListEquals(other.relatedMatchIds, relatedMatchIds) &&
          afconListEquals(other.tags, tags) &&
          other.isBreakingNews == isBreakingNews &&
          other.isFeatured == isFeatured &&
          other.viewsCount == viewsCount &&
          other.likesCount == likesCount &&
          other.category == category &&
          other.isPublished == isPublished;

  @override
  int get hashCode => Object.hashAll([
        id, title, body, imageUrl, author, publishedAt,
        afconListHash(relatedTeamIds), afconListHash(relatedMatchIds),
        afconListHash(tags), isBreakingNews, isFeatured,
        viewsCount, likesCount, category, isPublished,
      ]);

  @override
  String toString() => 'AfconNews($id, $sanitizedTitle, ${category ?? "—"})';
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => trim().isEmpty ? null : this;
}
