// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE — Portail panafricain (v2, refonte 100 %)
// • Accueil Afrique : hero animé, stats animées, bandeau défilant,
//   « Ce qui marque le temps », figures emblématiques, explorer par pays
// • Sélecteur de pays (54) : un pays choisi => vue dédiée (comme Mon Pays)
// • RD Congo : conserve les sections historiques (autorités, actualités,
//   provinces, citoyens, figures historiques)
// • Admin : bouton détecté par le rôle (admin / super_admin) pour charger
//   bannières, figures et temps forts (table Supabase `africa_content`)
//
// ⚠️ La classe MonPaysPage est conservée => routeur inchangé.

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/storage_service.dart';
import 'pages/citizens_page.dart';
import 'providers/news_provider.dart';
import 'providers/provinces_provider.dart';
import 'providers/authorities_provider.dart';
import 'providers/citizens_provider.dart';
import 'pages/news/news_detail_page.dart';
import 'mon_pays_routes.dart';
import 'providers/historical_figures_provider.dart';
import 'pages/historical_figures_page.dart';
import 'providers/hero_banners_provider.dart';
import 'models/hero_banner.dart';

// ============================================================================
// CONFIG
// ============================================================================
/// Bucket logique utilisé pour l'envoi des images admin (StorageService / R2).
/// Si l'envoi échoue, remplace par 'post_images'.
const String _kUploadBucket = 'banners';

const String _kDrcCode = 'CD';

// ============================================================================
// COULEURS AFRIQUE
// ============================================================================
class _Af {
  _Af._();
  static const Color green = Color(0xFF0B7A43);
  static const Color red = Color(0xFFCE1126);
  static const Color night = Color(0xFF0A1A12);
  static const Color terracotta = Color(0xFFC2410C);
  static const Color gold = ThixPolicy.gold;

  static const List<List<Color>> palettes = [
    [Color(0xFF0B7A43), Color(0xFF0A1A12)],
    [Color(0xFFC2410C), Color(0xFF2A0F06)],
    [Color(0xFFB8860B), Color(0xFF1F1606)],
    [Color(0xFF1E3A8A), Color(0xFF0A1226)],
  ];
}

class _Compact {
  _Compact._();
  static const double heroHeight = 210;
  static const double cardPad = 16;
  static const double sectionGap = 20;
  static const double innerGap = 12;
  static const double newsHeight = 165;
  static const double newsCardWidth = 150;
  static const double newsImgHeight = 85;
  static const double provinceHeight = 74;
  static const double provinceCardWidth = 165;
  static const double prideHeight = 104;
  static const double citizenWidth = 74;
  static const double presidentAvatar = 32;
  static const double authorityAvatar = 26;
  static const double citizenAvatar = 27;
  static const double provinceCoat = 40;
}

// ============================================================================
// DONNÉES : PAYS
// ============================================================================
class _Country {
  final String code;
  final String name;
  final String capital;
  final String region;
  const _Country(this.code, this.name, this.capital, this.region);

  String get flag =>
      String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

const List<String> _kRegions = ['Tous', 'Nord', 'Ouest', 'Centre', 'Est', 'Sud'];

const List<_Country> _kCountries = [
  // Nord
  _Country('DZ', 'Algérie', 'Alger', 'Nord'),
  _Country('EG', 'Égypte', 'Le Caire', 'Nord'),
  _Country('LY', 'Libye', 'Tripoli', 'Nord'),
  _Country('MA', 'Maroc', 'Rabat', 'Nord'),
  _Country('TN', 'Tunisie', 'Tunis', 'Nord'),
  // Ouest
  _Country('BJ', 'Bénin', 'Porto-Novo', 'Ouest'),
  _Country('BF', 'Burkina Faso', 'Ouagadougou', 'Ouest'),
  _Country('CV', 'Cap-Vert', 'Praia', 'Ouest'),
  _Country('CI', "Côte d'Ivoire", 'Yamoussoukro', 'Ouest'),
  _Country('GM', 'Gambie', 'Banjul', 'Ouest'),
  _Country('GH', 'Ghana', 'Accra', 'Ouest'),
  _Country('GN', 'Guinée', 'Conakry', 'Ouest'),
  _Country('GW', 'Guinée-Bissau', 'Bissau', 'Ouest'),
  _Country('LR', 'Libéria', 'Monrovia', 'Ouest'),
  _Country('ML', 'Mali', 'Bamako', 'Ouest'),
  _Country('MR', 'Mauritanie', 'Nouakchott', 'Ouest'),
  _Country('NE', 'Niger', 'Niamey', 'Ouest'),
  _Country('NG', 'Nigéria', 'Abuja', 'Ouest'),
  _Country('SN', 'Sénégal', 'Dakar', 'Ouest'),
  _Country('SL', 'Sierra Leone', 'Freetown', 'Ouest'),
  _Country('TG', 'Togo', 'Lomé', 'Ouest'),
  // Centre
  _Country('CM', 'Cameroun', 'Yaoundé', 'Centre'),
  _Country('CF', 'Centrafrique', 'Bangui', 'Centre'),
  _Country('TD', 'Tchad', "N'Djamena", 'Centre'),
  _Country('CG', 'Congo', 'Brazzaville', 'Centre'),
  _Country('CD', 'RD Congo', 'Kinshasa', 'Centre'),
  _Country('GQ', 'Guinée équatoriale', 'Malabo', 'Centre'),
  _Country('GA', 'Gabon', 'Libreville', 'Centre'),
  _Country('ST', 'Sao Tomé-et-Principe', 'São Tomé', 'Centre'),
  // Est
  _Country('BI', 'Burundi', 'Gitega', 'Est'),
  _Country('KM', 'Comores', 'Moroni', 'Est'),
  _Country('DJ', 'Djibouti', 'Djibouti', 'Est'),
  _Country('ER', 'Érythrée', 'Asmara', 'Est'),
  _Country('ET', 'Éthiopie', 'Addis-Abeba', 'Est'),
  _Country('KE', 'Kenya', 'Nairobi', 'Est'),
  _Country('MG', 'Madagascar', 'Antananarivo', 'Est'),
  _Country('MW', 'Malawi', 'Lilongwe', 'Est'),
  _Country('MU', 'Maurice', 'Port-Louis', 'Est'),
  _Country('MZ', 'Mozambique', 'Maputo', 'Est'),
  _Country('RW', 'Rwanda', 'Kigali', 'Est'),
  _Country('SC', 'Seychelles', 'Victoria', 'Est'),
  _Country('SO', 'Somalie', 'Mogadiscio', 'Est'),
  _Country('SS', 'Soudan du Sud', 'Djouba', 'Est'),
  _Country('SD', 'Soudan', 'Khartoum', 'Est'),
  _Country('TZ', 'Tanzanie', 'Dodoma', 'Est'),
  _Country('UG', 'Ouganda', 'Kampala', 'Est'),
  _Country('ZM', 'Zambie', 'Lusaka', 'Est'),
  _Country('ZW', 'Zimbabwe', 'Harare', 'Est'),
  // Sud
  _Country('AO', 'Angola', 'Luanda', 'Sud'),
  _Country('BW', 'Botswana', 'Gaborone', 'Sud'),
  _Country('SZ', 'Eswatini', 'Mbabane', 'Sud'),
  _Country('LS', 'Lesotho', 'Maseru', 'Sud'),
  _Country('NA', 'Namibie', 'Windhoek', 'Sud'),
  _Country('ZA', 'Afrique du Sud', 'Pretoria', 'Sud'),
];

_Country? _countryByCode(String? code) {
  if (code == null) return null;
  for (final c in _kCountries) {
    if (c.code == code) return c;
  }
  return null;
}

// ============================================================================
// DONNÉES : CONTENU (admin via Supabase + contenu intégré)
// ============================================================================
class AfricaItem {
  final String id;
  final String kind; // hero | figure | moment
  final String? countryCode;
  final String title;
  final String? subtitle;
  final String? tag;
  final String? body;
  final String? imageUrl;
  final bool builtIn;

