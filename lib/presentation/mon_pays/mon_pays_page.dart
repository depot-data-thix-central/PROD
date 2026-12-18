// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE v7 — REFONTE INSTITUTIONNELLE « VERRE DÉPOLI »
// • Charte claire : papier ivoire + encre marine + or souverain + ruban panafricain
// • Glassmorphism lumineux (BackdropFilter ciblé : hero, barre compacte, spotlight)
// • Vrais icônes Material rounded (zéro emoji décoratif) + drapeaux HD (flagcdn)
// • Barre compacte floutée au scroll, sceau institutionnel, ticker, stats animées
// • Logique inchangée : providers, routes, sheets (picker / admin / détail)

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'africa/africa_core.dart';
import 'africa/africa_widgets.dart';
import 'africa/africa_admin_sheet.dart';
// ignore: unused_import — l’ancien hero n’est plus utilisé ici, import conservé par sécurité.
import 'africa/africa_hero.dart';
import 'africa/africa_modules.dart';
import 'africa/africa_country_page.dart';

export 'africa/africa_core.dart' show isAdminProvider, AfricaItem, africaContentProvider;

// ============================================================================
// DESIGN TOKENS — « AFRIQUE DÉCOUVERTE » institutionnel clair
// ============================================================================
class _D {
  static const ink = Color(0xFF0B2545); // encre marine (texte / boutons)
  static const inkSoft = Color(0xFF3A5570);
  static const gold = Color(0xFFC8A24B); // or souverain
  static const goldDeep = Color(0xFF9C7A2E);
  static const paper = Color(0xFFF4F6F8); // fond page
  static const sheet = Color(0xFFFBFCFE); // papier du contenu
  static const royal = Color(0xFF2F5DA8);
  static const green = Color(0xFF1E7A46);
  static const red = Color(0xFFB23A48);
  static const hairline = Color(0x140B2545);

  static const softShadow = [
    BoxShadow(color: Color(0x120B2545), blurRadius: 18, offset: Offset(0, 8)),
  ];
  static const tileShadow = [
    BoxShadow(color: Color(0x0D0B2545), blurRadius: 10, offset: Offset(0, 4)),
  ];
}

class _Tint {
  final Color bg, fg;
  const _Tint(this.bg, this.fg);
}

const _tints = <_Tint>[
  _Tint(Color(0xFFE8EEF9), Color(0xFF2F5DA8)), // bleu
  _Tint(Color(0xFFF7EFDD), Color(0xFF9C7A2E)), // or
  _Tint(Color(0xFFE6F2EA), Color(0xFF1E7A46)), // vert
  _Tint(Color(0xFFF9E9E7), Color(0xFFB23A48)), // rouge
];

// Vrais icônes par service (ajuste les clés selon africa_modules.dart)
const _svcIcons = <String, IconData>{
  'itineraire': Icons.route_rounded,
  'checklist': Icons.fact_check_rounded,
  'sos': Icons.emergency_share_rounded,
  'traducteur': Icons.translate_rounded,
  'quiz': Icons.quiz_rounded,
  'culture': Icons.theater_comedy_rounded,
  'cultures': Icons.theater_comedy_rounded,
  'histoire': Icons.account_balance_rounded,
  'institutions': Icons.account_balance_rounded,
  'cuisine': Icons.restaurant_rounded,
  'gastronomie': Icons.restaurant_rounded,
  'musique': Icons.music_note_rounded,
  'arts': Icons.palette_rounded,
  'langues': Icons.translate_rounded,
  'carte': Icons.map_rounded,
  'cartes': Icons.map_rounded,
  'visa': Icons.badge_rounded,
  'visas': Icons.badge_rounded,
  'sante': Icons.medical_services_rounded,
  'meteo': Icons.wb_sunny_rounded,
  'devises': Icons.currency_exchange_rounded,
  'monnaie': Icons.currency_exchange_rounded,
  'transport': Icons.directions_bus_rounded,
  'vols': Icons.flight_rounded,
  'actualites': Icons.newspaper_rounded,
  'news': Icons.newspaper_rounded,
  'afcon': Icons.sports_soccer_rounded,
  'sport': Icons.sports_rounded,
  'patrimoine': Icons.museum_rounded,
  'merveilles': Icons.terrain_rounded,
  'figures': Icons.person_rounded,
  'peuples': Icons.groups_rounded,
  'ambassades': Icons.flag_rounded,
  'business': Icons.business_center_rounded,
  'investir': Icons.trending_up_rounded,
  'etudier': Icons.school_rounded,
  'diaspora': Icons.groups_rounded,
  'faune': Icons.pets_rounded,
  'flore': Icons.local_florist_rounded,
  'videos': Icons.play_circle_rounded,
  'moments': Icons.event_rounded,
  'guides': Icons.explore_rounded,
  'securite': Icons.shield_rounded,
  'hotels': Icons.hotel_rounded,
};

