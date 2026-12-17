// lib/presentation/mon_pays/africa/africa_core.dart
//
// AFRICA DÉCOUVERTE / THIX HUB : modèles, pays, thèmes, providers.
// Aucun module market, aucun transfert d'argent dans ce périmètre.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String kDrcCode = 'CD';

SupabaseClient get _db => Supabase.instance.client;

// ============================================================================
// MODES DU HUB
// ============================================================================
enum HubMode {
  decouvrir,
  voyager,
  business,
  etudier,
  diaspora,
}

extension HubModeX on HubMode {
  String get label {
    switch (this) {
      case HubMode.decouvrir:
        return 'Découvrir';
      case HubMode.voyager:
        return 'Voyager';
      case HubMode.business:
        return 'Business';
      case HubMode.etudier:
        return 'Étudier';
      case HubMode.diaspora:
        return 'Diaspora';
    }
  }

  String get description {
    switch (this) {
      case HubMode.decouvrir:
        return 'Cultures, événements et merveilles';
      case HubMode.voyager:
        return 'Visa, ambassades, urgences et transport';
      case HubMode.business:
        return 'Opportunités, entreprises et investissement';
      case HubMode.etudier:
        return 'Bourses, universités et langues';
      case HubMode.diaspora:
        return 'Retour, événements et opportunités au pays';
    }
  }

  IconData get icon {
    switch (this) {
      case HubMode.decouvrir:
        return Icons.public_rounded;
      case HubMode.voyager:
        return Icons.flight_takeoff_rounded;
      case HubMode.business:
        return Icons.business_center_rounded;
      case HubMode.etudier:
        return Icons.school_rounded;
      case HubMode.diaspora:
        return Icons.groups_rounded;
    }
  }
}

// ============================================================================
// TYPES DE CONTENU
// ============================================================================
class AfricaKindDef {
  final String kind;
  final String label;
  final IconData icon;
  final bool countryRequired;

  const AfricaKindDef({
    required this.kind,
    required this.label,
    required this.icon,
    this.countryRequired = false,
  });
}

const List<AfricaKindDef> kAfricaKinds = [
  AfricaKindDef(
    kind: 'hero',
    label: 'Bannière principale',
    icon: Icons.view_carousel_rounded,
  ),
  AfricaKindDef(
    kind: 'profile',
    label: 'Profil du pays',
    icon: Icons.flag_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'authority',
    label: 'Autorité',
    icon: Icons.account_balance_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'news',
    label: 'Actualité',
    icon: Icons.newspaper_rounded,
  ),
  AfricaKindDef(
    kind: 'province',
    label: 'Province / Région',
    icon: Icons.map_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'citizen',
    label: 'Citoyen remarquable',
    icon: Icons.person_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'historical',
    label: 'Figure historique',
    icon: Icons.history_edu_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'moment',
    label: 'Temps fort',
    icon: Icons.emoji_events_rounded,
  ),
  AfricaKindDef(
    kind: 'video',
    label: 'Vidéo / Reportage',
    icon: Icons.play_circle_fill_rounded,
  ),
  AfricaKindDef(
    kind: 'wonder',
    label: 'Merveille / Destination',
    icon: Icons.landscape_rounded,
  ),
  AfricaKindDef(
    kind: 'culture',
    label: 'Culture / Tradition',
    icon: Icons.music_note_rounded,
  ),
  AfricaKindDef(
    kind: 'language',
    label: 'Langue',
    icon: Icons.translate_rounded,
  ),
  AfricaKindDef(
    kind: 'people',
    label: 'Peuple / Communauté',
    icon: Icons.diversity_3_rounded,
  ),
  AfricaKindDef(
    kind: 'figure',
    label: 'Figure emblématique',
    icon: Icons.star_rounded,
  ),
  AfricaKindDef(
    kind: 'event',
    label: 'Événement',
    icon: Icons.event_rounded,
  ),
  AfricaKindDef(
    kind: 'opportunity',
    label: 'Opportunité',
    icon: Icons.work_rounded,
  ),
  AfricaKindDef(
    kind: 'scholarship',
    label: 'Bourse / Formation',
    icon: Icons.school_rounded,
  ),
  AfricaKindDef(
    kind: 'business',
    label: 'Entreprise / Partenaire',
    icon: Icons.business_rounded,
  ),
  AfricaKindDef(
    kind: 'embassy',
    label: 'Ambassade / Consulat',
    icon: Icons.apartment_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'visa',
    label: 'Information visa',
    icon: Icons.badge_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'university',
    label: 'Université / École',
    icon: Icons.account_balance_rounded,
  ),
  AfricaKindDef(
    kind: 'hospital',
    label: 'Hôpital / Clinique',
    icon: Icons.local_hospital_rounded,
  ),
  AfricaKindDef(
    kind: 'festival',
    label: 'Festival',
    icon: Icons.celebration_rounded,
  ),
  AfricaKindDef(
    kind: 'recipe',
    label: 'Plat / Recette',
    icon: Icons.restaurant_rounded,
  ),
  AfricaKindDef(
    kind: 'artist',
    label: 'Artiste / Créateur',
    icon: Icons.palette_rounded,
  ),
  AfricaKindDef(
    kind: 'language_lesson',
    label: 'Leçon de langue',
    icon: Icons.record_voice_over_rounded,
  ),
  AfricaKindDef(
    kind: 'proverb',
    label: 'Proverbe',
    icon: Icons.format_quote_rounded,
  ),
  AfricaKindDef(
    kind: 'transport',
    label: 'Transport',
    icon: Icons.directions_bus_rounded,
  ),
  AfricaKindDef(
    kind: 'emergency',
    label: 'Urgence / Assistance',
    icon: Icons.emergency_rounded,
    countryRequired: true,
  ),
  AfricaKindDef(
    kind: 'investment',
    label: 'Projet d’investissement',
    icon: Icons.trending_up_rounded,
  ),
];