  const AfricaItem({
    required this.id,
    required this.kind,
    required this.title,
    this.countryCode,
    this.subtitle,
    this.tag,
    this.body,
    this.imageUrl,
    this.builtIn = false,
  });

  factory AfricaItem.fromMap(Map<String, dynamic> m) {
    String? s(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    return AfricaItem(
      id: m['id']?.toString() ?? '',
      kind: m['kind']?.toString() ?? 'moment',
      countryCode: s(m['country_code']),
      title: m['title']?.toString() ?? '',
      subtitle: s(m['subtitle']),
      tag: s(m['tag']),
      body: s(m['body']),
      imageUrl: s(m['image_url']),
    );
  }
}

const List<AfricaItem> _kBuiltInMoments = [
  AfricaItem(
    id: 'b_can2027',
    kind: 'moment',
    builtIn: true,
    tag: 'SPORT',
    title: 'CAN 2027',
    subtitle: "Kenya, Ouganda et Tanzanie co-organisent la Coupe d'Afrique des Nations.",
    body:
        "La Coupe d'Afrique des Nations 2027 sera co-organisée par le Kenya, l'Ouganda et la Tanzanie, une première pour l'Afrique de l'Est. Retrouve toute l'actualité du tournoi dans le hub CAN.",
  ),
  AfricaItem(
    id: 'b_zlecaf',
    kind: 'moment',
    builtIn: true,
    tag: 'ÉCONOMIE',
    title: 'ZLECAf',
    subtitle: 'Un marché continental unique pour les échanges africains.',
    body:
        "La Zone de libre-échange continentale africaine (ZLECAf) vise à réunir les pays africains dans un vaste marché commun, pour faciliter le commerce entre eux et soutenir l'industrialisation.",
  ),
  AfricaItem(
    id: 'b_agenda2063',
    kind: 'moment',
    builtIn: true,
    tag: 'POLITIQUE',
    title: 'Agenda 2063',
    subtitle: "Le cadre stratégique de l'Union africaine pour transformer le continent.",
    body:
        "L'Agenda 2063 est le plan de développement de l'Union africaine : intégration, prospérité, paix, culture et gouvernance, avec une vision sur un demi-siècle.",
  ),
  AfricaItem(
    id: 'b_africaday',
    kind: 'moment',
    builtIn: true,
    tag: 'CULTURE',
    title: "Journée de l'Afrique",
    subtitle: "Chaque 25 mai, le continent célèbre son unité.",
    body:
        "Le 25 mai commémore la création de l'Organisation de l'unité africaine en 1963. C'est un moment de fête, de mémoire et de solidarité entre les peuples africains.",
  ),
  AfricaItem(
    id: 'b_jeunesse',
    kind: 'moment',
    builtIn: true,
    tag: 'JEUNESSE',
    title: 'Génération connectée',
    subtitle: 'Startups, créateurs, artistes : la jeunesse change les codes.',
    body:
        "Le continent africain a l'une des populations les plus jeunes du monde. Entrepreneurs, développeurs, musiciens et sportifs portent une nouvelle image de l'Afrique.",
  ),
];

const List<AfricaItem> _kBuiltInFigures = [
  AfricaItem(
    id: 'f_mandela',
    kind: 'figure',
    builtIn: true,
    countryCode: 'ZA',
    title: 'Nelson Mandela',
    subtitle: 'Président & icône de la paix',
    body:
        "Militant anti-apartheid emprisonné pendant 27 ans, il devient en 1994 le premier président noir d'Afrique du Sud et reçoit le prix Nobel de la paix en 1993.",
  ),
  AfricaItem(
    id: 'f_lumumba',
    kind: 'figure',
    builtIn: true,
    countryCode: 'CD',
    title: 'Patrice Lumumba',
    subtitle: 'Premier Premier ministre du Congo',
    body:
        "Figure de l'indépendance congolaise en 1960 et symbole du panafricanisme et de la dignité des peuples africains.",
  ),
  AfricaItem(
    id: 'f_nkrumah',
    kind: 'figure',
    builtIn: true,
    countryCode: 'GH',
    title: 'Kwame Nkrumah',
    subtitle: "Père de l'indépendance du Ghana",
    body:
        "Premier dirigeant du Ghana indépendant (1957), il est l'un des grands artisans du panafricanisme.",
  ),
  AfricaItem(
    id: 'f_sankara',
    kind: 'figure',
    builtIn: true,
    countryCode: 'BF',
    title: 'Thomas Sankara',
    subtitle: 'Capitaine & président',
    body:
        "Président du Burkina Faso de 1983 à 1987, il reste un symbole d'intégrité, d'autosuffisance et de fierté africaine pour toute une génération.",
  ),
  AfricaItem(
    id: 'f_maathai',
    kind: 'figure',
    builtIn: true,
    countryCode: 'KE',
    title: 'Wangari Maathai',
    subtitle: 'Prix Nobel de la paix 2004',
    body:
        "Fondatrice du Green Belt Movement, elle a mobilisé des communautés entières pour planter des arbres et défendre l'environnement et les droits des femmes.",
  ),
  AfricaItem(
    id: 'f_makeba',
    kind: 'figure',
    builtIn: true,
    countryCode: 'ZA',
    title: 'Miriam Makeba',
    subtitle: 'Mama Africa',
    body:
        "Chanteuse et militante, sa voix a porté la musique africaine et le combat contre l'apartheid sur les scènes du monde entier.",
  ),
  AfricaItem(
    id: 'f_diop',
    kind: 'figure',
    builtIn: true,
    countryCode: 'SN',
    title: 'Cheikh Anta Diop',
    subtitle: 'Historien & scientifique',
    body:
        "Il a profondément marqué l'étude des civilisations africaines et de l'Égypte ancienne, et inspiré des générations de chercheurs.",
  ),
  AfricaItem(
    id: 'f_senghor',
    kind: 'figure',
    builtIn: true,
    countryCode: 'SN',
    title: 'Léopold Sédar Senghor',
    subtitle: 'Poète & premier président',
    body:
        "Cofondateur du mouvement de la Négritude et premier président du Sénégal indépendant, il a lié poésie, culture et politique.",
  ),
  AfricaItem(
    id: 'f_achebe',
    kind: 'figure',
    builtIn: true,
    countryCode: 'NG',
    title: 'Chinua Achebe',
    subtitle: 'Romancier',
    body:
        "Auteur de « Things Fall Apart » (1958), roman majeur de la littérature africaine lu dans le monde entier.",
  ),
  AfricaItem(
    id: 'f_mansamoussa',
    kind: 'figure',
    builtIn: true,
    countryCode: 'ML',
    title: 'Mansa Moussa',
    subtitle: 'Empereur du Mali',
    body:
        "Au XIVe siècle, son pèlerinage à La Mecque (1324) a rendu l'empire du Mali célèbre dans le monde entier pour sa richesse.",
  ),
  AfricaItem(
    id: 'f_okonjo',
    kind: 'figure',
    builtIn: true,
    countryCode: 'NG',
    title: 'Ngozi Okonjo-Iweala',
    subtitle: 'Économiste',
    body:
        "Première femme et première Africaine à la tête de l'Organisation mondiale du commerce (depuis 2021).",
  ),
  AfricaItem(
    id: 'f_nyerere',
    kind: 'figure',
    builtIn: true,
    countryCode: 'TZ',
    title: 'Julius Nyerere',
    subtitle: 'Père de la nation tanzanienne',
    body:
        "Premier président de la Tanzanie, surnommé Mwalimu (« l'enseignant »), grande figure de l'unité africaine.",
  ),
];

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
        .limit(300);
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

// ============================================================================
// WIDGETS D'ANIMATION
// ============================================================================

/// Motif africain (losanges) animé.
class _PatternPainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  _PatternPainter(this.anim, this.color) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    const step = 30.0;
    const r = 9.0;
    final shift = (anim.value * step * 3) % step;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    var row = 0;
    for (double y = -step; y < size.height + step; y += step) {
      final offset = row.isOdd ? step / 2 : 0.0;
      for (double x = -step * 2; x < size.width + step; x += step) {
        final cx = x + offset + shift;
        final cy = y;
        final path = Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r, cy)
          ..lineTo(cx, cy + r)
          ..lineTo(cx - r, cy)
          ..close();
        canvas.drawPath(path, paint);
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) => old.color != color;
}

/// Zoom lent (Ken Burns) en boucle.
class _KenBurns extends StatefulWidget {
  final Widget child;
  const _KenBurns({required this.child});

