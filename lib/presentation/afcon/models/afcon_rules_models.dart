// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/models/afcon_rules_models.dart
// 📖 MODÈLES RÈGLES DU TOURNOI — contenu i18n (JSONB) + médias photo/vidéo
// ─ Résolution de langue intelligente : langue → EN → FR → 1re remplie
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

const kRuleLangs = <String>['fr', 'en', 'sw', 'pt', 'ar'];

Map<String, String> _i18n(dynamic v) {
  if (v is! Map) return {};
  final out = <String, String>{};
  v.forEach((k, val) {
    final s = '$val'.trim();
    if (s.isNotEmpty) out['$k'] = s;
  });
  return out;
}

/// Choisit la meilleure langue disponible (repli intelligent).
String pickRuleLang(Map<String, String> map, String lang) {
  if ((map[lang] ?? '').isNotEmpty) return map[lang]!;
  if ((map['en'] ?? '').isNotEmpty) return map['en']!;
  if ((map['fr'] ?? '').isNotEmpty) return map['fr']!;
  for (final v in map.values) {
    if (v.isNotEmpty) return v;
  }
  return '';
}

class AfconRuleMedia {
  final String url;
  final String type; // 'image' | 'video'
  final Map<String, String> caption;
  const AfconRuleMedia({required this.url, this.type = 'image', this.caption = const {}});

  bool get isVideo => type == 'video';

  factory AfconRuleMedia.fromMap(Map<String, dynamic> m) => AfconRuleMedia(
        url: '${m['url'] ?? ''}',
        type: '${m['type'] ?? 'image'}',
        caption: _i18n(m['caption']),
      );

  Map<String, dynamic> toMap() => {'url': url, 'type': type, if (caption.isNotEmpty) 'caption': caption};
}

class AfconRuleSection {
  final String id;
  final int sortOrder;
  final String iconKey, colorKey;
  final Map<String, String> title, body;
  final List<AfconRuleMedia> media;
  final bool isActive;
  final DateTime? updatedAt;

  const AfconRuleSection({
    this.id = '',
    this.sortOrder = 0,
    this.iconKey = 'format',
    this.colorKey = 'green',
    this.title = const {},
    this.body = const {},
    this.media = const [],
    this.isActive = true,
    this.updatedAt,
  });

  String localizedTitle(String lang) => pickRuleLang(title, lang);
  String localizedBody(String lang) => pickRuleLang(body, lang);

  /// Langues réellement remplies (pour les pastilles admin).
  Set<String> get filledLangs => {for (final l in kRuleLangs) if ((title[l] ?? '').isNotEmpty || (body[l] ?? '').isNotEmpty) l};

  factory AfconRuleSection.fromMap(Map<String, dynamic> m) => AfconRuleSection(
        id: '${m['id'] ?? ''}',
        sortOrder: (m['sort_order'] is num) ? (m['sort_order'] as num).toInt() : int.tryParse('${m['sort_order']}') ?? 0,
        iconKey: '${m['icon_key'] ?? 'format'}',
        colorKey: '${m['color_key'] ?? 'green'}',
        title: _i18n(m['title']),
        body: _i18n(m['body']),
        media: ((m['media'] as List?) ?? const []).map((e) => AfconRuleMedia.fromMap(Map<String, dynamic>.from(e as Map))).toList(),
        isActive: m['is_active'] != false,
        updatedAt: DateTime.tryParse('${m['updated_at']}'),
      );

  Map<String, dynamic> toMap() => {
        if (id.isNotEmpty) 'id': id,
        'sort_order': sortOrder,
        'icon_key': iconKey,
        'color_key': colorKey,
        'title': title,
        'body': body,
        'media': [for (final m in media) m.toMap()],
        'is_active': isActive,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  AfconRuleSection copyWith({int? sortOrder, bool? isActive}) => AfconRuleSection(
        id: id, sortOrder: sortOrder ?? this.sortOrder, iconKey: iconKey, colorKey: colorKey,
        title: title, body: body, media: media, isActive: isActive ?? this.isActive, updatedAt: updatedAt,
      );
}

// ─── Mapping icônes / couleurs (charte CAN 2027) ───

const kRuleIconKeys = <String>['format', 'game', 'tiebreak', 'fans', 'app', 'stadium', 'fairplay', 'health', 'ticket', 'glossary'];
const kRuleColorKeys = <String>['green', 'red', 'orange', 'cyan', 'lime', 'yellow', 'violet', 'deep'];

IconData afconRuleIcon(String key) => switch (key) {
      'game' => Icons.sports_soccer_rounded,
      'tiebreak' => Icons.balance_rounded,
      'fans' => Icons.groups_rounded,
      'app' => Icons.smartphone_rounded,
      'stadium' => Icons.stadium_rounded,
      'fairplay' => Icons.handshake_rounded,
      'health' => Icons.health_and_safety_rounded,
      'ticket' => Icons.confirmation_number_rounded,
      'glossary' => Icons.menu_book_rounded,
      _ => Icons.emoji_events_rounded, // format
    };

Color afconRuleColor(String key) => switch (key) {
      'red' => const Color(0xFFE5322D),
      'orange' => const Color(0xFFFF8F1F),
      'cyan' => const Color(0xFF19B9E8),
      'lime' => const Color(0xFF1FCF4A),
      'yellow' => const Color(0xFFFFD500),
      'violet' => const Color(0xFF8B5CF6),
      'deep' => const Color(0xFF0B4D33),
      _ => const Color(0xFF006B3F), // green
    };