AfricaKindDef kindDefFor(String kind) {
  for (final def in kAfricaKinds) {
    if (def.kind == kind) return def;
  }
  return AfricaKindDef(
    kind: kind,
    label: kind,
    icon: Icons.article_rounded,
  );
}

const Map<HubMode, List<String>> kHubKindsByMode = {
  HubMode.decouvrir: [
    'event',
    'festival',
    'recipe',
    'artist',
    'proverb',
    'language_lesson',
    'wonder',
    'culture',
  ],
  HubMode.voyager: [
    'visa',
    'embassy',
    'emergency',
    'transport',
    'event',
    'hospital',
    'wonder',
    'festival',
  ],
  HubMode.business: [
    'opportunity',
    'business',
    'investment',
    'event',
    'embassy',
    'transport',
    'university',
    'news',
  ],
  HubMode.etudier: [
    'scholarship',
    'university',
    'language_lesson',
    'opportunity',
    'language',
    'event',
    'embassy',
    'visa',
  ],
  HubMode.diaspora: [
    'event',
    'opportunity',
    'investment',
    'embassy',
    'festival',
    'artist',
    'recipe',
    'news',
  ],
};

// ============================================================================
// PAYS
// ============================================================================
class Country {
  final String code;
  final String name;
  final String capital;
  final String region;

  const Country({
    required this.code,
    required this.name,
    required this.capital,
    required this.region,
  });

  String get flag {
    return code
        .toUpperCase()
        .codeUnits
        .map((unit) => String.fromCharCode(unit + 127397))
        .join();
  }
}

const List<String> kRegions = [
  'Tous',
  'Nord',
  'Ouest',
  'Centre',
  'Est',
  'Sud',
];