const _svcCaptions = <String, String>{
  'itineraire': 'Planifiez vos étapes',
  'checklist': 'Ne rien oublier',
  'sos': 'Assistance 24/7',
  'traducteur': 'Langues locales',
  'quiz': 'Testez vos acquis',
};

const _kindIcons = <String, IconData>{
  'moment': Icons.event_rounded,
  'figure': Icons.person_rounded,
  'video': Icons.play_circle_rounded,
  'wonder': Icons.terrain_rounded,
  'culture': Icons.theater_comedy_rounded,
  'language': Icons.translate_rounded,
  'people': Icons.groups_rounded,
};

const _kindOverlines = <String, String>{
  'moment': 'CHRONIQUE',
  'wonder': 'PATRIMOINE',
  'video': 'MÉDIATHÈQUE',
  'culture': 'TRADITIONS',
  'language': 'LINGUISTIQUE',
  'people': 'SOCIÉTÉS',
};

IconData _svcIcon(String key) => _svcIcons[key.toLowerCase()] ?? Icons.explore_rounded;

// ============================================================================
// WRAPPER (routeur inchangé)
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
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _exploreKey = GlobalKey();
  late final AnimationController _bgCtrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 22))..repeat();

  Timer? _featTimer;
  int _featIdx = 0;
  bool _compact = false;

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _featTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) setState(() => _featIdx++);
    });
  }

  void _onScroll() {
    final show = _scrollCtrl.hasClients && _scrollCtrl.offset > 320;
    if (show != _compact && mounted) setState(() => _compact = show);
  }

  @override
  void dispose() {
    _featTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  // ─── Actions (inchangées) ───────────────────────────────────────────────
  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: _D.ink,
    ));
  }

  void _go(String route) {
    HapticFeedback.lightImpact();
    context.push(route);
  }

  void _openCountry(String code) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AfricaCountryPage(code: code)),
    );
  }

  Future<void> _openPicker() async {
    HapticFeedback.lightImpact();
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CountryPickerSheet(selected: null),
    );
    if (res == null || res.isEmpty) return;
    _openCountry(res);
  }

  Future<void> _openAdmin({String kind = 'hero'}) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminSheet(initialKind: kind, initialCountry: null),
    );
  }

  void _showDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(
        item: item,
        theme: themeFor(item.countryCode, _profiles),
        onOpenCountry: _openCountry,
      ),
    );
  }

  void _scrollToExplore() {
    final ctx = _exploreKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    }
  }

  void _openAfcon() {
    final path = kAfricaRoutes['afcon'];
    if (path != null) {
      _go(path);
    } else {
      _toast('Hub CAN 2027 : bientôt branché ici');
    }
  }

  void _openAllServices() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AllServicesPage()));
  }

  List<AfricaItem> _itemsBy(String kind) => _all.where((i) => i.kind == kind).toList();
  bool _show(List l) => l.isNotEmpty || _isAdmin;

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    _profiles = profilesOf(_all);

    final mapImages = _all
        .where((i) => i.kind == 'hero' && i.countryCode == null)
        .map((i) => i.thumbnailUrl)
        .whereType<String>()
        .where((u) => u.startsWith('http'))
        .toList();

    final moments = _itemsBy('moment');
    final figures = _itemsBy('figure');
    final videos = _itemsBy('video');
    final wonders = _itemsBy('wonder');
    final cultures = _itemsBy('culture');
    final languages = _itemsBy('language');
    final peoples = _itemsBy('people');

    final mq = MediaQuery.of(context);

    final sections = <Widget>[
      _chooser(),
      const SizedBox(height: 16),
      _featuredCountry(),
      const SizedBox(height: 22),
      KeyedSubtree(key: _exploreKey, child: _exploreSection()),
      const SizedBox(height: 18),
      _afconBanner(),
      const SizedBox(height: 22),
      _travelTools(),
      const SizedBox(height: 22),
      _statsStrip(),
      if (_show(moments)) ...[
        const SizedBox(height: 22),
        _mediaSection('moment', 'Ce qui marque le temps', moments),
      ],
      if (_show(figures)) ...[
        const SizedBox(height: 22),
        _figuresSection(figures),
      ],
      if (_show(wonders)) ...[
        const SizedBox(height: 22),
        _mediaSection('wonder', 'Merveilles d’Afrique', wonders),
      ],
      if (_show(videos)) ...[
        const SizedBox(height: 22),
        _mediaSection('video', 'Vidéos & Reportages', videos),
      ],
      if (_show(cultures)) ...[
        const SizedBox(height: 22),
        _mediaSection('culture', 'Cultures & Traditions', cultures),
      ],
      if (_show(languages)) ...[
        const SizedBox(height: 22),
        _mediaSection('language', 'Langues d’Afrique', languages),
      ],
      if (_show(peoples)) ...[
        const SizedBox(height: 22),
        _mediaSection('people', 'Peuples & Communautés', peoples),
      ],
      const SizedBox(height: 30),
      _footer(),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _D.paper,
        extendBodyBehindAppBar: true,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.small(
                onPressed: () => _openAdmin(kind: 'hero'),
                backgroundColor: _D.ink,
                foregroundColor: _D.gold,
                tooltip: 'Publier',
                child: const Icon(Icons.add_rounded, size: 22),
              )
            : null,
        body: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              child: Stack(
                children: [
                  // Auras colorées derrière le hero (révèlent le verre dépoli)
                  const Positioned(
                    top: 0, left: 0, right: 0, height: 560,
                    child: CustomPaint(painter: _AuraPainter()),
                  ),
                  Column(
                    children: [
                      _hero(mq, mapImages),
                      // Feuille de contenu « papier officiel »
                      Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: _D.sheet,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                          border: Border(top: BorderSide(color: Colors.white, width: 1.6)),
                        ),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: const _DotsPainter(),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
                              child: Column(children: sections),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Barre compacte en verre dépoli (apparaît au scroll)
            Positioned(
              top: 0, left: 0, right: 0,
              child: IgnorePointer(
                ignoring: !_compact,
                child: AnimatedOpacity(
                  opacity: _compact ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: _topBar(mq),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BARRE COMPACTE FLOUTÉE ─────────────────────────────────────────────
  Widget _topBar(MediaQueryData mq) {
    final canPop = Navigator.of(context).canPop();
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.only(top: mq.padding.top),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.78),
            border: const Border(bottom: BorderSide(color: _D.hairline)),
          ),
          child: SizedBox(
            height: 54,
            child: Row(
              children: [
                const SizedBox(width: 12),
                if (canPop)
                  _roundBtn(Icons.arrow_back_rounded, () => Navigator.of(context).maybePop(), size: 34)
                else
                  _seal(size: 32),
                const SizedBox(width: 10),
                const Text('Afrique Découverte',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _D.ink)),
                const Spacer(),
                _roundBtn(Icons.search_rounded, _openPicker, size: 34),
                if (_isAdmin) ...[const SizedBox(width: 6), _adminMenu()],
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _adminMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Espace Admin',
      onSelected: (v) => v == 'africa' ? _openAdmin() : _go('/mon-pays/admin'),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'africa', child: Text('Publier du contenu Africa')),
        PopupMenuItem(value: 'drc', child: Text('Espace admin RDC')),
      ],
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.75),
          border: Border.all(color: _D.gold.withOpacity(0.45)),
        ),
        child: const Icon(Icons.admin_panel_settings_rounded, color: _D.goldDeep, size: 19),
      ),
    );
  }

  // ─── HERO INSTITUTIONNEL CLAIR ──────────────────────────────────────────
  Widget _hero(MediaQueryData mq, List<String> mapImages) {
    final canPop = Navigator.of(context).canPop();
    return Stack(
      children: [
        if (mapImages.isNotEmpty)
          Positioned(
            right: -28, top: mq.padding.top + 44,
            child: Opacity(
              opacity: 0.14,
              child: CachedNetworkImage(
                imageUrl: mapImages.first, width: 250, fit: BoxFit.fitWidth,
                errorWidget: (_, __, ___) => const SizedBox(),
              ),
            ),
          )
        else
          Positioned(
            right: -30, top: mq.padding.top + 30,
            child: Icon(Icons.public_rounded, size: 230, color: _D.ink.withOpacity(0.045)),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PanAfricanRibbon(),
            SizedBox(height: mq.padding.top + 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  if (canPop)
                    _roundBtn(Icons.arrow_back_rounded, () => Navigator.of(context).maybePop())
                  else
                    _seal(size: 42),
                  const Spacer(),
                  _roundBtn(Icons.search_rounded, _openPicker),
                  if (_isAdmin) ...[const SizedBox(width: 8), _adminMenu()],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 26, height: 2, color: _D.gold),
                      const SizedBox(width: 8),
                      Text('THIX HUB • PORTAIL CONTINENTAL',
                          style: TextStyle(
                              fontSize: 9, fontWeight: FontWeight.w900,
                              letterSpacing: 1.8, color: _D.goldDeep)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    const TextSpan(
                      text: 'Afrique\n',
                      style: TextStyle(
                          fontSize: 36, fontWeight: FontWeight.w900,
                          color: _D.ink, height: 1.04, letterSpacing: -0.8),
                      children: [
                        TextSpan(text: 'Découverte'),
                        TextSpan(text: '.', style: TextStyle(color: _D.gold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Cultures, institutions, patrimoine et actualités\ndes 54 États du continent.',
                    style: TextStyle(fontSize: 12.5, color: ThixPolicy.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  _searchPill(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _primaryBtn('Explorer le continent', Icons.explore_rounded, _scrollToExplore)),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: 'Choisir un pays',
                        child: _Glass(
                          onTap: _openPicker, radius: 14, blur: 14,
                          padding: const EdgeInsets.all(12),
                          child: const Icon(Icons.flag_rounded, size: 21, color: _D.ink),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ],
    );
  }

  Widget _searchPill() {
    return _Glass(
      onTap: _openPicker, radius: 16, blur: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 19, color: _D.inkSoft),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Rechercher un pays, une culture…',
                style: TextStyle(fontSize: 12.5, color: ThixPolicy.textSecondary)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: _D.gold.withOpacity(0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('54 pays',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: _D.goldDeep)),
          ),
        ],
      ),
    );
  }

  Widget _primaryBtn(String label, IconData icon, VoidCallback onTap) {
    return SizedBox(
      height: 46,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: _D.ink,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap, {double size = 38}) {
    return _Glass(
      onTap: onTap, radius: size, blur: 10,
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: size, height: size,
        child: Icon(icon, size: size * 0.5, color: _D.ink),
      ),
    );
  }

  // Sceau institutionnel à double anneau
  Widget _seal({double size = 56, IconData icon = Icons.public_rounded}) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.85),
        border: Border.all(color: _D.gold.withOpacity(0.55), width: 1.4),
        boxShadow: _D.tileShadow,
      ),
      alignment: Alignment.center,
      child: Container(
        width: size - 9, height: size - 9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _D.gold.withOpacity(0.35), width: 0.8),
        ),
        child: Icon(icon, size: size * 0.42, color: _D.goldDeep),
      ),
    );
  }

  // Drapeau HD rond (flagcdn) + fallback emoji
  Widget _flagBadge(String? code, String emoji, double size, {bool highlighted = false}) {
    final ok = code != null && code.length == 2;
    final fallback = Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.55)));
    return Container(
      width: size + 6, height: size + 6,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: highlighted ? _D.gold : _D.ink.withOpacity(0.08),
          width: highlighted ? 2 : 1,
        ),
        boxShadow: highlighted
            ? [BoxShadow(color: _D.gold.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 3))]
            : _D.tileShadow,
      ),
      child: ClipOval(
        child: SizedBox(
          width: size, height: size,
          child: ok
              ? CachedNetworkImage(
                  imageUrl: 'https://flagcdn.com/w160/${code.toLowerCase()}.png',
                  width: size, height: size, fit: BoxFit.cover,
                  placeholder: (_, __) => const ColoredBox(color: Color(0xFFEDF1F6)),
                  errorWidget: (_, __, ___) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }

  // ─── EN-TÊTE DE SECTION ─────────────────────────────────────────────────
  Widget _sectionHeader(String title,
      {String? overline, String? action, VoidCallback? onAction, VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(
          width: 3, height: overline != null ? 30 : 22,
          decoration: BoxDecoration(color: _D.gold, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (overline != null)
                Text(overline,
                    style: const TextStyle(
                        fontSize: 8.5, fontWeight: FontWeight.w900,
                        letterSpacing: 1.5, color: _D.goldDeep)),
              Text(title,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.w900,
                      color: _D.ink, letterSpacing: -0.2)),
            ],
          ),
        ),
        if (onAdd != null && _isAdmin)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _Glass(
              onTap: onAdd, radius: 20, padding: const EdgeInsets.all(6),
              tint: _D.gold.withOpacity(0.14),
              child: const Icon(Icons.add_rounded, size: 15, color: _D.goldDeep),
            ),
          ),
        if (action != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Text(action,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12, color: _D.royal)),
                  const Icon(Icons.chevron_right_rounded, size: 15, color: _D.royal),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ─── CHOISISSEZ UN PAYS (drapeaux HD) ───────────────────────────────────
  Widget _chooser() {
    final list = orderedCountries();
    final featCode = list[_featIdx % list.length].code;
    return Column(
      children: [
        _sectionHeader('Choisissez un pays',
            overline: 'LES 54 ÉTATS', action: 'Voir tous', onAction: _openPicker),
        const SizedBox(height: 12),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final c = list[i];
              final hl = c.code == featCode;
              return InkWell(
                onTap: () => _openCountry(c.code),
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    children: [
                      _flagBadge(c.code, c.flag, 44, highlighted: hl),
                      const SizedBox(height: 6),
                      Text(c.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10, fontWeight: hl ? FontWeight.w900 : FontWeight.w700,
                              color: _D.ink)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── PAYS À LA UNE — carte « fiche officielle » en verre dépoli ─────────
  Widget _featuredCountry() {
    final list = orderedCountries();
    final c = list[_featIdx % list.length];
    final th = themeFor(c.code, _profiles);
    final f = factsFor(c, _profiles);
    final profile = _profiles[c.code];
    final img = _all
        .where((i) => i.kind == 'hero' && i.countryCode == c.code)
        .map((i) => i.thumbnailUrl)
        .whereType<String>()
        .where((u) => u.startsWith('http'))
        .toList();
    final t = _tints[c.code.codeUnits.fold<int>(0, (a, b) => a + b) % _tints.length];
    final motto = (th.motto ?? '').isNotEmpty ? th.motto! : 'Capitale : ${c.capital}';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      child: KeyedSubtree(
        key: ValueKey(c.code),
        child: _Glass(
          radius: 24, blur: 14, padding: EdgeInsets.zero,
          tint: Colors.white.withOpacity(0.72),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bandeau visuel
              SizedBox(
                height: 132,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (img.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: img.first, fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => ColoredBox(color: t.bg),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [t.bg, Colors.white],
                              begin: Alignment.topLeft, end: Alignment.bottomRight),
                        ),
                        child: Center(child: _seal(size: 52)),
                      ),
                    Positioned(
                      left: 10, top: 10,
                      child: _Glass(
                        radius: 20, blur: 8,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        tint: Colors.white.withOpacity(0.75),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(width: 6, height: 6,
                                decoration: const BoxDecoration(color: _D.gold, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            const Text('PAYS À LA UNE',
                                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2, color: _D.ink)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10, top: 10,
                      child: _Glass(
                        radius: 20, blur: 8,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        tint: Colors.white.withOpacity(0.75),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.autorenew_rounded, size: 11, color: _D.inkSoft),
                            const SizedBox(width: 4),
                            Text('${(_featIdx % list.length) + 1}/${list.length}',
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: _D.ink)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _flagBadge(c.code, c.flag, 44, highlighted: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (profile?.title.isNotEmpty == true) ? profile!.title : c.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900,
                                    color: _D.ink, letterSpacing: -0.3),
                              ),
                              const SizedBox(height: 3),
                              Text(motto,
                                  maxLines: 2, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic,
                                      color: ThixPolicy.textSecondary, height: 1.3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _miniFact(Icons.groups_rounded, 'POPULATION', f.population)),
                        const SizedBox(width: 8),
                        Expanded(child: _miniFact(Icons.account_balance_rounded, 'CAPITALE', f.capital)),
                        const SizedBox(width: 8),
                        Expanded(child: _miniFact(Icons.translate_rounded, 'LANGUES', f.languages)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _primaryBtn('Découvrir ${withArt(c)}', Icons.arrow_forward_rounded,
                              () => _openCountry(c.code)),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: 'Changer de pays',
                          child: _Glass(
                            onTap: _openPicker, radius: 14,
                            padding: const EdgeInsets.all(12),
                            child: const Icon(Icons.swap_horiz_rounded, size: 21, color: _D.ink),
                          ),
                        ),
                      ],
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

  Widget _miniFact(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: _D.goldDeep),
              const SizedBox(width: 4),
              Expanded(
                child: Text(label,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w900,
                        letterSpacing: 0.8, color: ThixPolicy.textMuted)),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _D.ink)),
        ],
      ),
    );
  }

  // ─── EXPLOREZ L'AFRIQUE — petites tuiles propres, vrais icônes ──────────
  Widget _exploreSection() {
    return Column(
      children: [
        _sectionHeader("Explorez l'Afrique",
            overline: 'SERVICES & DÉMARCHES', action: 'Tout voir', onAction: _openAllServices),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 9,
          crossAxisSpacing: 9,
          childAspectRatio: 0.92,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < kAfricaTileKeys.length; i++)
              () {
                final k = kAfricaTileKeys[i];
                final s = serviceByKey(k);
                return _tile(s.tileLabel, _svcIcon(k), i, () => openService(context, s));
              }(),
          ],
        ),
      ],
    );
  }

  String _tileText(String label) {
    final lines = label.split('\n');
    final first = lines.first.replaceAll(RegExp(r'\s*&\s*$'), '').trim();
    if (lines.length > 1 && !lines[1].trimLeft().startsWith('&')) {
      return '$first\n${lines[1].trim()}';
    }
    return first;
  }

  Widget _tile(String label, IconData icon, int i, VoidCallback onTap) {
    final t = _tints[i % _tints.length];
    return _Glass(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      radius: 16,
      padding: const EdgeInsets.fromLTRB(5, 8, 5, 7),
      tint: Colors.white.withOpacity(0.74),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _iconChip(icon, size: 32, bg: t.bg, fg: t.fg, iconSize: 17),
          const SizedBox(height: 5),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _tileText(label),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800,
                    color: _D.ink, height: 1.15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconChip(IconData icon,
      {double size = 36, Color? bg, Color? fg, double iconSize = 18}) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: bg ?? _D.gold.withOpacity(0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: iconSize, color: fg ?? _D.goldDeep),
    );
  }

  // ─── AFCON 2027 — bandeau officiel + lignes de terrain ──────────────────
  Widget _afconBanner() {
    return _Glass(
      onTap: _openAfcon, radius: 20, padding: EdgeInsets.zero,
      child: SizedBox(
        height: 96,
        child: CustomPaint(
          painter: const _PitchPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 66, 12),
            child: Row(
              children: [
                _seal(size: 46, icon: Icons.sports_soccer_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('CAF • ÉDITION 2027',
                          style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900,
                              letterSpacing: 1.5, color: _D.goldDeep)),
                      const SizedBox(height: 3),
                      const Text("Coupe d'Afrique des Nations",
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _D.ink)),
                      const SizedBox(height: 2),
                      const Text('Le continent vibre au rythme du ballon rond.',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: ThixPolicy.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, size: 20, color: _D.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── KIT DU VOYAGEUR ────────────────────────────────────────────────────
  Widget _travelTools() {
    const keys = ['itineraire', 'checklist', 'sos', 'traducteur', 'quiz'];
    return Column(
      children: [
        _sectionHeader('Le kit du voyageur',
            overline: 'PRÉPARATIFS', action: 'Tous les services', onAction: _openAllServices),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: keys.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final k = keys[i];
              final s = serviceByKey(k);
              final t = _tints[i % _tints.length];
              return _Glass(
                onTap: () => openService(context, s),
                radius: 18,
                padding: const EdgeInsets.all(12),
                tint: Colors.white.withOpacity(0.74),
                child: SizedBox(
                  width: 128,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _iconChip(_svcIcon(k), size: 30, bg: t.bg, fg: t.fg, iconSize: 16),
                      const Spacer(),
                      Text(s.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _D.ink, fontWeight: FontWeight.w900,
                              fontSize: 12, height: 1.15)),
                      const SizedBox(height: 2),
                      Text(_svcCaptions[k] ?? 'Service THIX',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.microStyle),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── LE CONTINENT EN CHIFFRES (ticker + stats animées) ──────────────────
  Widget _statsStrip() {
    final texts = <String>[
      ..._itemsBy('moment').map((m) => m.title),
      "Journée de l'Afrique • 25 mai",
      '54 pays • 1 continent',
      'ZLECAf',
      'Agenda 2063',
    ];
    return Column(
      children: [
        _sectionHeader('Le continent en chiffres', overline: 'REPÈRES'),
        const SizedBox(height: 12),
        _Glass(
          radius: 20, blur: 10, padding: EdgeInsets.zero,
          child: Column(
            children: [
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: _D.hairline)),
                ),
                child: _ticker(texts),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                child: Row(
                  children: [
                    Expanded(child: _stat(54, 0, '', 'PAYS')),
                    _vDivider(),
                    Expanded(child: _stat(5, 0, '', 'RÉGIONS')),
                    _vDivider(),
                    Expanded(child: _stat(1.5, 1, ' Md', 'HABITANTS')),
                    _vDivider(),
                    Expanded(child: _stat(30.3, 1, ' M km²', 'SUPERFICIE')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _vDivider() => Container(width: 1, height: 34, color: _D.hairline);

  Widget _stat(double value, int decimals, String suffix, String label) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => Text(
            '${v.toStringAsFixed(decimals)}$suffix',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: _D.ink),
          ),
        ),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900,
                letterSpacing: 1.1, color: ThixPolicy.textMuted)),
      ],
    );
  }

  Widget _ticker(List<String> texts) {
    const base = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _D.inkSoft);
    final children = <InlineSpan>[];
    for (final t in texts) {
      children.add(TextSpan(text: t));
      children.add(const TextSpan(
          text: '   •   ',
          style: TextStyle(color: _D.goldDeep, fontWeight: FontWeight.w900)));
    }
    final span = TextSpan(style: base, children: children);
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr)..layout();
    final w = tp.width;
    tp.dispose();

    return ClipRect(
      child: LayoutBuilder(
        builder: (_, constraints) {
          final copies = (constraints.maxWidth / w).ceil() + 1;
          return AnimatedBuilder(
            animation: _bgCtrl,
            builder: (_, __) => OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: double.infinity,
              child: Transform.translate(
                offset: Offset(-w * _bgCtrl.value, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [for (var i = 0; i < copies; i++) Text.rich(span, maxLines: 1)],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── SECTIONS MULTIMÉDIA — cartes claires, légende en verre ─────────────
  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return Column(
      children: [
        _sectionHeader(title,
            overline: _kindOverlines[kind], onAdd: () => _openAdmin(kind: kind)),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _empty(kind, 'Aucun contenu. Utilisez + pour en ajouter.')
        else
          SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _mediaCard(items[i], i),
            ),
          ),
      ],
    );
  }

  Widget _mediaCard(AfricaItem m, int index) {
    final img = m.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    final c = countryByCode(m.countryCode);
    final t = _tints[index % _tints.length];
    final meta = _kindIcons[m.kind] ?? Icons.article_rounded;

    return _Glass(
      onTap: () => _showDetail(m),
      radius: 18, padding: EdgeInsets.zero,
      tint: Colors.white.withOpacity(0.8),
      child: SizedBox(
        width: 208,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (has)
              CachedNetworkImage(
                imageUrl: img!, fit: BoxFit.cover,
                errorWidget: (_, __, ___) => ColoredBox(color: t.bg),
              )
            else
              ColoredBox(
                color: t.bg,
                child: Center(child: Icon(meta, size: 40, color: t.fg.withOpacity(0.35))),
              ),
            if (m.hasVideo)
              Center(
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _D.ink.withOpacity(0.55),
                    border: Border.all(color: _D.gold.withOpacity(0.85), width: 1.5),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                ),
              ),
            if (c != null)
              Positioned(right: 8, top: 8, child: _flagBadge(c.code, c.flag, 20)),
            // Légende « verre clair »
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                color: Colors.white.withOpacity(0.92),
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (m.tag != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _D.gold.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(m.tag!.toUpperCase(),
                            style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w900,
                                letterSpacing: 0.8, color: _D.goldDeep)),
                      ),
                    if (m.tag != null) const SizedBox(height: 4),
                    Text(m.title,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _D.ink, fontSize: 12.5,
                            fontWeight: FontWeight.w900, height: 1.15)),
                    if (m.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(m.subtitle!,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: ThixPolicy.textSecondary, fontSize: 10)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FIGURES EMBLÉMATIQUES ──────────────────────────────────────────────
  Widget _figuresSection(List<AfricaItem> figures) {
    return Column(
      children: [
        _sectionHeader('Figures emblématiques',
            overline: 'MÉMOIRE', onAdd: () => _openAdmin(kind: 'figure')),
        const SizedBox(height: 12),
        if (figures.isEmpty)
          _empty('figure', 'Aucune figure. Utilisez + pour en ajouter.')
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: figures.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final f = figures[i];
                final c = countryByCode(f.countryCode);
                return InkWell(
                  onTap: () => _showDetail(f),
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 92,
                    child: Column(
                      children: [
                        _figureAvatar(f),
                        const SizedBox(height: 7),
                        Text(f.title,
                            maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800,
                                color: _D.ink, height: 1.2)),
                        const SizedBox(height: 2),
                        Text('${c?.flag ?? '🌍'} ${f.subtitle ?? ''}',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: ThixPolicy.microStyle),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _figureAvatar(AfricaItem f) {
    final url = f.imageUrl;
    final has = (url ?? '').startsWith('http');
    final initials = Container(
      color: _D.ink.withOpacity(0.06),
      alignment: Alignment.center,
      child: Text(
        f.title.isNotEmpty ? f.title[0].toUpperCase() : '?',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _D.inkSoft),
      ),
    );
    return Container(
      width: 62, height: 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: _D.gold.withOpacity(0.5), width: 1.2),
        boxShadow: _D.tileShadow,
      ),
      child: ClipOval(
        child: SizedBox(
          width: 54, height: 54,
          child: has
              ? CachedNetworkImage(
                  imageUrl: url!, fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => initials,
                )
              : initials,
        ),
      ),
    );
  }

  // ─── ÉTAT VIDE / FOOTER ─────────────────────────────────────────────────
  Widget _empty(String kind, String msg) {
    return _Glass(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _iconChip(_kindIcons[kind] ?? Icons.inbox_rounded,
              size: 34, bg: _D.ink.withOpacity(0.05), fg: ThixPolicy.textMuted, iconSize: 17),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg,
                style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary)),
          ),
          if (_isAdmin)
            TextButton(
              onPressed: () => _openAdmin(kind: kind),
              child: const Text('Publier',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _D.royal)),
            ),
        ],
      ),
    );
  }

  Widget _footer() {
    return Column(
      children: [
        const _PanAfricanRibbon(),
        const SizedBox(height: 12),
        const Text('AFRIQUE DÉCOUVERTE',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900,
                letterSpacing: 2.2, color: _D.ink)),
        const SizedBox(height: 4),
        const Text('THIX HUB — 54 États, un continent, un patrimoine.',
            textAlign: TextAlign.center, style: ThixPolicy.microStyle),
        const SizedBox(height: 3),
        Text('Union africaine • ZLECAf • Agenda 2063',
            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                letterSpacing: 0.6, color: _D.goldDeep)),
      ],
    );
  }
}

// ============================================================================
// BRIQUES GRAPHIQUES
// ============================================================================

/// Carte en verre dépoli lumineux. `blur > 0` = vrai BackdropFilter,
/// `blur == 0` = verre translucide léger (perf).
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 20,
    this.blur = 0,
    this.tint,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, borderRadius: r, child: content),
      );
    }
    Widget box = Container(
      decoration: BoxDecoration(
        color: tint ?? Colors.white.withOpacity(0.68),
        borderRadius: r,
        border: Border.all(color: Colors.white.withOpacity(0.9), width: 1),
      ),
      child: content,
    );
    if (blur > 0) {
      box = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: box,
      );
    }
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: _D.softShadow),
      child: ClipRRect(borderRadius: r, child: box),
    );
  }
}

