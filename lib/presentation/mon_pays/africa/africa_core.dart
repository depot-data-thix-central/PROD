// lib/presentation/mon_pays/africa/africa_core.dart
//
// AFRICA DÉCOUVERTE v6 — Noyau : pays, faits, thèmes, types de contenu,
// modèle dynamique, providers.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';

const String kUploadBucket = 'banners';
const String kDrcCode = 'CD';

/// Routes des modules THIX. `null` = pas encore branché (affiche « Bientôt »
/// ou, quand c'est prévu, une page de contenu de secours).
/// Renseigne ici les chemins go_router réels de ton application.
const Map<String, String?> kAfricaRoutes = {
  'afcon': null, // Hub CAN 2027
  'thix_ia': null, // Assistant THIX IA
  'thix_sante': null, // THIX SANTE
  'thix_mariage': null, // THIX MARIAGE
  'thix_trace': null, // THIX TRACE (alertes communautaires)
  'discussions': null, // Discussions modérées
};

// ============================================================================
// COULEURS
// ============================================================================
class Af {
  Af._();
  static const Color navy = Color(0xFF0B2A6F);
  static const Color navyDeep = Color(0xFF061440);
  static const Color royal = Color(0xFF1D4ED8);
  static const Color cream = Color(0xFFFBF1E1);
  static const Color red = Color(0xFFCE1126);
  static const Color green = Color(0xFF0B7A43);
  static const Color night = Color(0xFF061440);
  static const Color gold = ThixPolicy.gold;
  static const Color ink = Color(0xFF0F172A);
  static const Color terracotta = Color(0xFFC2410C);

  static const List<List<Color>> palettes = [
    [Color(0xFF1D4ED8), Color(0xFF061440)],
    [Color(0xFFC2410C), Color(0xFF2A0F06)],
    [Color(0xFFB8860B), Color(0xFF1F1606)],
    [Color(0xFF0B7A43), Color(0xFF071A10)],
    [Color(0xFF7C2D12), Color(0xFF1C0A05)],
  ];
}

// ============================================================================
// PAYS
// ============================================================================
class Country {
  final String code;
  final String name;
  final String capital;
  final String region;
  const Country(this.code, this.name, this.capital, this.region);