const List<Country> kCountries = [
  Country(code: 'DZ', name: 'Algérie', capital: 'Alger', region: 'Nord'),
  Country(code: 'AO', name: 'Angola', capital: 'Luanda', region: 'Centre'),
  Country(code: 'BJ', name: 'Bénin', capital: 'Porto-Novo', region: 'Ouest'),
  Country(code: 'BW', name: 'Botswana', capital: 'Gaborone', region: 'Sud'),
  Country(
    code: 'BF',
    name: 'Burkina Faso',
    capital: 'Ouagadougou',
    region: 'Ouest',
  ),
  Country(code: 'BI', name: 'Burundi', capital: 'Gitega', region: 'Est'),
  Country(code: 'CV', name: 'Cap-Vert', capital: 'Praia', region: 'Ouest'),
  Country(code: 'CM', name: 'Cameroun', capital: 'Yaoundé', region: 'Centre'),
  Country(
    code: 'CF',
    name: 'Centrafrique',
    capital: 'Bangui',
    region: 'Centre',
  ),
  Country(code: 'TD', name: 'Tchad', capital: 'N’Djamena', region: 'Centre'),
  Country(code: 'KM', name: 'Comores', capital: 'Moroni', region: 'Est'),
  Country(code: 'CG', name: 'Congo', capital: 'Brazzaville', region: 'Centre'),
  Country(
    code: 'CD',
    name: 'République démocratique du Congo',
    capital: 'Kinshasa',
    region: 'Centre',
  ),
  Country(code: 'DJ', name: 'Djibouti', capital: 'Djibouti', region: 'Est'),
  Country(code: 'EG', name: 'Égypte', capital: 'Le Caire', region: 'Nord'),
  Country(
    code: 'GQ',
    name: 'Guinée équatoriale',
    capital: 'Malabo',
    region: 'Centre',
  ),
  Country(code: 'ER', name: 'Érythrée', capital: 'Asmara', region: 'Est'),
  Country(code: 'SZ', name: 'Eswatini', capital: 'Mbabane', region: 'Sud'),
  Country(
    code: 'ET',
    name: 'Éthiopie',
    capital: 'Addis-Abeba',
    region: 'Est',
  ),
  Country(code: 'GA', name: 'Gabon', capital: 'Libreville', region: 'Centre'),
  Country(code: 'GM', name: 'Gambie', capital: 'Banjul', region: 'Ouest'),
  Country(code: 'GH', name: 'Ghana', capital: 'Accra', region: 'Ouest'),
  Country(code: 'GN', name: 'Guinée', capital: 'Conakry', region: 'Ouest'),
  Country(
    code: 'GW',
    name: 'Guinée-Bissau',
    capital: 'Bissau',
    region: 'Ouest',
  ),
  Country(
    code: 'CI',
    name: 'Côte d’Ivoire',
    capital: 'Yamoussoukro',
    region: 'Ouest',
  ),
  Country(code: 'KE', name: 'Kenya', capital: 'Nairobi', region: 'Est'),
  Country(code: 'LS', name: 'Lesotho', capital: 'Maseru', region: 'Sud'),
  Country(code: 'LR', name: 'Liberia', capital: 'Monrovia', region: 'Ouest'),
  Country(code: 'LY', name: 'Libye', capital: 'Tripoli', region: 'Nord'),
  Country(
    code: 'MG',
    name: 'Madagascar',
    capital: 'Antananarivo',
    region: 'Est',
  ),
  Country(code: 'MW', name: 'Malawi', capital: 'Lilongwe', region: 'Est'),
  Country(code: 'ML', name: 'Mali', capital: 'Bamako', region: 'Ouest'),
  Country(
    code: 'MR',
    name: 'Mauritanie',
    capital: 'Nouakchott',
    region: 'Ouest',
  ),
  Country(code: 'MU', name: 'Maurice', capital: 'Port-Louis', region: 'Est'),
  Country(code: 'MA', name: 'Maroc', capital: 'Rabat', region: 'Nord'),
  Country(code: 'MZ', name: 'Mozambique', capital: 'Maputo', region: 'Est'),
  Country(code: 'NA', name: 'Namibie', capital: 'Windhoek', region: 'Sud'),
  Country(code: 'NE', name: 'Niger', capital: 'Niamey', region: 'Ouest'),
  Country(code: 'NG', name: 'Nigeria', capital: 'Abuja', region: 'Ouest'),
  Country(code: 'RW', name: 'Rwanda', capital: 'Kigali', region: 'Est'),
  Country(
    code: 'ST',
    name: 'Sao Tomé-et-Principe',
    capital: 'Sao Tomé',
    region: 'Centre',
  ),
  Country(code: 'SN', name: 'Sénégal', capital: 'Dakar', region: 'Ouest'),
  Country(code: 'SC', name: 'Seychelles', capital: 'Victoria', region: 'Est'),
  Country(
    code: 'SL',
    name: 'Sierra Leone',
    capital: 'Freetown',
    region: 'Ouest',
  ),
  Country(code: 'SO', name: 'Somalie', capital: 'Mogadiscio', region: 'Est'),
  Country(
    code: 'ZA',
    name: 'Afrique du Sud',
    capital: 'Pretoria',
    region: 'Sud',
  ),
  Country(
    code: 'SS',
    name: 'Soudan du Sud',
    capital: 'Djouba',
    region: 'Est',
  ),
  Country(code: 'SD', name: 'Soudan', capital: 'Khartoum', region: 'Nord'),
  Country(code: 'TZ', name: 'Tanzanie', capital: 'Dodoma', region: 'Est'),
  Country(code: 'TG', name: 'Togo', capital: 'Lomé', region: 'Ouest'),
  Country(code: 'TN', name: 'Tunisie', capital: 'Tunis', region: 'Nord'),
  Country(code: 'UG', name: 'Ouganda', capital: 'Kampala', region: 'Est'),
  Country(code: 'ZM', name: 'Zambie', capital: 'Lusaka', region: 'Est'),
  Country(code: 'ZW', name: 'Zimbabwe', capital: 'Harare', region: 'Est'),
];