  @override
  State<_KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<_KenBurns> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 16))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.scale(
        scale: 1.0 + 0.10 * Curves.easeInOut.transform(_c.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Apparition en cascade (fade + glissement).
class _Reveal extends StatefulWidget {
  final int index;
  final Widget child;
  const _Reveal({required this.index, required this.child});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: 90 * widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Bandeau défilant infini.
class _Ticker extends StatefulWidget {
  final List<String> texts;
  const _Ticker({required this.texts});

  @override
  State<_Ticker> createState() => _TickerState();
}

class _TickerState extends State<_Ticker> {
  final ScrollController _c = ScrollController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 32), (_) {
      if (_c.hasClients) _c.jumpTo(_c.offset + 0.9);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = widget.texts;
    if (texts.isEmpty) return const SizedBox.shrink();
    return ListView.builder(
      controller: _c,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (_, i) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 11, color: _Af.gold),
              const SizedBox(width: 8),
              Text(
                texts[i % texts.length].toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compteur animé.
class _AnimatedStat extends StatelessWidget {
  final double value;
  final int decimals;
  final String suffix;
  final String label;
  const _AnimatedStat({
    required this.value,
    required this.decimals,
    required this.suffix,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: value),
          duration: const Duration(milliseconds: 1600),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${v.toStringAsFixed(decimals)}$suffix',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: _Af.gold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SLIDE HERO
// ============================================================================
class _Slide {
  final String tag;
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String? flag;
  const _Slide({
    required this.tag,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.flag,
  });
}

IconData _iconForTag(String? tag) {
  final t = (tag ?? '').toUpperCase();
  if (t.contains('SPORT') || t.contains('CAN')) return Icons.sports_soccer_rounded;
  if (t.contains('ÉCON') || t.contains('ECON')) return Icons.trending_up_rounded;
  if (t.contains('CULT') || t.contains('MUSIQ')) return Icons.palette_rounded;
  if (t.contains('HIST')) return Icons.history_edu_rounded;
  if (t.contains('JEUN') || t.contains('INNOV')) return Icons.rocket_launch_rounded;
  if (t.contains('POLIT')) return Icons.account_balance_rounded;
  return Icons.bolt_rounded;
}

String _initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
}

// ============================================================================
// PAGE (wrapper conservé pour le routeur)
// ============================================================================
class MonPaysPage extends StatelessWidget {
  const MonPaysPage({super.key});

  @override
  Widget build(BuildContext context) => const AfricaDecouvertePage();
}

class AfricaDecouvertePage extends ConsumerStatefulWidget {
  const AfricaDecouvertePage({super.key});

  @override
  ConsumerState<AfricaDecouvertePage> createState() => _AfricaDecouvertePageState();
}

class _AfricaDecouvertePageState extends ConsumerState<AfricaDecouvertePage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final PageController _heroCtrl = PageController(viewportFraction: 0.94);
  final ScrollController _scrollCtrl = ScrollController();
  late final AnimationController _bgCtrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 22))..repeat();

  Timer? _carouselTimer;
  int _currentHero = 0;
  bool _isBackgrounded = false;
  int _slideCount = 0;

  String? _country; // null = toute l'Afrique
  String _region = 'Tous';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCarousel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _carouselTimer?.cancel();
    _heroCtrl.dispose();
    _scrollCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isBackgrounded = state != AppLifecycleState.resumed;
    if (_isBackgrounded) {
      _carouselTimer?.cancel();
    } else {
      _startCarousel();
    }
  }

  void _startCarousel() {
    _carouselTimer?.cancel();
    _carouselTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_heroCtrl.hasClients && !_isBackgrounded && mounted && _slideCount > 1) {
        _currentHero = (_currentHero + 1) % _slideCount;
        _heroCtrl.animateToPage(
          _currentHero,
          duration: const Duration(milliseconds: 750),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  // ─── Actions ────────────────────────────────────────────────────────────
  void _navigateTo(String route) {
    HapticFeedback.lightImpact();
    try {
      context.push(route);
    } catch (_) {
      _showSnack('Navigation impossible', error: true);
    }
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: ThixPolicy.bodySmallStyle.copyWith(color: ThixPolicy.onBrand)),
        backgroundColor: error ? ThixPolicy.danger : ThixPolicy.inkDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ThixPolicy.rSm)),
      ),
    );
  }

  void _showComingSoon() {
    HapticFeedback.lightImpact();
    _showSnack(AppLocalizations.of(context).t('common_coming_soon'));
  }

  void _selectCountry(String? code) {
    HapticFeedback.selectionClick();
    setState(() {
      _country = code;
      _currentHero = 0;
    });
    if (_heroCtrl.hasClients) _heroCtrl.jumpToPage(0);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openCountryPicker() async {
    HapticFeedback.lightImpact();
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CountryPickerSheet(selected: _country),
    );
    if (res == null) return;
    _selectCountry(res.isEmpty ? null : res);
  }

  Future<void> _openAdmin({String kind = 'hero'}) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdminSheet(initialKind: kind, initialCountry: _country),
    );
  }

  void _showItemDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemDetailSheet(
        item: item,
        onOpenCountry: (code) => _selectCountry(code),
      ),
    );
  }

  String _describeError(Object e) {
    final s = e.toString().replaceAll('\n', ' ').trim();
    final short = s.length > 260 ? '${s.substring(0, 260)}…' : s;
    return '${e.runtimeType} — $short';
  }

  String _initials(String code) {
    final c = code.trim();
    if (c.isEmpty) return '?';
    return c.length >= 2 ? c.substring(0, 2) : c;
  }

  // ─── Sélection de contenu ───────────────────────────────────────────────
  List<_Slide> _heroSlides(List<AfricaItem> all) {
    final slides = <_Slide>[];
    final country = _countryByCode(_country);

    final admin = all.where((i) =>
        i.kind == 'hero' && (_country == null ? i.countryCode == null : i.countryCode == _country));
    for (final i in admin) {
      slides.add(_Slide(
        tag: i.tag ?? (country?.region ?? 'AFRIQUE'),
        title: i.title,
        subtitle: i.subtitle ?? '',
        imageUrl: i.imageUrl,
        flag: country?.flag,
      ));
    }

    if (_country == _kDrcCode) {
      final banners = ref.watch(heroBannersProvider).valueOrNull ?? const <HeroBanner>[];
      for (final b in banners) {
        slides.add(_Slide(
          tag: b.tag ?? 'RDC',
          title: b.title ?? '',
          subtitle: b.subtitle ?? '',
          imageUrl: b.imageUrl,
          flag: country?.flag,
        ));
      }
    }

    if (slides.isEmpty) {
      if (country != null) {
        slides.add(_Slide(
          tag: country.region.toUpperCase(),
          title: country.name,
          subtitle: 'Capitale : ${country.capital}',
          flag: country.flag,
        ));
      } else {
        slides.addAll(const [
          _Slide(
            tag: 'UNITÉ',
            title: 'Afrique Découverte',
            subtitle: 'Un continent, 54 nations, une seule énergie',
            flag: '🌍',
          ),
          _Slide(
            tag: 'JEUNESSE',
            title: 'La jeunesse qui bâtit demain',
            subtitle: "Un continent jeune, créatif et connecté",
          ),
          _Slide(
            tag: 'PATRIMOINE',
            title: 'Mémoire & Héritage',
            subtitle: "Des royaumes anciens aux icônes d'aujourd'hui",
          ),
          _Slide(
            tag: 'INNOVATION',
            title: 'Créer en Afrique',
            subtitle: 'Tech, culture, sport : le continent s’exprime',
          ),
        ]);
      }
    }
    return slides;
  }

  List<AfricaItem> _momentsFor(List<AfricaItem> all) {
    final admin = all
        .where((i) => i.kind == 'moment' && (_country == null ? true : i.countryCode == _country))
        .toList();
    return _country == null ? [...admin, ..._kBuiltInMoments] : admin;
  }

  List<AfricaItem> _figuresFor(List<AfricaItem> all) {
    final admin = all
        .where((i) => i.kind == 'figure' && (_country == null ? true : i.countryCode == _country))
        .toList();
    final builtIn = _kBuiltInFigures
        .where((i) => _country == null ? true : i.countryCode == _country)
        .toList();
    return [...admin, ...builtIn];
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final country = _countryByCode(_country);
    final slides = _heroSlides(all);

    if (_slideCount != slides.length) {
      _slideCount = slides.length;
      if (_currentHero >= _slideCount) _currentHero = 0;
    }

    final moments = _momentsFor(all);
    final figures = _figuresFor(all);

    final sections = <Widget>[
      _buildHero(slides),
      if (country == null) ...[
        _buildExploreCard(),
        _buildStatsStrip(),
        _buildMomentsSection(moments, isAdmin),
        _buildFiguresSection(figures, isAdmin),
      ] else ...[
        _buildCountryProfile(country, isAdmin),
        if (country.code == _kDrcCode) ...[
          _buildAuthoritiesSection(),
          _buildNewsSection(),
          _buildProvincesCarousel(isAdmin),
          _buildPrideSection(),
        ],
        _buildMomentsSection(moments, isAdmin),
        _buildFiguresSection(figures, isAdmin),
        if (country.code == _kDrcCode) ...[
          _buildAlertsRow(),
          _buildHistoricalFigures(),
        ] else
          _buildSoonCard(country, isAdmin),
      ],
    ];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 420,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PatternPainter(_bgCtrl, _Af.green.withOpacity(0.05)),
                ),
              ),
            ),
          ),
          CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildTopBar(isAdmin, country),
              SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: ValueKey(_country ?? 'africa'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 48),
                    child: Column(
                      children: [
                        const SizedBox(height: ThixPolicy.s10),
                        for (var i = 0; i < sections.length; i++) ...[
                          _Reveal(index: i, child: sections[i]),
                          const SizedBox(height: _Compact.sectionGap),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── TOP BAR ───────────────────────────────────────────────────────────
  Widget _buildTopBar(bool isAdmin, _Country? country) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: ThixPolicy.card.withOpacity(0.85),
              border: Border(
                bottom: BorderSide(color: ThixPolicy.border.withOpacity(0.6), width: 1),
              ),
            ),
          ),
        ),
      ),
      title: Semantics(
        header: true,
        child: Row(
          children: [
            RotationTransition(
              turns: _bgCtrl,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_Af.green, _Af.night],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(Icons.public_rounded, color: _Af.gold, size: 18),
              ),
            ),
            const SizedBox(width: ThixPolicy.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'AFRICA',
                    maxLines: 1,
                    style: ThixPolicy.microStyle.copyWith(
                      color: _Af.green,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'DÉCOUVERTE',
                    maxLines: 1,
                    style: ThixPolicy.microStyle.copyWith(
                      color: ThixPolicy.inkDeep,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            _buildCountryChip(country),
            if (isAdmin) ...[
              const SizedBox(width: ThixPolicy.s8),
              _buildAdminButton(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCountryChip(_Country? country) {
    return Semantics(
      button: true,
      label: 'Choisir un pays',
      child: InkWell(
        onTap: _openCountryPicker,
        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 130),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.circular(ThixPolicy.rFull),
            border: Border.all(color: ThixPolicy.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(country?.flag ?? '🌍', style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  country?.name ?? 'Afrique',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.microStyle.copyWith(
                    color: ThixPolicy.inkDeep,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(Icons.expand_more_rounded, size: 16, color: ThixPolicy.inkDeep),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminButton() {
    return Semantics(
      button: true,
      label: 'Espace Admin',
      child: InkWell(
        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
        onTap: () => _openAdmin(),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _Af.red.withOpacity(0.1),
            border: Border.all(color: _Af.red.withOpacity(0.25), width: 1),
          ),
          child: const Icon(Icons.admin_panel_settings_rounded, color: _Af.red, size: 18),
        ),
      ),
    );
  }

  // ─── HERO ──────────────────────────────────────────────────────────────
  Widget _buildHero(List<_Slide> slides) {
    return SizedBox(
      height: _Compact.heroHeight,
      child: PageView.builder(
        controller: _heroCtrl,
        itemCount: slides.length,
        onPageChanged: (i) => setState(() => _currentHero = i),
        itemBuilder: (context, index) => _heroCard(slides[index], index, slides.length),
      ),
    );
  }

  Widget _heroCard(_Slide s, int index, int total) {
    final img = (s.imageUrl ?? '').trim();
    final hasImg = img.startsWith('http://') || img.startsWith('https://');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Stack(
          fit: StackFit.expand,
          children: [
            hasImg
                ? _KenBurns(
                    child: CachedNetworkImage(
                      imageUrl: img,
                      fit: BoxFit.cover,
                      fadeInDuration: const Duration(milliseconds: 400),
                      placeholder: (_, __) => _heroBackdrop(index),
                      errorWidget: (_, __, ___) => _heroBackdrop(index),
                    ),
                  )
                : _heroBackdrop(index),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, _Af.night.withOpacity(0.92)],
                  stops: const [0.3, 1.0],
                ),
              ),
            ),
            if (s.flag != null)
              Positioned(
                right: 18,
                top: 14,
                child: Text(s.flag!, style: const TextStyle(fontSize: 46)),
              ),
            Positioned(
              bottom: ThixPolicy.s16,
              left: ThixPolicy.s16,
              right: ThixPolicy.s16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _Af.gold,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s.tag.toUpperCase(),
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        color: ThixPolicy.inkDeep,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: ThixPolicy.s8),
                  Text(
                    s.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.h2Style.copyWith(
                      color: ThixPolicy.onBrand,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (s.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      s.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.captionStyle.copyWith(color: Colors.white.withOpacity(0.88)),
                    ),
                  ],
                ],
              ),
            ),
            if (total > 1)
              Positioned(
                top: ThixPolicy.s12,
                left: ThixPolicy.s16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    total,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(right: 4),
                      width: i == _currentHero ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _currentHero ? _Af.gold : Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _heroBackdrop(int index) {
    final p = _Af.palettes[index % _Af.palettes.length];
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p[0], p[1]],
            ),
          ),
        ),
        CustomPaint(painter: _PatternPainter(_bgCtrl, Colors.white.withOpacity(0.08))),
        Positioned(
          right: -30,
          top: -30,
          child: Transform.rotate(
            angle: 0.6,
            child: Container(width: 220, height: 30, color: _Af.red.withOpacity(0.30)),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 30,
          child: Icon(Icons.star_rounded, size: 100, color: _Af.gold.withOpacity(0.16)),
        ),
      ],
    );
  }

  // ─── EXPLORER PAR PAYS ─────────────────────────────────────────────────
  Widget _buildExploreCard() {
    final list = _kCountries.where((c) => _region == 'Tous' || c.region == _region).toList();

    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader('Explorer par pays', actionText: 'Les 54 pays', onTap: _openCountryPicker),
            const SizedBox(height: _Compact.innerGap),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  for (final r in _kRegions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _regionChip(r),
                    ),
                ],
              ),
            ),
            const SizedBox(height: _Compact.innerGap),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
                itemBuilder: (_, i) => _countryTile(list[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _regionChip(String r) {
    final sel = _region == r;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _region = r);
      },
      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? _Af.green : ThixPolicy.surfaceSoft,
          borderRadius: BorderRadius.circular(ThixPolicy.rFull),
          border: Border.all(color: sel ? _Af.green : ThixPolicy.border),
        ),
        child: Text(
          r,
          style: ThixPolicy.microStyle.copyWith(
            color: sel ? Colors.white : ThixPolicy.inkDeep,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _countryTile(_Country c) {
    return Semantics(
      button: true,
      label: c.name,
      child: InkWell(
        onTap: () => _selectCountry(c.code),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        child: Container(
          width: 88,
          padding: const EdgeInsets.all(ThixPolicy.s8),
          decoration: BoxDecoration(
            color: ThixPolicy.surfaceSoft,
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
            border: Border.all(color: ThixPolicy.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(c.flag, style: const TextStyle(fontSize: 30)),
              const SizedBox(height: 6),
              Text(
                c.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ThixPolicy.microStyle.copyWith(
                  color: ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── STATS + BANDEAU ───────────────────────────────────────────────────
  Widget _buildStatsStrip() {
    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_Af.night, Color(0xFF12301F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: _Af.red.withOpacity(0.85)),
                  child: const _Ticker(
                    texts: [
                      "Journée de l'Afrique • 25 mai",
                      'CAN 2027',
                      'ZLECAf',
                      'Agenda 2063',
                      '54 pays • 1 continent',
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                child: Row(
                  children: [
                    Expanded(child: _AnimatedStat(value: 54, decimals: 0, suffix: '', label: 'Pays')),
                    Expanded(child: _AnimatedStat(value: 5, decimals: 0, suffix: '', label: 'Régions')),
                    Expanded(child: _AnimatedStat(value: 1.5, decimals: 1, suffix: ' Md', label: 'Habitants')),
                    Expanded(child: _AnimatedStat(value: 30.3, decimals: 1, suffix: ' M km²', label: 'Superficie')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── CE QUI MARQUE LE TEMPS ────────────────────────────────────────────
  Widget _buildMomentsSection(List<AfricaItem> moments, bool isAdmin) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Ce qui marque le temps',
              onAdd: isAdmin ? () => _openAdmin(kind: 'moment') : null,
            ),
            const SizedBox(height: 4),
            Text(
              _country == null
                  ? "Les grands rendez-vous et les mouvements qui font l'Afrique d'aujourd'hui."
                  : "Les moments forts de ce pays.",
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: _Compact.innerGap),
            if (moments.isEmpty)
              _buildEmptyState(
                isAdmin ? 'Aucun temps fort. Utilise + pour en ajouter.' : 'Aucun temps fort pour le moment',
              )
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: moments.length,
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
                  itemBuilder: (_, i) => _momentCard(moments[i], i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _momentCard(AfricaItem m, int index) {
    final p = _Af.palettes[index % _Af.palettes.length];
    final hasImg = (m.imageUrl ?? '').startsWith('http');

    return Semantics(
      button: true,
      label: m.title,
      child: InkWell(
        onTap: () => _showItemDetail(m),
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          child: Container(
            width: 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p[0], p[1]],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImg)
                  CachedNetworkImage(
                    imageUrl: m.imageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.7)],
                    ),
                  ),
                ),
                Positioned(
                  right: -8,
                  top: -8,
                  child: Icon(_iconForTag(m.tag), size: 80, color: Colors.white.withOpacity(0.12)),
                ),
                Padding(
                  padding: const EdgeInsets.all(ThixPolicy.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (m.tag != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: _Af.gold,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            m.tag!.toUpperCase(),
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: ThixPolicy.inkDeep,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        m.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ThixPolicy.titleStyle.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (m.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          m.subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.microStyle.copyWith(color: Colors.white.withOpacity(0.85)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── FIGURES EMBLÉMATIQUES ─────────────────────────────────────────────
  Widget _buildFiguresSection(List<AfricaItem> figures, bool isAdmin) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Figures emblématiques',
              onAdd: isAdmin ? () => _openAdmin(kind: 'figure') : null,
            ),
            const SizedBox(height: 4),
            Text(
              'Celles et ceux qui ont marqué l’histoire et inspirent le continent.',
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: _Compact.innerGap),
            if (figures.isEmpty)
              _buildEmptyState(
                isAdmin ? 'Aucune figure. Utilise + pour en ajouter.' : 'Aucune figure pour le moment',
              )
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: figures.length,
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s12),
                  itemBuilder: (_, i) => _figureCard(figures[i], i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _figureCard(AfricaItem f, int index) {
    final c = _countryByCode(f.countryCode);
    return Semantics(
      button: true,
      label: f.title,
      child: InkWell(
        onTap: () => _showItemDetail(f),
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: SizedBox(
          width: 104,
          child: Column(
            children: [
              _FigureAvatar(item: f, radius: 36, index: index),
              const SizedBox(height: ThixPolicy.s8),
              Text(
                f.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ThixPolicy.captionStyle.copyWith(
                  color: ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${c?.flag ?? '🌍'} ${f.subtitle ?? ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ThixPolicy.microStyle.copyWith(height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── PROFIL PAYS ───────────────────────────────────────────────────────
  Widget _buildCountryProfile(_Country c, bool isAdmin) {
    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Container(
          padding: const EdgeInsets.all(_Compact.cardPad),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_Af.green, _Af.night],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(c.flag, style: const TextStyle(fontSize: 52)),
                  const SizedBox(width: ThixPolicy.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.h2Style.copyWith(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_city_rounded, size: 14, color: _Af.gold),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Capitale : ${c.capital}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ThixPolicy.captionStyle.copyWith(color: Colors.white.withOpacity(0.9)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ThixPolicy.s12),
              Row(
                children: [
                  _profileChip('Afrique ${c.region}'),
                  const SizedBox(width: 8),
                  _profileChip(c.code),
                  const Spacer(),
                  InkWell(
                    onTap: () => _selectCountry(null),
                    borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: _Af.gold,
                        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.public_rounded, size: 14, color: ThixPolicy.inkDeep),
                          const SizedBox(width: 5),
                          Text(
                            'Toute l’Afrique',
                            style: ThixPolicy.microStyle.copyWith(
                              color: ThixPolicy.inkDeep,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: ThixPolicy.microStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _buildSoonCard(_Country c, bool isAdmin) {
    return _padded(
      _card(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _Af.gold.withOpacity(0.18), shape: BoxShape.circle),
              child: const Icon(Icons.construction_rounded, color: _Af.terracotta, size: 22),
            ),
            const SizedBox(width: ThixPolicy.s12),
            Expanded(
              child: Text(
                isAdmin
                    ? "Autorités, actualités et découpage de ${c.name} arrivent bientôt. Ajoute dès maintenant bannières, figures et temps forts avec le bouton admin."
                    : "Autorités, actualités et découpage de ${c.name} arrivent bientôt.",
                style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SECTIONS RDC (historiques) ────────────────────────────────────────
  Widget _buildAuthoritiesSection() {
    final authAsync = ref.watch(topAuthoritiesProvider);

    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Les Hautes Autorités',
              actionText: 'Annuaire',
              onTap: () => _navigateTo('/mon-pays/authorities'),
            ),
            const SizedBox(height: _Compact.innerGap),
            authAsync.when(
              loading: () => _buildSkeletonCard(height: 190),
              error: (_, __) => _buildErrorState(
                'Erreur de chargement',
                onRetry: () => ref.invalidate(topAuthoritiesProvider),
              ),
              data: (authorities) {
                if (authorities.isEmpty) {
                  return _buildEmptyState('Aucune autorité enregistrée');
                }

                int getPriority(String? title) {
                  final t = (title ?? '').toLowerCase();
                  if (t.contains('république') || t.contains('republique')) return 1;
                  if (t.contains('premier') || t.contains('première')) return 2;
                  if (t.contains('sénat') || t.contains('senat')) return 3;
                  if (t.contains('assemblée') || t.contains('assemblee')) return 4;
                  return 99;
                }

                final sortedList = authorities
                  ..sort((a, b) => getPriority(a.title).compareTo(getPriority(b.title)));

                final president = sortedList.first;
                final others = sortedList.length > 1 ? sortedList.sublist(1).take(3).toList() : [];

                return Column(
                  children: [
                    _buildPresidentCard(president),
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: _Compact.innerGap),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: others.map((a) => Expanded(child: _buildAuthorityCard(a))).toList(),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresidentCard(dynamic president) {
    final imgUrl = president.imageUrl ?? 'https://i.pravatar.cc/200';

    return Semantics(
      button: true,
      label: 'Président de la République: ${president.name}',
      child: InkWell(
        onTap: () => _navigateTo('/mon-pays/authorities/${president.id}'),
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: Container(
          padding: const EdgeInsets.all(ThixPolicy.s12),
          decoration: BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.circular(ThixPolicy.rMd),
            border: Border.all(color: ThixPolicy.gold.withOpacity(0.6), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [ThixPolicy.inkDeep, _Af.red, ThixPolicy.gold],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CircleAvatar(
                  radius: _Compact.presidentAvatar,
                  backgroundColor: ThixPolicy.card,
                  backgroundImage: CachedNetworkImageProvider(imgUrl),
                ),
              ),
              const SizedBox(width: ThixPolicy.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _Af.night,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'PRÉSIDENT DE LA RÉPUBLIQUE',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          color: ThixPolicy.gold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: ThixPolicy.s6),
                    Text(
                      president.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.titleStyle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: ThixPolicy.inkDeep,
                      ),
                    ),
                    if (president.title != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        president.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ThixPolicy.microStyle,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ThixPolicy.inkDeep, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorityCard(dynamic authority) {
    final imgUrl = authority.imageUrl ?? 'https://i.pravatar.cc/100';

    return Semantics(
      button: true,
      label: '${authority.name}, ${authority.title}',
      child: InkWell(
        onTap: () => _navigateTo('/mon-pays/authorities/${authority.id}'),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        child: Padding(
          padding: const EdgeInsets.all(ThixPolicy.s6),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ThixPolicy.border, width: 1.5),
                ),
                child: CircleAvatar(
                  radius: _Compact.authorityAvatar,
                  backgroundColor: ThixPolicy.card,
                  backgroundImage: CachedNetworkImageProvider(imgUrl),
                ),
              ),
              const SizedBox(height: ThixPolicy.s8),
              Text(
                authority.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ThixPolicy.captionStyle.copyWith(
                  color: ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                authority.title ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ThixPolicy.microStyle.copyWith(height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNewsSection() {
    final newsState = ref.watch(newsProvider);

    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'À la Une',
              actionText: 'Tout lire',
              onTap: () => _navigateTo('/mon-pays/news'),
            ),
            const SizedBox(height: _Compact.innerGap),
            SizedBox(
              height: _Compact.newsHeight,
              child: newsState.when(
                loading: () => _buildSkeletonCard(height: _Compact.newsHeight),
                error: (e, _) => _buildErrorState(
                  'Erreur de chargement des actualités',
                  onRetry: () => ref.invalidate(newsProvider),
                ),
                data: (articles) {
                  if (articles.isEmpty) {
                    return _buildEmptyState('Aucune actualité disponible');
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: articles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
                    itemBuilder: (context, i) => _buildNewsCard(articles[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsCard(dynamic article) {
    final imgUrl = article.coverImageUrl;
    final dateStr = article.publishedAt != null
        ? DateFormat('dd MMM yyyy', 'fr_FR').format(article.publishedAt!)
        : '';

    return Semantics(
      button: true,
      label: article.title,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => NewsDetailPage(article: article)),
        ),
        child: Container(
          width: _Compact.newsCardWidth,
          decoration: BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
            border: Border.all(color: ThixPolicy.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: imgUrl != null && imgUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imgUrl,
                        height: _Compact.newsImgHeight,
                        width: _Compact.newsCardWidth,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          height: _Compact.newsImgHeight,
                          width: _Compact.newsCardWidth,
                          color: ThixPolicy.surfaceSoft,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          height: _Compact.newsImgHeight,
                          width: _Compact.newsCardWidth,
                          color: ThixPolicy.surfaceSoft,
                          child: const Icon(Icons.newspaper_rounded, color: ThixPolicy.textMuted, size: 28),
                        ),
                      )
                    : Container(
                        height: _Compact.newsImgHeight,
                        width: _Compact.newsCardWidth,
                        color: ThixPolicy.surfaceSoft,
                        child: const Icon(Icons.newspaper_rounded, color: ThixPolicy.textMuted, size: 28),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(ThixPolicy.s10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (dateStr.isNotEmpty)
                      Text(
                        dateStr.toUpperCase(),
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          color: _Af.red,
                          letterSpacing: 0.5,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.captionStyle.copyWith(
                        color: ThixPolicy.inkDeep,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProvincesCarousel(bool isAdmin) {
    final prov = ref.watch(provincesProvider(null));

    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader(
              'Découpage Territorial',
              actionText: 'Carte',
              onTap: () => _navigateTo('/mon-pays/provinces'),
            ),
            const SizedBox(height: _Compact.innerGap),
            prov.when(
              loading: () => SizedBox(
                height: _Compact.provinceHeight,
                child: _buildSkeletonCard(height: _Compact.provinceHeight),
              ),
              error: (e, st) {
                debugPrint('[MonPays] provinces load failed: $e\n$st');
                return _buildErrorState(
                  isAdmin ? 'Provinces : ${_describeError(e)}' : 'Erreur de chargement',
                  onRetry: () => ref.invalidate(provincesProvider),
                );
              },
              data: (list) {
                if (list.isEmpty) {
                  return _buildEmptyState('Aucune province disponible');
                }
                return SizedBox(
                  height: _Compact.provinceHeight,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
                    itemBuilder: (c, i) => _buildProvinceCard(list[i]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProvinceCard(dynamic p) {
    final coatUrl = p.coatOfArmsUrl;

    return Semantics(
      button: true,
      label: 'Province: ${p.name}, Capitale: ${p.capital}',
      child: InkWell(
        onTap: () => _navigateTo('/mon-pays/provinces/${p.id}'),
        child: Container(
          width: _Compact.provinceCardWidth,
          padding: const EdgeInsets.all(ThixPolicy.s10),
          decoration: BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
            border: Border.all(color: ThixPolicy.border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: _Compact.provinceCoat,
                height: _Compact.provinceCoat,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ThixPolicy.surfaceSoft,
                  border: Border.all(color: ThixPolicy.border, width: 1),
                  image: coatUrl != null && coatUrl.isNotEmpty
                      ? DecorationImage(image: CachedNetworkImageProvider(coatUrl), fit: BoxFit.contain)
                      : null,
                ),
                child: (coatUrl == null || coatUrl.isEmpty)
                    ? Center(
                        child: Text(
                          _initials('${p.code}'),
                          style: ThixPolicy.captionStyle.copyWith(
                            color: ThixPolicy.inkDeep,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: ThixPolicy.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.captionStyle.copyWith(
                        color: ThixPolicy.inkDeep,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.capital,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.microStyle,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrideSection() {
    final l10n = AppLocalizations.of(context);
    final citizensAsync = ref.watch(citizensProvider);

    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              l10n.t('mon_pays_citizens_title'),
              actionText: 'Tous les profils',
              onTap: () => _navigateTo(MonPaysRoutes.citizens),
            ),
            const SizedBox(height: 4),
            Text(
              'Ils bâtissent la RDC au quotidien par leur excellence.',
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: _Compact.innerGap),
            SizedBox(
              height: _Compact.prideHeight,
              child: citizensAsync.when(
                loading: () => _buildSkeletonCard(height: _Compact.prideHeight),
                error: (e, _) => _buildErrorState(
                  l10n.t('mon_pays_citizens_error'),
                  onRetry: () => ref.invalidate(citizensProvider),
                ),
                data: (citizens) {
                  if (citizens.isEmpty) {
                    return _buildEmptyState(l10n.t('mon_pays_citizens_empty'));
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: citizens.length,
                    separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s12),
                    itemBuilder: (context, i) {
                      final citizen = citizens[i];
                      return InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          showCitizenDetailSheet(context, citizen);
                        },
                        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                        child: _buildCitizenCard(citizen),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCitizenCard(dynamic citizen) {
    final photoUrl = citizen.photoUrl;

    return Semantics(
      button: true,
      label: '${citizen.fullName}, ${citizen.domain}',
      child: SizedBox(
        width: _Compact.citizenWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ThixPolicy.gold, width: 2),
              ),
              child: CircleAvatar(
                radius: _Compact.citizenAvatar,
                backgroundColor: ThixPolicy.surfaceSoft,
                backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                    ? CachedNetworkImageProvider(photoUrl)
                    : null,
                child: (photoUrl == null || photoUrl.isEmpty)
                    ? const Icon(Icons.person_rounded, color: ThixPolicy.inkDeep, size: 22)
                    : null,
              ),
            ),
            const SizedBox(height: ThixPolicy.s6),
            Text(
              citizen.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: ThixPolicy.microStyle.copyWith(
                color: ThixPolicy.inkDeep,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              citizen.domain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 8, color: _Af.red, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsRow() {
    return _padded(
      Row(
        children: [
          Expanded(child: _buildAlertCard(_Af.red, 'Personne\nRecherchée', Icons.warning_amber_rounded)),
          const SizedBox(width: ThixPolicy.s12),
          Expanded(child: _buildAlertCard(ThixPolicy.inkDeep, 'Recherche\nCitoyenne', Icons.person_search_rounded)),
        ],
      ),
    );
  }

  Widget _buildAlertCard(Color color, String title, IconData icon) {
    return Semantics(
      button: true,
      label: title.replaceAll('\n', ' '),
      child: InkWell(
        onTap: _showComingSoon,
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: _card(
          padding: const EdgeInsets.all(ThixPolicy.s12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: ThixPolicy.s10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  style: ThixPolicy.captionStyle.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoricalFigures() {
    final l10n = AppLocalizations.of(context);
    final figuresAsync = ref.watch(historicalFiguresProvider);

    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              l10n.t('mon_pays_figures_title'),
              actionText: l10n.t('mon_pays_figures_explore'),
              onTap: () => _navigateTo(MonPaysRoutes.historicalFigures),
            ),
            const SizedBox(height: 4),
            Text(l10n.t('mon_pays_figures_subtitle'), style: ThixPolicy.microStyle),
            const SizedBox(height: _Compact.innerGap),
            SizedBox(
              height: 150,
              child: figuresAsync.when(
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => Container(
                    width: 110,
                    decoration: BoxDecoration(
                      color: ThixPolicy.surfaceStrong,
                      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                    ),
                  ),
                ),
                error: (_, __) => Center(
                  child: TextButton.icon(
                    onPressed: () => ref.invalidate(historicalFiguresProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(l10n.t('common_retry'), style: ThixPolicy.captionStyle),
                  ),
                ),
                data: (figures) {
                  if (figures.isEmpty) {
                    return Center(
                      child: Text(l10n.t('mon_pays_figures_empty'), style: ThixPolicy.captionStyle),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: figures.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => HistoricalFigureTile(figure: figures[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── UTILITAIRES ───────────────────────────────────────────────────────
  Widget _padded(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: ThixPolicy.s16),
        child: child,
      );

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(_Compact.cardPad),
      decoration: BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        border: Border.all(color: ThixPolicy.card, width: 1.5),
        boxShadow: ThixPolicy.shadowCard(opacity: 0.04),
      ),
      child: child,
    );
  }

  Widget _sectionHeader(
    String title, {
    String? actionText,
    VoidCallback? onTap,
    VoidCallback? onAdd,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_Af.red, _Af.gold, _Af.green],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: ThixPolicy.s10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ThixPolicy.h3Style.copyWith(
              color: ThixPolicy.inkDeep,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (onAdd != null) ...[
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(ThixPolicy.rFull),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _Af.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded, size: 16, color: _Af.red),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (actionText != null && onTap != null)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(ThixPolicy.rMd),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ThixPolicy.inkDeep.withOpacity(0.06),
                borderRadius: BorderRadius.circular(ThixPolicy.rMd),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: ThixPolicy.microStyle.copyWith(
                      color: ThixPolicy.inkDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 9, color: ThixPolicy.inkDeep),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSkeletonCard({double height = 80}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: ThixPolicy.surfaceStrong,
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: ThixPolicy.primary),
      ),
    );
  }

  Widget _buildErrorState(String message, {VoidCallback? onRetry}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(ThixPolicy.s20),
      decoration: BoxDecoration(
        color: ThixPolicy.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: ThixPolicy.danger, size: 34),
          const SizedBox(height: ThixPolicy.s10),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: ThixPolicy.s10),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 14),
              label: const Text('Réessayer', style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: const Size(0, 34),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(ThixPolicy.s20),
      decoration: BoxDecoration(
        color: ThixPolicy.surfaceSoft,
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_rounded, color: ThixPolicy.textMuted, size: 34),
          const SizedBox(height: ThixPolicy.s10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// AVATAR FIGURE
// ============================================================================
class _FigureAvatar extends StatelessWidget {
  final AfricaItem item;
  final double radius;
  final int index;
  const _FigureAvatar({required this.item, required this.radius, required this.index});

  @override
  Widget build(BuildContext context) {
    final p = _Af.palettes[index % _Af.palettes.length];
    final hasImg = (item.imageUrl ?? '').startsWith('http');

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [_Af.gold, _Af.red, _Af.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: p[0],
        backgroundImage: hasImg ? CachedNetworkImageProvider(item.imageUrl!) : null,
        child: hasImg
            ? null
            : Text(
                _initialsOf(item.title),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: radius * 0.6,
                ),
              ),
      ),
    );
  }
}

// ============================================================================
// FEUILLE DÉTAIL (figure / temps fort)
// ============================================================================
class _ItemDetailSheet extends StatelessWidget {
  final AfricaItem item;
  final void Function(String code) onOpenCountry;
  const _ItemDetailSheet({required this.item, required this.onOpenCountry});

  @override
  Widget build(BuildContext context) {
    final c = _countryByCode(item.countryCode);
    final isFigure = item.kind == 'figure';
    final hasImg = (item.imageUrl ?? '').startsWith('http');

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ThixPolicy.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              if (isFigure)
                _FigureAvatar(item: item, radius: 48, index: 0)
              else if (hasImg)
                ClipRRect(
                  borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _Af.gold.withOpacity(0.18), shape: BoxShape.circle),
                  child: Icon(_iconForTag(item.tag), size: 34, color: _Af.terracotta),
                ),
              const SizedBox(height: 14),
              if (item.tag != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: _Af.gold, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    item.tag!.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: ThixPolicy.inkDeep,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              if (item.tag != null) const SizedBox(height: 8),
              Text(
                item.title,
                textAlign: TextAlign.center,
                style: ThixPolicy.h2Style.copyWith(
                  color: ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (item.subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  item.subtitle!,
                  textAlign: TextAlign.center,
                  style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary),
                ),
              ],
              if (c != null) ...[
                const SizedBox(height: 10),
                Text('${c.flag}  ${c.name}',
                    style: ThixPolicy.captionStyle.copyWith(
                      color: ThixPolicy.inkDeep,
                      fontWeight: FontWeight.w800,
                    )),
              ],
              if (item.body != null) ...[
                const SizedBox(height: 14),
                Text(
                  item.body!,
                  textAlign: TextAlign.center,
                  style: ThixPolicy.bodyStyle.copyWith(height: 1.5),
                ),
              ],
              if (c != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onOpenCountry(c.code);
                    },
                    icon: Text(c.flag, style: const TextStyle(fontSize: 16)),
                    label: Text('Découvrir ${c.name}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _Af.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SÉLECTEUR DE PAYS
// ============================================================================
class _CountryPickerSheet extends StatefulWidget {
  final String? selected;
  const _CountryPickerSheet({required this.selected});

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  String _query = '';
  String _region = 'Tous';

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâä]'), 'a')
      .replaceAll(RegExp('[îï]'), 'i')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll(RegExp('[ùûü]'), 'u')
      .replaceAll('ç', 'c');

@override
  Widget build(BuildContext context) {
    final q = _norm(_query.trim());
    final list = _kCountries.where((c) {
      final okRegion = _region == 'Tous' || c.region == _region;
      final okQuery = q.isEmpty || _norm(c.name).contains(q) || _norm(c.capital).contains(q);
      return okRegion && okQuery;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ThixPolicy.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un pays ou une capitale…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: ThixPolicy.surfaceSoft,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final r in _kRegions)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(r),
                          selected: _region == r,
                          selectedColor: _Af.green,
                          labelStyle: TextStyle(
                            color: _region == r ? Colors.white : ThixPolicy.inkDeep,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _region = r),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  children: [
                    ListTile(
                      leading: const Text('🌍', style: TextStyle(fontSize: 26)),
                      title: Text(
                        'Toute l’Afrique',
                        style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900),
                      ),
                      subtitle: const Text('Vue panafricaine'),
                      trailing: widget.selected == null
                          ? const Icon(Icons.check_circle_rounded, color: _Af.green)
                          : null,
                      onTap: () => Navigator.pop(context, ''),
                    ),
                    const Divider(height: 1),
                    for (final c in list)
                      ListTile(
                        leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                        title: Text(
                          c.name,
                          style: ThixPolicy.bodyStyle.copyWith(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text('${c.capital} • ${c.region}'),
                        trailing: widget.selected == c.code
                            ? const Icon(Icons.check_circle_rounded, color: _Af.green)
                            : null,
                        onTap: () => Navigator.pop(context, c.code),
                      ),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('Aucun pays trouvé')),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// ESPACE ADMIN : charger bannières / figures / temps forts
// ============================================================================
class _AdminSheet extends ConsumerStatefulWidget {
  final String initialKind;
  final String? initialCountry;
  const _AdminSheet({required this.initialKind, this.initialCountry});

  @override
  ConsumerState<_AdminSheet> createState() => _AdminSheetState();
}

class _AdminSheetState extends ConsumerState<_AdminSheet> {
  late String _kind;
  String? _country;

  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _tag = TextEditingController();
  final _body = TextEditingController();

  Uint8List? _imageBytes;
  String? _imageName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _country = widget.initialCountry;
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _tag.dispose();
    _body.dispose();
    super.dispose();
  }

  String get _titleLabel => _kind == 'figure' ? 'Nom' : 'Titre';
  String get _subLabel => _kind == 'figure' ? 'Rôle / fonction' : 'Sous-titre';
  String get _bodyLabel => _kind == 'figure' ? 'Biographie' : 'Détails (optionnel)';
  bool get _showTag => _kind != 'figure';
  bool get _showBody => _kind != 'hero';

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: ThixPolicy.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      );

  String _mime(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _pickImage() async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      if (f.bytes == null) return;
      if (f.bytes!.length > 10 * 1024 * 1024) {
        setState(() => _error = 'Image trop volumineuse (max 10 Mo).');
        return;
      }
      setState(() {
        _imageBytes = f.bytes;
        _imageName = f.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Sélection impossible : $e');
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '$_titleLabel obligatoire.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      String? url;
      if (_imageBytes != null) {
        final uid = Supabase.instance.client.auth.currentUser?.id ?? 'admin';
        final ext = (_imageName ?? 'img.jpg').contains('.')
            ? _imageName!.split('.').last.toLowerCase()
            : 'jpg';
        final path = 'africa/$uid/${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(99999)}.$ext';
        url = await StorageService.instance
            .upload(
              bucket: _kUploadBucket,
              path: path,
              bytes: _imageBytes!,
              contentType: _mime(_imageName ?? 'img.jpg'),
            )
            .timeout(const Duration(seconds: 60));
      }

      String? clean(String v) => v.trim().isEmpty ? null : v.trim();

      await Supabase.instance.client.from('africa_content').insert({
        'kind': _kind,
        'country_code': _country,
        'title': _title.text.trim(),
        'subtitle': clean(_subtitle.text),
        'tag': _showTag ? clean(_tag.text) : null,
        'body': _showBody ? clean(_body.text) : null,
        'image_url': url,
        'is_active': true,
      });

      ref.invalidate(africaContentProvider);

      if (!mounted) return;
      _title.clear();
      _subtitle.clear();
      _tag.clear();
      _body.clear();
      setState(() {
        _imageBytes = null;
        _imageName = null;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publié ✓'), backgroundColor: _Af.green),
      );
    } catch (e) {
      debugPrint('[AfricaAdmin] save error: $e');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Échec : ${e.toString().replaceAll('\n', ' ')}';
        });
      }
    }
  }

  Future<void> _delete(AfricaItem it) async {
    try {
      await Supabase.instance.client.from('africa_content').delete().eq('id', it.id);
      ref.invalidate(africaContentProvider);
    } catch (e) {
      if (mounted) setState(() => _error = 'Suppression impossible : $e');
    }
  }

  Widget _kindChip(String key, String label, IconData icon) {
    final sel = _kind == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _kind = key),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? _Af.green : ThixPolicy.surfaceSoft,
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: sel ? Colors.white : ThixPolicy.inkDeep),
              const SizedBox(height: 3),
              Text(
                label,
                style: ThixPolicy.microStyle.copyWith(
                  color: sel ? Colors.white : ThixPolicy.inkDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final existing = all.where((i) => i.kind == _kind).toList();

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ThixPolicy.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.admin_panel_settings_rounded, color: _Af.red, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Espace admin — Africa Découverte',
                    style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _kindChip('hero', 'Bannière', Icons.view_carousel_rounded),
                  const SizedBox(width: 8),
                  _kindChip('figure', 'Figure', Icons.person_rounded),
                  const SizedBox(width: 8),
                  _kindChip('moment', 'Temps fort', Icons.bolt_rounded),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                value: _country,
                isExpanded: true,
                decoration: _dec('Destination'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('🌍  Toute l’Afrique')),
                  for (final c in _kCountries)
                    DropdownMenuItem<String?>(value: c.code, child: Text('${c.flag}  ${c.name}')),
                ],
                onChanged: (v) => setState(() => _country = v),
              ),
              const SizedBox(height: 10),
              TextField(controller: _title, decoration: _dec(_titleLabel)),
              const SizedBox(height: 10),
              TextField(controller: _subtitle, decoration: _dec(_subLabel)),
              if (_showTag) ...[
                const SizedBox(height: 10),
                TextField(controller: _tag, decoration: _dec('Étiquette (ex : SPORT, CULTURE, ÉCONOMIE)')),
              ],
              if (_showBody) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _body,
                  minLines: 3,
                  maxLines: 6,
                  decoration: _dec(_bodyLabel),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickImage,
                    icon: const Icon(Icons.image_rounded, size: 18),
                    label: Text(_imageBytes == null ? 'Ajouter une image' : 'Changer l’image'),
                  ),
                  const SizedBox(width: 10),
                  if (_imageBytes != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(_imageBytes!, width: 52, height: 40, fit: BoxFit.cover),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _imageBytes = null;
                        _imageName = null;
                      }),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ThixPolicy.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                  ),
                  child: SelectableText(
                    _error!,
                    style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _Af.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ThixPolicy.rFull)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Publier', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Déjà publiés (${existing.length})',
                style: ThixPolicy.labelStyle.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              if (existing.isEmpty)
                Text('Rien de publié pour cette catégorie.', style: ThixPolicy.microStyle)
              else
                for (final it in existing)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Text(_countryByCode(it.countryCode)?.flag ?? '🌍', style: const TextStyle(fontSize: 22)),
                    title: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      _countryByCode(it.countryCode)?.name ?? 'Toute l’Afrique',
                      style: ThixPolicy.microStyle,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: ThixPolicy.danger, size: 20),
                      onPressed: () => _delete(it),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