  String get flag =>
      String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

const List<String> kRegions = ['Tous', 'Nord', 'Ouest', 'Centre', 'Est', 'Sud'];

const List<Country> kCountries = [
  Country('DZ', 'Algérie', 'Alger', 'Nord'),
  Country('EG', 'Égypte', 'Le Caire', 'Nord'),
  Country('LY', 'Libye', 'Tripoli', 'Nord'),
  Country('MA', 'Maroc', 'Rabat', 'Nord'),
  Country('TN', 'Tunisie', 'Tunis', 'Nord'),
  Country('BJ', 'Bénin', 'Porto-Novo', 'Ouest'),
  Country('BF', 'Burkina Faso', 'Ouagadougou', 'Ouest'),
  Country('CV', 'Cap-Vert', 'Praia', 'Ouest'),
  Country('CI', "Côte d'Ivoire", 'Yamoussoukro', 'Ouest'),
  Country('GM', 'Gambie', 'Banjul', 'Ouest'),
  Country('GH', 'Ghana', 'Accra', 'Ouest'),
  Country('GN', 'Guinée', 'Conakry', 'Ouest'),
  Country('GW', 'Guinée-Bissau', 'Bissau', 'Ouest'),
  Country('LR', 'Libéria', 'Monrovia', 'Ouest'),
  Country('ML', 'Mali', 'Bamako', 'Ouest'),
  Country('MR', 'Mauritanie', 'Nouakchott', 'Ouest'),
  Country('NE', 'Niger', 'Niamey', 'Ouest'),
  Country('NG', 'Nigéria', 'Abuja', 'Ouest'),
  Country('SN', 'Sénégal', 'Dakar', 'Ouest'),
  Country('SL', 'Sierra Leone', 'Freetown', 'Ouest'),
  Country('TG', 'Togo', 'Lomé', 'Ouest'),
  Country('CM', 'Cameroun', 'Yaoundé', 'Centre'),
  Country('CF', 'Centrafrique', 'Bangui', 'Centre'),
  Country('TD', 'Tchad', "N'Djamena", 'Centre'),
  Country('CG', 'Congo', 'Brazzaville', 'Centre'),
  Country('CD', 'RD Congo', 'Kinshasa', 'Centre'),
  Country('GQ', 'Guinée équatoriale', 'Malabo', 'Centre'),
  Country('GA', 'Gabon', 'Libreville', 'Centre'),
  Country('ST', 'Sao Tomé-et-Principe', 'São Tomé', 'Centre'),
  Country('BI', 'Burundi', 'Gitega', 'Est'),
  Country('KM', 'Comores', 'Moroni', 'Est'),
  Country('DJ', 'Djibouti', 'Djibouti', 'Est'),
  Country('ER', 'Érythrée', 'Asmara', 'Est'),
  Country('ET', 'Éthiopie', 'Addis-Abeba', 'Est'),
  Country('KE', 'Kenya', 'Nairobi', 'Est'),
  Country('MG', 'Madagascar', 'Antananarivo', 'Est'),
  Country('MW', 'Malawi', 'Lilongwe', 'Est'),
  Country('MU', 'Maurice', 'Port-Louis', 'Est'),
  Country('MZ', 'Mozambique', 'Maputo', 'Est'),
  Country('RW', 'Rwanda', 'Kigali', 'Est'),
  Country('SC', 'Seychelles', 'Victoria', 'Est'),
  Country('SO', 'Somalie', 'Mogadiscio', 'Est'),
  Country('SS', 'Soudan du Sud', 'Djouba', 'Est'),
  Country('SD', 'Soudan', 'Khartoum', 'Est'),
  Country('TZ', 'Tanzanie', 'Dodoma', 'Est'),
  Country('UG', 'Ouganda', 'Kampala', 'Est'),
  Country('ZM', 'Zambie', 'Lusaka', 'Est'),
  Country('ZW', 'Zimbabwe', 'Harare', 'Est'),
  Country('AO', 'Angola', 'Luanda', 'Sud'),
  Country('BW', 'Botswana', 'Gaborone', 'Sud'),
  Country('SZ', 'Eswatini', 'Mbabane', 'Sud'),
  Country('LS', 'Lesotho', 'Maseru', 'Sud'),
  Country('NA', 'Namibie', 'Windhoek', 'Sud'),
  Country('ZA', 'Afrique du Sud', 'Pretoria', 'Sud'),
];

/// Ordre d'affichage des drapeaux sur l'accueil (les autres suivent).
const List<String> kFeaturedOrder = ['CD', 'KE', 'TZ', 'UG', 'RW', 'SN', 'NE'];

List<Country> orderedCountries() {
  final featured = <Country>[];
  for (final code in kFeaturedOrder) {
    final c = countryByCode(code);
    if (c != null) featured.add(c);
  }
  final rest = kCountries.where((c) => !kFeaturedOrder.contains(c.code)).toList();
  return [...featured, ...rest];
}

Country? countryByCode(String? code) {
  if (code == null) return null;
  for (final c in kCountries) {
    if (c.code == code) return c;
  }
  return null;
}

// ----------------------------------------------------------------------------
// Articles français (le Niger, la Tanzanie, l'Algérie, Djibouti…)
// ----------------------------------------------------------------------------
const Map<String, String> kArt = {
  'DZ': "l'", 'EG': "l'", 'LY': 'la ', 'MA': 'le ', 'TN': 'la ',
  'BJ': 'le ', 'BF': 'le ', 'CV': 'le ', 'CI': 'la ', 'GM': 'la ',
  'GH': 'le ', 'GN': 'la ', 'GW': 'la ', 'LR': 'le ', 'ML': 'le ',
  'MR': 'la ', 'NE': 'le ', 'NG': 'le ', 'SN': 'le ', 'SL': 'la ',
  'TG': 'le ', 'CM': 'le ', 'CF': 'la ', 'TD': 'le ', 'CG': 'le ',
  'CD': 'la ', 'GQ': 'la ', 'GA': 'le ', 'ST': '', 'BI': 'le ',
  'KM': 'les ', 'DJ': '', 'ER': "l'", 'ET': "l'", 'KE': 'le ',
  'MG': '', 'MW': 'le ', 'MU': '', 'MZ': 'le ', 'RW': 'le ',
  'SC': 'les ', 'SO': 'la ', 'SS': 'le ', 'SD': 'le ', 'TZ': 'la ',
  'UG': "l'", 'ZM': 'la ', 'ZW': 'le ', 'AO': "l'", 'BW': 'le ',
  'SZ': "l'", 'LS': 'le ', 'NA': 'la ', 'ZA': "l'",
};

String withArt(Country c) => '${kArt[c.code] ?? ''}${c.name}';

String deArt(Country c) {
  switch (kArt[c.code] ?? '') {
    case 'le ':
      return 'du ${c.name}';
    case 'la ':
      return 'de la ${c.name}';
    case "l'":
      return "de l'${c.name}";
    case 'les ':
      return 'des ${c.name}';
    default:
      return 'de ${c.name}';
  }
}

String capitalizeFirst(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

// ----------------------------------------------------------------------------
// Faits (approximatifs, modifiables par l'admin via « Profil pays »)
// ----------------------------------------------------------------------------
const Map<String, double> kPop = {
  'DZ': 46, 'EG': 112, 'LY': 7, 'MA': 37.8, 'TN': 12.4, 'BJ': 14, 'BF': 23.5,
  'CV': 0.6, 'CI': 28.9, 'GM': 2.8, 'GH': 34, 'GN': 14.5, 'GW': 2.2, 'LR': 5.4,
  'ML': 23.3, 'MR': 4.9, 'NE': 26.5, 'NG': 223, 'SN': 18, 'SL': 8.6, 'TG': 9,
  'CM': 28.6, 'CF': 5.7, 'TD': 18.5, 'CG': 6.1, 'CD': 102, 'GQ': 1.8, 'GA': 2.4,
  'ST': 0.23, 'BI': 13, 'KM': 0.85, 'DJ': 1.1, 'ER': 3.7, 'ET': 126, 'KE': 55,
  'MG': 30.3, 'MW': 20.9, 'MU': 1.26, 'MZ': 33.9, 'RW': 14, 'SC': 0.12, 'SO': 18,
  'SS': 11, 'SD': 48, 'TZ': 67, 'UG': 48.6, 'ZM': 20.6, 'ZW': 16.3, 'AO': 36.7,
  'BW': 2.6, 'SZ': 1.2, 'LS': 2.3, 'NA': 2.6, 'ZA': 60.4,
};

const Map<String, String> kLangs = {
  'DZ': 'Arabe, Tamazight, Français', 'EG': 'Arabe', 'LY': 'Arabe',
  'MA': 'Arabe, Tamazight, Français', 'TN': 'Arabe, Français',
  'BJ': 'Français, Fon, Yoruba', 'BF': 'Français, Mooré, Dioula',
  'CV': 'Portugais, Créole', 'CI': 'Français, Dioula, Baoulé',
  'GM': 'Anglais, Mandingue, Wolof', 'GH': 'Anglais, Twi, Éwé',
  'GN': 'Français, Soussou, Malinké', 'GW': 'Portugais, Créole',
  'LR': 'Anglais', 'ML': 'Français, Bambara', 'MR': 'Arabe, Hassaniya, Français',
  'NE': 'Français, Haoussa, Zarma', 'NG': 'Anglais, Haoussa, Yoruba, Igbo',
  'SN': 'Français, Wolof', 'SL': 'Anglais, Krio', 'TG': 'Français, Éwé, Kabyè',
  'CM': 'Français, Anglais', 'CF': 'Français, Sango', 'TD': 'Français, Arabe',
  'CG': 'Français, Lingala, Kituba',
  'CD': 'Français, Lingala, Swahili, Kikongo, Tshiluba',
  'GQ': 'Espagnol, Français, Portugais', 'GA': 'Français', 'ST': 'Portugais',
  'BI': 'Kirundi, Français, Anglais', 'KM': 'Comorien, Arabe, Français',
  'DJ': 'Français, Arabe, Somali, Afar', 'ER': 'Tigrigna, Arabe, Anglais',
  'ET': 'Amharique, Oromo, Tigrigna', 'KE': 'Swahili, Anglais',
  'MG': 'Malgache, Français', 'MW': 'Anglais, Chichewa',
  'MU': 'Anglais, Français, Créole', 'MZ': 'Portugais',
  'RW': 'Kinyarwanda, Français, Anglais, Swahili',
  'SC': 'Créole, Anglais, Français', 'SO': 'Somali, Arabe', 'SS': 'Anglais',
  'SD': 'Arabe, Anglais', 'TZ': 'Swahili, Anglais',
  'UG': 'Anglais, Swahili, Luganda', 'ZM': 'Anglais, Bemba',
  'ZW': 'Anglais, Shona, Ndébélé', 'AO': 'Portugais',
  'BW': 'Anglais, Setswana', 'SZ': 'Siswati, Anglais', 'LS': 'Sesotho, Anglais',
  'NA': 'Anglais', 'ZA': 'Zoulou, Xhosa, Afrikaans, Anglais…',
};

String _fmt(double v, int d) => v.toStringAsFixed(d).replaceAll('.', ',');

String popText(double m) {
  if (m <= 0) return '—';
  if (m >= 1000) return '≈ ${_fmt(m / 1000, 1)} Md';
  if (m < 1) return '≈ ${(m * 1000).round()} k';
  return '≈ ${m >= 100 ? m.round().toString() : _fmt(m, 1)} M';
}

class CountryFacts {
  final String population;
  final String capital;
  final String languages;
  const CountryFacts(this.population, this.capital, this.languages);
}

CountryFacts factsFor(Country c, Map<String, AfricaItem> profiles) {
  final p = profiles[c.code];
  return CountryFacts(
    p?.metadata['population']?.toString() ?? popText(kPop[c.code] ?? 0),
    c.capital,
    p?.metadata['languages']?.toString() ?? (kLangs[c.code] ?? '—'),
  );
}

// ============================================================================
// THÈME PAR PAYS
// ============================================================================
class CountryTheme {
  final Color primary;
  final Color accent;
  final Color night;
  final String? emblemUrl;
  final String? motto;
  const CountryTheme({
    required this.primary,
    required this.accent,
    required this.night,
    this.emblemUrl,
    this.motto,
  });

  List<Color> get gradient => [primary, night];
  Color get onAccent => accent.computeLuminance() > 0.5 ? Af.ink : Colors.white;
}

const CountryTheme kPanTheme =
    CountryTheme(primary: Af.navy, accent: Af.gold, night: Af.navyDeep);

const Map<String, List<int>> _kFlagColors = {
  'DZ': [0xFF006233, 0xFFD21034], 'EG': [0xFFCE1126, 0xFFC09300],
  'LY': [0xFF239E46, 0xFFE70013], 'MA': [0xFFC1272D, 0xFF006233],
  'TN': [0xFFE70013, 0xFFFFFFFF], 'BJ': [0xFF008751, 0xFFFCD116],
  'BF': [0xFFEF2B2D, 0xFFFCD116], 'CV': [0xFF003893, 0xFFF7D116],
  'CI': [0xFFF77F00, 0xFF009E60], 'GM': [0xFF3A7728, 0xFF0C1C8C],
  'GH': [0xFF006B3F, 0xFFFCD116], 'GN': [0xFFCE1126, 0xFFFCD116],
  'GW': [0xFF009E49, 0xFFFCD116], 'LR': [0xFFBF0A30, 0xFF002868],
  'ML': [0xFF14B53A, 0xFFFCD116], 'MR': [0xFF006233, 0xFFFFC400],
  'NE': [0xFFE05206, 0xFF0DB02B], 'NG': [0xFF008751, 0xFFFFFFFF],
  'SN': [0xFF00853F, 0xFFFDEF42], 'SL': [0xFF1EB53A, 0xFF0072C6],
  'TG': [0xFF006A4E, 0xFFFFCE00], 'CM': [0xFF007A5E, 0xFFFCD116],
  'CF': [0xFF003082, 0xFFFFCE00], 'TD': [0xFF002664, 0xFFFECB00],
  'CG': [0xFF009543, 0xFFFBDE4A], 'CD': [0xFF0052A5, 0xFFF7D618],
  'GQ': [0xFF3E9A00, 0xFFE32118], 'GA': [0xFF009E60, 0xFFFCD116],
  'ST': [0xFF12AD2B, 0xFFFFCE00], 'BI': [0xFFCE1126, 0xFF1EB53A],
  'KM': [0xFF3D8E33, 0xFFFFC61E], 'DJ': [0xFF3E8FCB, 0xFF12AD2B],
  'ER': [0xFF4189DD, 0xFFEA0437], 'ET': [0xFF009A44, 0xFFFEDD00],
  'KE': [0xFFBB0000, 0xFF006600], 'MG': [0xFFFC3D32, 0xFF007E3A],
  'MW': [0xFFCE1126, 0xFF339E35], 'MU': [0xFF1A206D, 0xFFEA2839],
  'MZ': [0xFF007168, 0xFFFCE100], 'RW': [0xFF20603D, 0xFFFAD201],
  'SC': [0xFF003F87, 0xFFD62828], 'SO': [0xFF4189DD, 0xFFFFFFFF],
  'SS': [0xFF078930, 0xFFFCDD09], 'SD': [0xFFD21034, 0xFF007229],
  'TZ': [0xFF1EB53A, 0xFFFCD116], 'UG': [0xFFD90000, 0xFFFCDC04],
  'ZM': [0xFF198A00, 0xFFEF7D00], 'ZW': [0xFF319208, 0xFFFFD200],
  'AO': [0xFFCC092F, 0xFFFFCB00], 'BW': [0xFF4A90D9, 0xFF111111],
  'SZ': [0xFF3E5EB9, 0xFFFFD900], 'LS': [0xFF00209F, 0xFF009543],
  'NA': [0xFF003580, 0xFFD21034], 'ZA': [0xFF007749, 0xFFFFB81C],
};

Color? parseHex(String? s) {
  if (s == null) return null;
  final t = s.trim().replaceAll('#', '');
  if (t.length != 6) return null;
  final v = int.tryParse(t, radix: 16);
  if (v == null) return null;
  return Color(0xFF000000 | v);
}

CountryTheme themeFor(String? code, Map<String, AfricaItem> profiles) {
  if (code == null) return kPanTheme;
  final base = _kFlagColors[code];
  var primary = base != null ? Color(base[0]) : Af.navy;
  var accent = base != null ? Color(base[1]) : Af.gold;
  String? emblem;
  String? motto;
  final p = profiles[code];
  if (p != null) {
    primary = parseHex(p.metadata['primary']?.toString()) ?? primary;
    accent = parseHex(p.metadata['accent']?.toString()) ?? accent;
    emblem = p.imageUrl;
    motto = p.subtitle;
  }
  return CountryTheme(
    primary: primary,
    accent: accent,
    night: Color.lerp(primary, Colors.black, 0.75)!,
    emblemUrl: emblem,
    motto: motto,
  );
}

// ============================================================================
// TYPES DE CONTENU (partagés : admin + pages)
// ============================================================================
class KindSpec {
  final String key;
  final String label;
  final String emoji;
  final IconData icon;
  final String titleLabel;
  final String subLabel;
  final String bodyLabel;
  final bool countryScoped;
  final bool showTag;
  final bool showBody;
  final bool showVideo;
  final bool showContact;

  const KindSpec(
    this.key,
    this.label,
    this.emoji,
    this.icon, {
    this.titleLabel = 'Titre',
    this.subLabel = 'Sous-titre',
    this.bodyLabel = 'Détails',
    this.countryScoped = false,
    this.showTag = true,
    this.showBody = true,
    this.showVideo = true,
    this.showContact = true,
  });
}

const List<KindSpec> kKindSpecs = [
  KindSpec('hero', 'Bannière', '🖼️', Icons.view_carousel_rounded,
      titleLabel: 'Titre de la bannière', showBody: false, showContact: false),
  KindSpec('profile', 'Profil pays', '🏳️', Icons.flag_rounded,
      titleLabel: 'Nom du pays (affiché)', subLabel: 'Devise nationale',
      bodyLabel: 'Présentation du pays', countryScoped: true,
      showTag: false, showVideo: false, showContact: false),
  KindSpec('authority', 'Autorité', '🏛️', Icons.account_balance_rounded,
      titleLabel: 'Nom', subLabel: 'Fonction (ex : Première Ministre)',
      bodyLabel: 'Biographie', countryScoped: true, showVideo: false),
  KindSpec('news', 'Actualité', '📰', Icons.newspaper_rounded,
      titleLabel: "Titre de l'article", subLabel: 'Résumé court',
      bodyLabel: "Contenu de l'article", countryScoped: true),
  KindSpec('institution', 'Institution (étiquette = catégorie)', '🏢',
      Icons.domain_rounded,
      titleLabel: 'Institution (ex : Cour constitutionnelle)',
      subLabel: 'Responsable / mission',
      bodyLabel: 'Présentation',
      countryScoped: true,
      showVideo: false),
  KindSpec('province', 'Province / région', '🗺️', Icons.map_rounded,
      titleLabel: 'Nom', subLabel: 'Capitale / chef-lieu',
      bodyLabel: 'Description', countryScoped: true, showVideo: false),
  KindSpec('citizen', 'Fierté nationale', '🏅', Icons.emoji_events_rounded,
      titleLabel: 'Nom complet', subLabel: 'Domaine (ex : Musique & Culture)',
      bodyLabel: 'Parcours', countryScoped: true, showTag: false, showVideo: false),
  KindSpec('historical', 'Figure historique', '📜', Icons.history_edu_rounded,
      titleLabel: 'Nom', subLabel: 'Période (ex : 1960 - 1961)',
      bodyLabel: 'Biographie', countryScoped: true, showTag: false, showVideo: false),
  KindSpec('moment', 'Temps fort', '⚡', Icons.bolt_rounded),
  KindSpec('video', 'Vidéo / reportage', '▶️', Icons.play_circle_fill_rounded,
      titleLabel: 'Titre de la vidéo', subLabel: 'Durée / source',
      bodyLabel: 'Résumé'),
  KindSpec('wonder', 'Merveille', '🏞️', Icons.landscape_rounded,
      titleLabel: 'Nom de la merveille', subLabel: 'Localisation'),
  KindSpec('culture', 'Culture & tradition', '🥁', Icons.palette_rounded),
  KindSpec('language', 'Langue', '🗣️', Icons.translate_rounded,
      titleLabel: 'Langue / famille', subLabel: 'Région / locuteurs',
      showTag: false),
  KindSpec('people', 'Peuple', '🧑🏿‍🤝‍🧑🏾', Icons.diversity_3_rounded,
      titleLabel: 'Peuple / ethnie', subLabel: 'Zone géographique'),
  KindSpec('figure', 'Figure emblématique', '🌟', Icons.person_rounded,
      titleLabel: 'Nom', subLabel: 'Rôle / fonction', bodyLabel: 'Biographie',
      showTag: false, showVideo: false),
  // ── Mobilité & voyage ──
  KindSpec('visa', 'Formalités (visa…)', '🛂', Icons.badge_rounded,
      titleLabel: 'Formalité (ex : e-Visa touriste)', subLabel: 'Délai / coût',
      bodyLabel: 'Documents, vaccins demandés, délais', countryScoped: true),
  KindSpec('embassy', 'Ambassade / consulat', '🏢', Icons.apartment_rounded,
      titleLabel: 'Nom de la représentation', subLabel: 'Adresse / horaires',
      bodyLabel: 'Services proposés', countryScoped: true),
  KindSpec('transport', 'Transport', '🚌', Icons.directions_bus_rounded,
      titleLabel: 'Ligne / partenaire', subLabel: 'Trajet / tarif',
      bodyLabel: 'Détails, horaires, réservation'),
  KindSpec('sos', 'SOS / urgence', '🚨', Icons.emergency_rounded,
      titleLabel: 'Service (ex : Police, Pompiers)', subLabel: 'Numéro / ville',
      bodyLabel: 'Consignes', countryScoped: true),
  KindSpec('event', 'Événement', '🎫', Icons.event_rounded,
      titleLabel: "Nom de l'événement", subLabel: 'Date / lieu',
      bodyLabel: 'Programme, billetterie'),
  // ── Culture ──
  KindSpec('food', 'Gastronomie', '🍲', Icons.restaurant_rounded,
      titleLabel: 'Plat / recette / restaurant', subLabel: 'Pays / origine',
      bodyLabel: 'Ingrédients, recette'),
  KindSpec('music', 'Musique & cinéma', '🎬', Icons.music_note_rounded,
      titleLabel: 'Artiste / film / festival', subLabel: 'Genre / année'),
  KindSpec('craft', 'Mode & artisanat', '🧵', Icons.checkroom_rounded,
      titleLabel: 'Créateur / produit', subLabel: 'Matière / origine'),
  KindSpec('history', 'Histoire (frise)', '⏳', Icons.timeline_rounded,
      titleLabel: 'Événement historique', subLabel: 'Date / période'),
  // ── Média & communauté ──
  KindSpec('podcast', 'Radio & podcast', '🎙️', Icons.podcasts_rounded,
      titleLabel: "Titre de l'émission", subLabel: 'Thème / durée'),
  KindSpec('creator', 'Créateur', '📹', Icons.videocam_rounded,
      titleLabel: 'Nom du créateur', subLabel: 'Pays / spécialité'),
  KindSpec('club', 'Club diaspora', '🤝', Icons.groups_rounded,
      titleLabel: 'Nom de la communauté', subLabel: 'Pays d’origine / ville'),
  KindSpec('alert', 'Alerte communautaire', '📢', Icons.notifications_active_rounded,
      titleLabel: "Titre de l'alerte", subLabel: 'Lieu / date'),
  // ── Services pays ──
  KindSpec('health', 'Santé voyage', '🏥', Icons.local_hospital_rounded,
      titleLabel: 'Clinique / pharmacie / service', subLabel: 'Ville / spécialité'),
  KindSpec('education', 'Éducation', '🎓', Icons.school_rounded,
      titleLabel: 'Université / formation / bourse', subLabel: 'Ville / niveau'),
  KindSpec('wedding', 'Événements & mariage', '💍', Icons.favorite_rounded,
      titleLabel: 'Salle / prestataire', subLabel: 'Ville / type'),
  KindSpec('economy', 'Économie & investissement', '📈', Icons.trending_up_rounded,
      titleLabel: 'Secteur / opportunité', subLabel: 'Chiffre clé / région'),
  KindSpec('tourism', 'Tourisme & destination', '🏜️', Icons.beach_access_rounded,
      titleLabel: 'Destination / circuit', subLabel: 'Région / durée'),
  KindSpec('info', 'Infos pratiques', 'ℹ️', Icons.info_rounded,
      titleLabel: 'Information', subLabel: 'Résumé'),
];

KindSpec kindSpec(String key) {
  for (final k in kKindSpecs) {
    if (k.key == key) return k;
  }
  return kKindSpecs.firstWhere((k) => k.key == 'moment');
}

// ============================================================================
// MODÈLE DE CONTENU
// ============================================================================
class AfricaItem {
  final String id;
  final String kind;
  final String? countryCode;
  final String title;
  final String? subtitle;
  final String? tag;
  final String? body;
  final String? imageUrl;
  final String? videoUrl;
  final String mediaType;
  final List<String> mediaUrls;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final int sortOrder;

  const AfricaItem({
    required this.id,
    required this.kind,
    required this.title,
    this.countryCode,
    this.subtitle,
    this.tag,
    this.body,
    this.imageUrl,
    this.videoUrl,
    this.mediaType = 'image',
    this.mediaUrls = const [],
    this.metadata = const {},
    this.createdAt,
    this.sortOrder = 0,
  });

  factory AfricaItem.fromMap(Map<String, dynamic> m) {
    String? s(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    List<String> list(dynamic v) {
      if (v is List) {
        return v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    final vid = s(m['video_url']);
    return AfricaItem(
      id: m['id']?.toString() ?? '',
      kind: m['kind']?.toString() ?? 'moment',
      countryCode: s(m['country_code']),
      title: m['title']?.toString() ?? '',
      subtitle: s(m['subtitle']),
      tag: s(m['tag']),
      body: s(m['body']),
      imageUrl: s(m['image_url']),
      videoUrl: vid,
      mediaType: s(m['media_type']) ?? (vid != null ? 'video' : 'image'),
      mediaUrls: list(m['media_urls']),
      metadata: m['metadata'] is Map ? Map<String, dynamic>.from(m['metadata'] as Map) : const {},
      createdAt: DateTime.tryParse(m['created_at']?.toString() ?? ''),
      sortOrder: (m['sort_order'] is num) ? (m['sort_order'] as num).toInt() : 0,
    );
  }

  String? meta(String key) {
    final v = metadata[key]?.toString().trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  bool get hasVideo => (videoUrl ?? '').trim().isNotEmpty;
  bool get hasImage => (imageUrl ?? '').trim().isNotEmpty;

  List<String> get allPhotos {
    final set = <String>{};
    if (hasImage) set.add(imageUrl!);
    for (final u in mediaUrls) {
      if (!u.contains('youtube.com') && !u.contains('youtu.be')) set.add(u);
    }
    return set.toList();
  }

  String? get thumbnailUrl {
    if (hasImage) return imageUrl;
    final photos = allPhotos;
    if (photos.isNotEmpty) return photos.first;
    final yt = youtubeId(videoUrl);
    if (yt != null) return 'https://img.youtube.com/vi/$yt/hqdefault.jpg';
    return null;
  }
}

// ============================================================================
// HELPERS
// ============================================================================
String? youtubeId(String? url) {
  if (url == null || url.isEmpty) return null;
  final re = RegExp(
    r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
    caseSensitive: false,
  );
  return re.firstMatch(url)?.group(1);
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
}

IconData iconForTag(String? tag) {
  final t = (tag ?? '').toUpperCase();
  if (t.contains('SPORT') || t.contains('CAN')) return Icons.sports_soccer_rounded;
  if (t.contains('ÉCON') || t.contains('ECON')) return Icons.trending_up_rounded;
  if (t.contains('CULT') || t.contains('MUSIQ') || t.contains('ART')) return Icons.palette_rounded;
  if (t.contains('HIST')) return Icons.history_edu_rounded;
  if (t.contains('JEUN') || t.contains('INNOV')) return Icons.rocket_launch_rounded;
  if (t.contains('POLIT')) return Icons.account_balance_rounded;
  if (t.contains('VIDÉO') || t.contains('VIDEO') || t.contains('DOC')) return Icons.movie_rounded;
  if (t.contains('NATURE') || t.contains('VOYAGE') || t.contains('MERVEILLE')) return Icons.landscape_rounded;
  if (t.contains('LANGUE')) return Icons.translate_rounded;
  return Icons.bolt_rounded;
}

// ============================================================================
// PROVIDERS
// ============================================================================
final africaContentProvider = FutureProvider<List<AfricaItem>>((ref) async {
  try {
    final res = await Supabase.instance.client
        .from('africa_content')
        .select()
        .eq('is_active', true)
        .order('sort_order')
        .order('created_at', ascending: false)
        .limit(1500);
    return (res as List)
        .map((e) => AfricaItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (e) {
    if (kDebugMode) debugPrint('[Africa] content load failed: $e');
    return const <AfricaItem>[];
  }
});

final isAdminProvider = FutureProvider<bool>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return false;

  final metaRole = (user.appMetadata['role'] ?? user.userMetadata?['role'] ?? '')
      .toString()
      .toLowerCase();
  if (metaRole == 'admin' || metaRole == 'super_admin') return true;

  try {
    final res = await Supabase.instance.client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .maybeSingle();
    final role = (res?['role'] ?? '').toString().toLowerCase();
    return role == 'admin' || role == 'super_admin';
  } catch (e) {
    if (kDebugMode) debugPrint('[Africa] Admin check failed: $e');
    return false;
  }
});

Map<String, AfricaItem> profilesOf(List<AfricaItem> all) {
  final m = <String, AfricaItem>{};
  for (final i in all) {
    if (i.kind == 'profile' && i.countryCode != null) m.putIfAbsent(i.countryCode!, () => i);
  }
  return m;
}