Country? countryByCode(String? code) {
  if (code == null || code.trim().isEmpty) return null;
  final normalized = code.trim().toUpperCase();
  for (final country in kCountries) {
    if (country.code == normalized) return country;
  }
  return null;
}

// ============================================================================
// THÈMES
// ============================================================================
class Af {
  static const Color navy = Color(0xFF062A5E);
  static const Color night = Color(0xFF071A33);
  static const Color gold = Color(0xFFF2B705);
  static const Color red = Color(0xFFD92323);

  static const List<List<Color>> palettes = [
    [Color(0xFF062A5E), Color(0xFF0A3D91)],
    [Color(0xFF065F46), Color(0xFF047857)],
    [Color(0xFF7C2D12), Color(0xFFC2410C)],
    [Color(0xFF581C87), Color(0xFF7C3AED)],
    [Color(0xFF831843), Color(0xFFDB2777)],
    [Color(0xFF164E63), Color(0xFF0891B2)],
  ];
}

class CountryTheme {
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color onAccent;
  final Color night;
  final List<Color> gradient;
  final String? motto;
  final String? emblemUrl;

  const CountryTheme({
    required this.primary,
    required this.secondary,
    required this.accent,
    this.onAccent = const Color(0xFF062A5E),
    this.night = Af.night,
    required this.gradient,
    this.motto,
    this.emblemUrl,
  });
}

const CountryTheme kPanTheme = CountryTheme(
  primary: Af.navy,
  secondary: Color(0xFF0A3D91),
  accent: Af.gold,
  gradient: [Af.navy, Color(0xFF0A3D91)],
);

Color? _parseHexColor(Object? value) {
  final raw = value?.toString().trim().replaceAll('#', '');
  if (raw == null || raw.length != 6) return null;
  final parsed = int.tryParse(raw, radix: 16);
  if (parsed == null) return null;
  return Color(0xFF000000 | parsed);
}