/// Ruban panafricain — signature institutionnelle.
class _PanAfricanRibbon extends StatelessWidget {
  const _PanAfricanRibbon();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 3,
      child: Row(
        children: [
          Expanded(child: ColoredBox(color: _D.green)),
          Expanded(child: ColoredBox(color: _D.gold)),
          Expanded(child: ColoredBox(color: _D.red)),
        ],
      ),
    );
  }
}

/// Auras douces derrière le hero (révèlent le flou du verre).
class _AuraPainter extends CustomPainter {
  const _AuraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset c, double r, Color col) {
      final paint = Paint()
        ..shader = RadialGradient(colors: [col, col.withOpacity(0)])
            .createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    blob(Offset(size.width * 0.85, 90), 190, _D.gold.withOpacity(0.16));
    blob(Offset(size.width * 0.08, 240), 170, _D.royal.withOpacity(0.10));
    blob(Offset(size.width * 0.90, 430), 150, _D.green.withOpacity(0.08));
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) => false;
}

/// Texture « papier officiel » : micro-points réguliers.
class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = _D.ink.withOpacity(0.035);
    for (double y = 18; y < size.height; y += 26) {
      for (double x = 18; x < size.width; x += 26) {
        canvas.drawCircle(Offset(x, y), 0.7, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) => false;
}

/// Lignes de terrain de football (bandeau CAN 2027).
class _PitchPainter extends CustomPainter {
  const _PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _D.goldDeep.withOpacity(0.18);
    final c = Offset(size.width - 34, size.height / 2);
    canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, size.height), p);
    canvas.drawCircle(c, 30, p);
    canvas.drawCircle(c, 2.5, p);
    canvas.drawRect(Rect.fromLTWH(size.width - 14, c.dy - 22, 20, 44), p);
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) => false;
}