CountryTheme _themeForRegion(String region) {
  switch (region) {
    case 'Nord':
      return const CountryTheme(
        primary: Color(0xFF92400E),
        secondary: Color(0xFF0F766E),
        accent: Color(0xFFF59E0B),
        gradient: [Color(0xFF78350F), Color(0xFF0F766E)],
      );
    case 'Ouest':
      return const CountryTheme(
        primary: Color(0xFF065F46),
        secondary: Color(0xFFB45309),
        accent: Af.gold,
        gradient: [Color(0xFF064E3B), Color(0xFFB45309)],
      );
    case 'Centre':
      return const CountryTheme(
        primary: Color(0xFF075985),
        secondary: Color(0xFFB91C1C),
        accent: Af.gold,
        gradient: [Color(0xFF075985), Color(0xFF7F1D1D)],
      );
    case 'Est':
      return const CountryTheme(
        primary: Color(0xFF14532D),
        secondary: Color(0xFF991B1B),
        accent: Color(0xFFFACC15),
        gradient: [Color(0xFF14532D), Color(0xFF111827)],
      );
    case 'Sud':
      return const CountryTheme(
        primary: Color(0xFF1E3A8A),
        secondary: Color(0xFF047857),
        accent: Af.gold,
        gradient: [Color(0xFF1E3A8A), Color(0xFF065F46)],
      );
    default:
      return kPanTheme;
  }
}

CountryTheme themeFor(
  String? code,
  Map<String, AfricaItem> profiles,
) {
  final country = countryByCode(code);
  if (country == null) return kPanTheme;

  var base = _themeForRegion(country.region);
  if (country.code == kDrcCode) {
    base = const CountryTheme(
      primary: Color(0xFF007FFF),
      secondary: Color(0xFFCE1021),
      accent: Color(0xFFF7D618),
      gradient: [Color(0xFF0057B8), Color(0xFFCE1021)],
    );
  }
  if (country.code == 'NE') {
    base = const CountryTheme(
      primary: Color(0xFFE05206),
      secondary: Color(0xFF0DB02B),
      accent: Af.gold,
      gradient: [Color(0xFFE05206), Color(0xFF0B7A24)],
    );
  }

  final profile = profiles[country.code];
  if (profile == null) return base;

  final primary =
      _parseHexColor(profile.metadata['primary_color']) ?? base.primary;
  final secondary =
      _parseHexColor(profile.metadata['secondary_color']) ?? base.secondary;
  final accent =
      _parseHexColor(profile.metadata['accent_color']) ?? base.accent;
  final motto = profile.metadata['motto']?.toString().trim();
  final emblem = profile.metadata['emblem_url']?.toString().trim();

  return CountryTheme(
    primary: primary,
    secondary: secondary,
    accent: accent,
    gradient: [primary, secondary],
    motto: (motto == null || motto.isEmpty) ? base.motto : motto,
    emblemUrl: (emblem == null || emblem.isEmpty)
        ? profile.imageUrl
        : emblem,
  );
}

// ============================================================================
// CONTENU AFRICA
// ============================================================================
class AfricaItem {
  final String id;
  final String kind;
  final String? countryCode;
  final String title;
  final String? subtitle;
  final String? body;
  final String? tag;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? videoUrl;
  final List<String> photos;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;

  const AfricaItem({
    required this.id,
    required this.kind,
    required this.countryCode,
    required this.title,
    this.subtitle,
    this.body,
    this.tag,
    this.imageUrl,
    this.thumbnailUrl,
    this.videoUrl,
    this.photos = const [],
    this.metadata = const {},
    this.createdAt,
  });

  bool get hasVideo => (videoUrl ?? '').trim().isNotEmpty;

  List<String> get allPhotos {
    final values = <String>[];
    for (final value in [imageUrl, thumbnailUrl, ...photos]) {
      final clean = value?.trim();
      if (clean != null && clean.isNotEmpty && !values.contains(clean)) {
        values.add(clean);
      }
    }
    return values;
  }

  String? meta(String key) {
    final value = metadata[key]?.toString().trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  factory AfricaItem.fromJson(Map<String, dynamic> json) {
    String? text(List<String> keys) {
      for (final key in keys) {
        final value = json[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return value;
      }
      return null;
    }

    final rawMetadata = json['metadata'];
    final metadata = rawMetadata is Map
        ? Map<String, dynamic>.from(rawMetadata)
        : <String, dynamic>{};

    final rawPhotos = json['photos'] ?? metadata['photos'];
    final photos = rawPhotos is List
        ? rawPhotos
            .map((value) => value.toString().trim())
            .where((value) => value.isNotEmpty)
            .toList()
        : <String>[];

    final country = text(['country_code', 'countryCode', 'country']);
    final image = text(['image_url', 'imageUrl', 'cover_url']);
    final thumbnail = text(['thumbnail_url', 'thumbnailUrl']) ?? image;

    return AfricaItem(
      id: json['id']?.toString() ?? '',
      kind: text(['kind', 'type']) ?? 'news',
      countryCode: country?.toUpperCase(),
      title: text(['title', 'name']) ?? '',
      subtitle: text(['subtitle', 'summary']),
      body: text(['body', 'content', 'description']),
      tag: text(['tag', 'category']),
      imageUrl: image,
      thumbnailUrl: thumbnail,
      videoUrl: text(['video_url', 'videoUrl']),
      photos: photos,
      metadata: metadata,
      createdAt: DateTime.tryParse(
        json['created_at']?.toString() ?? '',
      ),
    );
  }
}

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

IconData iconForTag(String? tag) {
  final value = (tag ?? '').toLowerCase();
  if (value.contains('foot') ||
      value.contains('can') ||
      value.contains('afcon') ||
      value.contains('sport')) {
    return Icons.sports_soccer_rounded;
  }
  if (value.contains('musique') || value.contains('concert')) {
    return Icons.music_note_rounded;
  }
  if (value.contains('cinéma') || value.contains('cinema')) {
    return Icons.movie_rounded;
  }
  if (value.contains('business') || value.contains('économie')) {
    return Icons.trending_up_rounded;
  }
  if (value.contains('santé') || value.contains('sante')) {
    return Icons.local_hospital_rounded;
  }
  if (value.contains('éducation') || value.contains('education')) {
    return Icons.school_rounded;
  }
  if (value.contains('culture') || value.contains('festival')) {
    return Icons.celebration_rounded;
  }
  if (value.contains('tourisme') || value.contains('voyage')) {
    return Icons.flight_takeoff_rounded;
  }
  return Icons.public_rounded;
}

// ============================================================================
// FICHE PRATIQUE / COMPARATEUR
// ============================================================================
class CountryPracticalInfo {
  final Country country;
  final String? population;
  final String? languages;
  final String? area;
  final String? currency;
  final String? dialCode;
  final String? timezone;
  final String? motto;
  final String? drivingSide;
  final String? plugType;
  final String? emergencyNumbers;

  const CountryPracticalInfo({
    required this.country,
    this.population,
    this.languages,
    this.area,
    this.currency,
    this.dialCode,
    this.timezone,
    this.motto,
    this.drivingSide,
    this.plugType,
    this.emergencyNumbers,
  });

  factory CountryPracticalInfo.fromProfile(
    Country country,
    AfricaItem? profile,
  ) {
    return CountryPracticalInfo(
      country: country,
      population: profile?.meta('population'),
      languages: profile?.meta('languages'),
      area: profile?.meta('area'),
      currency: profile?.meta('currency'),
      dialCode: profile?.meta('dial_code'),
      timezone: profile?.meta('timezone'),
      motto: profile?.meta('motto'),
      drivingSide: profile?.meta('driving_side'),
      plugType: profile?.meta('plug_type'),
      emergencyNumbers: profile?.meta('emergency_numbers'),
    );
  }
}

// ============================================================================
// RECHERCHE
// ============================================================================
String normalizeAfricaSearch(String value) {
  var result = value.toLowerCase().trim();
  const replacements = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
    '’': "'",
  };
  replacements.forEach((from, to) {
    result = result.replaceAll(from, to);
  });
  return result;
}

List<AfricaItem> searchAfricaItems(
  List<AfricaItem> items,
  String query,
) {
  final normalized = normalizeAfricaSearch(query);
  if (normalized.isEmpty) return const [];

  return items.where((item) {
    final country = countryByCode(item.countryCode);
    final haystack = normalizeAfricaSearch(
      [
        item.title,
        item.subtitle ?? '',
        item.body ?? '',
        item.tag ?? '',
        kindDefFor(item.kind).label,
        country?.name ?? '',
        country?.capital ?? '',
      ].join(' '),
    );
    return haystack.contains(normalized);
  }).toList();
}

// ============================================================================
// PROVIDERS CONTENU / ADMIN
// ============================================================================
final africaContentProvider =
    FutureProvider<List<AfricaItem>>((ref) async {
  const pageSize = 500;
  const maxItems = 5000;
  final items = <AfricaItem>[];

  for (var offset = 0; offset < maxItems; offset += pageSize) {
    final rows = await _db
        .from('africa_content')
        .select()
        .eq('is_published', true)
        .order('created_at', ascending: false)
        .range(offset, offset + pageSize - 1);

    final page = (rows as List)
        .whereType<Map>()
        .map(
          (row) => AfricaItem.fromJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .where((item) => item.title.isNotEmpty)
        .toList();

    items.addAll(page);
    if (page.length < pageSize) break;
  }

  return items;
});

final isAdminProvider = FutureProvider<bool>((ref) async {
  final user = _db.auth.currentUser;
  if (user == null) return false;

  final metadataRole =
      user.appMetadata['role']?.toString() ??
          user.userMetadata?['role']?.toString();
  if (metadataRole == 'admin' || metadataRole == 'super_admin') {
    return true;
  }

  try {
    final row = await _db
        .from('africa_admins')
        .select('user_id')
        .eq('user_id', user.id)
        .maybeSingle();
    return row != null;
  } catch (_) {
    return false;
  }
});

// ============================================================================
// SUIVIS / FAVORIS / PASSEPORT
// ============================================================================
User _requireUser() {
  final user = _db.auth.currentUser;
  if (user == null) {
    throw StateError('Connectez-vous pour utiliser cette fonction.');
  }
  return user;
}

final followedCountriesProvider =
    FutureProvider<Set<String>>((ref) async {
  final user = _db.auth.currentUser;
  if (user == null) return <String>{};

  try {
    final rows = await _db
        .from('africa_country_follows')
        .select('country_code')
        .eq('user_id', user.id);
    return (rows as List)
        .whereType<Map>()
        .map((row) => row['country_code'].toString())
        .toSet();
  } catch (_) {
    return <String>{};
  }
});

final favoriteItemIdsProvider =
    FutureProvider<Set<String>>((ref) async {
  final user = _db.auth.currentUser;
  if (user == null) return <String>{};

  try {
    final rows = await _db
        .from('africa_favorites')
        .select('item_id')
        .eq('user_id', user.id);
    return (rows as List)
        .whereType<Map>()
        .map((row) => row['item_id'].toString())
        .toSet();
  } catch (_) {
    return <String>{};
  }
});

final passportStampsProvider =
    FutureProvider<Set<String>>((ref) async {
  final user = _db.auth.currentUser;
  if (user == null) return <String>{};

  try {
    final rows = await _db
        .from('africa_passport_stamps')
        .select('country_code')
        .eq('user_id', user.id);
    return (rows as List)
        .whereType<Map>()
        .map((row) => row['country_code'].toString())
        .toSet();
  } catch (_) {
    return <String>{};
  }
});

Future<void> toggleAfricaCountryFollow(
  String countryCode,
  bool follow,
) async {
  final user = _requireUser();
  if (follow) {
    await _db.from('africa_country_follows').upsert({
      'user_id': user.id,
      'country_code': countryCode,
    });
  } else {
    await _db
        .from('africa_country_follows')
        .delete()
        .eq('user_id', user.id)
        .eq('country_code', countryCode);
  }
}

Future<void> toggleAfricaFavorite(
  String itemId,
  bool favorite,
) async {
  final user = _requireUser();
  if (favorite) {
    await _db.from('africa_favorites').upsert({
      'user_id': user.id,
      'item_id': itemId,
    });
  } else {
    await _db
        .from('africa_favorites')
        .delete()
        .eq('user_id', user.id)
        .eq('item_id', itemId);
  }
}

Future<void> addAfricaPassportStamp(String countryCode) async {
  final user = _requireUser();
  await _db.from('africa_passport_stamps').upsert({
    'user_id': user.id,
    'country_code': countryCode,
    'source': 'discovery',
  });
}

// ============================================================================
// ASSISTANT SUPABASE EDGE FUNCTION : TAVILY + MISTRAL
// ============================================================================
class AfricaAssistantSource {
  final String title;
  final String url;

  const AfricaAssistantSource({
    required this.title,
    required this.url,
  });

  factory AfricaAssistantSource.fromJson(Map<String, dynamic> json) {
    return AfricaAssistantSource(
      title: json['title']?.toString() ?? 'Source',
      url: json['url']?.toString() ?? '',
    );
  }
}

class AfricaAssistantResult {
  final String summary;
  final String answer;
  final List<String> requirements;
  final List<String> steps;
  final List<String> warnings;
  final String? estimatedProcessingTime;
  final String? estimatedFee;
  final List<AfricaAssistantSource> sources;
  final String? confidence;
  final DateTime? checkedAt;
  final bool cached;

  const AfricaAssistantResult({
    required this.summary,
    required this.answer,
    this.requirements = const [],
    this.steps = const [],
    this.warnings = const [],
    this.estimatedProcessingTime,
    this.estimatedFee,
    this.sources = const [],
    this.confidence,
    this.checkedAt,
    this.cached = false,
  });

  factory AfricaAssistantResult.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) {
      final value = json[key];
      if (value is! List) return const [];
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    final rawSources = json['sources'] ?? json['official_links'];
    final sources = rawSources is List
        ? rawSources
            .whereType<Map>()
            .map(
              (source) => AfricaAssistantSource.fromJson(
                Map<String, dynamic>.from(source),
              ),
            )
            .where((source) => source.url.startsWith('http'))
            .toList()
        : <AfricaAssistantSource>[];

    return AfricaAssistantResult(
      summary: json['summary']?.toString() ?? '',
      answer: json['answer']?.toString() ?? '',
      requirements: strings('requirements'),
      steps: strings('steps'),
      warnings: strings('warnings'),
      estimatedProcessingTime:
          json['estimated_processing_time']?.toString(),
      estimatedFee: json['estimated_fee']?.toString(),
      sources: sources,
      confidence: json['confidence']?.toString(),
      checkedAt: DateTime.tryParse(
        json['checked_at']?.toString() ?? '',
      ),
      cached: json['cached'] == true,
    );
  }
}

class AfricaAssistantService {
  const AfricaAssistantService._();

  static Future<AfricaAssistantResult> ask({
    required String type,
    String? fromCountryCode,
    String? toCountryCode,
    String? purpose,
    int? durationDays,
    String? passportType,
    String? question,
    String language = 'fr',
  }) async {
    _requireUser();

    try {
      final response = await _db.functions.invoke(
        'africa-assistant',
        body: {
          'type': type,
          'from_country_code': fromCountryCode,
          'from_country_name':
              countryByCode(fromCountryCode)?.name,
          'to_country_code': toCountryCode,
          'to_country_name': countryByCode(toCountryCode)?.name,
          'purpose': purpose,
          'duration_days': durationDays,
          'passport_type': passportType,
          'question': question,
          'language': language,
        },
      );

      final raw = response.data;
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        final data = map['data'];
        if (data is Map) {
          return AfricaAssistantResult.fromJson(
            Map<String, dynamic>.from(data),
          );
        }
        return AfricaAssistantResult.fromJson(map);
      }

      throw StateError('Réponse invalide du service Africa.');
    } on FunctionsException catch (error) {
      final details = error.details;
      if (details is Map && details['error'] != null) {
        throw StateError(details['error'].toString());
      }
      throw StateError(
        'Service de vérification indisponible (${error.status}).',
      );
    }
  }

  static Future<AfricaAssistantResult> checkVisa({
    required String fromCountryCode,
    required String toCountryCode,
    required String purpose,
    required int durationDays,
    required String passportType,
  }) {
    return ask(
      type: 'visa_check',
      fromCountryCode: fromCountryCode,
      toCountryCode: toCountryCode,
      purpose: purpose,
      durationDays: durationDays,
      passportType: passportType,
    );
  }
}
