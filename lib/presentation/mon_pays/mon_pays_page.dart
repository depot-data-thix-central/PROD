// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE — Portail panafricain (v5)
// • Hero immersif bleu nuit / or, sélecteur drapeaux, carte pays vedette
// • Grille Explorer 4 x 2, panneau verre Population / Capitale / Langues
// • Tous les pays : même squelette complet que la RDC
// • RDC : providers / routes / admin existants conservés
// • Autres pays : contenu publié via l'Espace Admin, zéro mock

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/l10n/app_localizations.dart';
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
import 'africa/africa_core.dart';
import 'africa/africa_widgets.dart';
import 'africa/africa_admin_sheet.dart';

export 'africa/africa_core.dart'
    show isAdminProvider, AfricaItem, africaContentProvider;

// ============================================================================
// TOKENS LOCAUX DU DESIGN (maquette THIX HUB)
// ============================================================================
const _kNavy = Color(0xFF062A5E);
const _kNavy2 = Color(0xFF0A3D91);
const _kGold = Color(0xFFF2B705);
const _kGoldSoft = Color(0xFFFFF3D1);
const _kBg = Color(0xFFF4F7FC);
const _kBorder = Color(0xFFE6ECF5);

// ============================================================================
// WRAPPER (routeur inchangé)
// ============================================================================
class MonPaysPage extends StatelessWidget {
  const MonPaysPage({super.key});

  @override
  Widget build(BuildContext context) => const AfricaDecouvertePage();
}

class _Slide {
  final String tag;
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String? videoUrl;
  final AfricaItem? item;
  const _Slide({
    required this.tag,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.videoUrl,
    this.item,
  });
}

/// Élément normalisé pour les sections par pays (RDC et autres pays).
class _Entry {
  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? tag;
  final VoidCallback? onTap;
  const _Entry({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.tag,
    this.onTap,
  });
}

/// Entrée de la grille Explorer.
class _Category {
  final String title;
  final String kind;
  final IconData icon;
  final Color color;
  const _Category(this.title, this.kind, this.icon, this.color);
}

const _kCategories = <_Category>[
  _Category(
    'Culture &\nTraditions',
    'culture',
    Icons.music_note_rounded,
    Color(0xFFB45309),
  ),
  _Category(
    'Institutions &\nAutorités',
    'authority',
    Icons.account_balance_rounded,
    Color(0xFF0A3D91),
  ),
  _Category(
    'Temps forts &\nÉconomie',
    'moment',
    Icons.trending_up_rounded,
    Color(0xFF047857),
  ),
  _Category(
    'Tourisme &\nDestinations',
    'wonder',
    Icons.landscape_rounded,
    Color(0xFFC2410C),
  ),
  _Category(
    'Actualités\nNationales',
    'news',
    Icons.newspaper_rounded,
    Color(0xFF334155),
  ),
  _Category(
    'Éducation &\nLangues',
    'language',
    Icons.school_rounded,
    Color(0xFF6D28D9),
  ),
  _Category(
    'Carte &\nProvinces',
    'province',
    Icons.map_rounded,
    Color(0xFF0E7490),
  ),
  _Category(
    'Vidéos &\nReportages',
    'video',
    Icons.play_circle_fill_rounded,
    Color(0xFF1D4ED8),
  ),
];

class AfricaDecouvertePage extends ConsumerStatefulWidget {
  const AfricaDecouvertePage({super.key});

  @override
  ConsumerState<AfricaDecouvertePage> createState() =>
      _AfricaDecouvertePageState();
}

class _AfricaDecouvertePageState
    extends ConsumerState<AfricaDecouvertePage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final PageController _heroCtrl =
      PageController(viewportFraction: 0.94);
  final ScrollController _scrollCtrl = ScrollController();
  final ScrollController _selectorCtrl = ScrollController();
  late final AnimationController _bgCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  )..repeat();

  Timer? _carouselTimer;
  int _currentHero = 0;
  bool _isBackgrounded = false;
  int _slideCount = 0;

  /// null = accueil Afrique, sinon code du pays ouvert.
  String? _country;

  /// Pays vedette affiché sur l'accueil Afrique.
  String _featured = kDrcCode;
  String _region = 'Tous';
  bool _showAllCountries = false;

  // Calculés à chaque build
  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  List<HeroBanner> _banners = const [];
  Map<String, AfricaItem> _profiles = {};
  CountryTheme _t = kPanTheme;

  String get _effectiveCode => _country ?? _featured;
  Country? get _effectiveCountry => countryByCode(_effectiveCode);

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
    _selectorCtrl.dispose();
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
    _carouselTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) {
        if (_heroCtrl.hasClients &&
            !_isBackgrounded &&
            mounted &&
            _slideCount > 1) {
          _currentHero = (_currentHero + 1) % _slideCount;
          _heroCtrl.animateToPage(
            _currentHero,
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeInOutCubic,
          );
        }
      },
    );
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
        content: Text(
          message,
          style: ThixPolicy.bodySmallStyle
              .copyWith(color: ThixPolicy.onBrand),
        ),
        backgroundColor:
            error ? ThixPolicy.danger : ThixPolicy.inkDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        ),
      ),
    );
  }

  void _showComingSoon() {
    HapticFeedback.lightImpact();
    _showSnack(
      AppLocalizations.of(context).t('common_coming_soon'),
    );
  }

  void _resetHeroAndScroll() {
    _currentHero = 0;
    if (_heroCtrl.hasClients) _heroCtrl.jumpToPage(0);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _scrollSelectorTo(String code) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_selectorCtrl.hasClients) return;
      final index = kCountries.indexWhere((c) => c.code == code);
      if (index < 0) return;
      final target = (index * 72.0).clamp(
        0.0,
        _selectorCtrl.position.maxScrollExtent,
      );
      _selectorCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _selectCountry(String? code) {
    HapticFeedback.selectionClick();
    setState(() {
      _country = code;
      if (code != null) _featured = code;
    });
    _resetHeroAndScroll();
    _scrollSelectorTo(_effectiveCode);
  }

  void _selectFeatured(String code) {
    HapticFeedback.selectionClick();
    if (_country != null) {
      _selectCountry(code);
      return;
    }
    setState(() => _featured = code);
    _currentHero = 0;
    if (_heroCtrl.hasClients) _heroCtrl.jumpToPage(0);
    _scrollSelectorTo(code);
  }

  Future<void> _openCountryPicker() async {
    HapticFeedback.lightImpact();
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CountryPickerSheet(selected: _country),
    );
    if (res == null) return;
    _selectCountry(res.isEmpty ? null : res);
  }

  Future<void> _openAdmin({
    String kind = 'hero',
    String? country,
  }) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminSheet(
        initialKind: kind,
        initialCountry: country ?? _country,
      ),
    );
  }

  void _showItemDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    final th = themeFor(item.countryCode ?? _country, _profiles);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(
        item: item,
        theme: th,
        onOpenCountry: _selectCountry,
      ),
    );
  }

  void _showAllSheet(String title, List<_Entry> list) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color: ThixPolicy.card,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(24)),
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
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: ThixPolicy.titleStyle
                      .copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: ctrl,
                  padding:
                      const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return ListTile(
                      leading: _avatar(e.imageUrl, e.title, 22),
                      title: Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: e.subtitle != null
                          ? Text(
                              e.subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        e.onTap?.call();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Sélection de contenu ───────────────────────────────────────────────
  List<AfricaItem> _itemsBy(String kind) => _all.where((i) {
        if (i.kind != kind) return false;
        return _country == null
            ? true
            : i.countryCode == _country;
      }).toList();

  List<AfricaItem> _itemsForCountry(String kind, String code) =>
      _all
          .where((i) => i.kind == kind && i.countryCode == code)
          .toList();

  _Entry _entryOf(AfricaItem i) => _Entry(
        id: i.id,
        title: i.title,
        subtitle: i.subtitle,
        imageUrl: i.thumbnailUrl,
        tag: i.tag ??
            (i.kind == 'news' && i.createdAt != null
                ? DateFormat('dd MMM yyyy', 'fr_FR')
                    .format(i.createdAt!)
                    .toUpperCase()
                : null),
        onTap: () => _showItemDetail(i),
      );

  List<_Entry> _entries(String kind) =>
      _itemsBy(kind).map(_entryOf).toList();

  List<_Entry> _entriesFor(String kind, String code) =>
      _itemsForCountry(kind, code).map(_entryOf).toList();

  List<_Slide> _heroSlidesFor(String? code) {
    final slides = <_Slide>[];
    for (final i in _all.where((i) =>
        i.kind == 'hero' &&
        (code == null
            ? (i.countryCode == null || i.countryCode!.isEmpty)
            : i.countryCode == code))) {
      slides.add(_Slide(
        tag: i.tag ??
            (countryByCode(code)?.region ?? 'AFRIQUE'),
        title: i.title,
        subtitle: i.subtitle ?? '',
        imageUrl: i.thumbnailUrl,
        videoUrl: i.videoUrl,
        item: i,
      ));
    }
    if (code == kDrcCode) {
      for (final b in _banners) {
        slides.add(_Slide(
          tag: b.tag ?? 'RDC',
          title: b.title ?? '',
          subtitle: b.subtitle ?? '',
          imageUrl: b.imageUrl,
        ));
      }
    }
    return slides;
  }

  bool _show(List<dynamic> l) => l.isNotEmpty || _isAdmin;

  List<Color> _gradFor(AfricaItem i, int idx) {
    if (i.countryCode != null) {
      return themeFor(i.countryCode, _profiles).gradient;
    }
    return Af.palettes[idx % Af.palettes.length];
  }

  String? _meta(AfricaItem? item, String key) {
    final v = item?.metadata[key]?.toString().trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ??
        const <AfricaItem>[];
    _banners = ref.watch(heroBannersProvider).valueOrNull ??
        const <HeroBanner>[];
    _profiles = {};
    for (final i in _all) {
      if (i.kind == 'profile' && i.countryCode != null) {
        _profiles.putIfAbsent(i.countryCode!, () => i);
      }
    }
    final country = countryByCode(_country);
    final effective = _effectiveCountry;
    _t = themeFor(_effectiveCode, _profiles);
    final isDrc = _country == kDrcCode;

    final slides = _heroSlidesFor(_effectiveCode);
    final topSlides =
        country == null ? _heroSlidesFor(null) : slides;
    final topImage = topSlides.isNotEmpty
        ? topSlides.first.imageUrl
        : (slides.isNotEmpty ? slides.first.imageUrl : null);
    if (_slideCount != slides.length) {
      _slideCount = slides.length;
      if (_currentHero >= _slideCount) _currentHero = 0;
    }

    final moments = _itemsBy('moment');
    final videos = _itemsBy('video');
    final wonders = _itemsBy('wonder');
    final cultures = _itemsBy('culture');
    final languages = _itemsBy('language');
    final peoples = _itemsBy('people');
    final figures = _itemsBy('figure');

    final authorities = _entries('authority');
    final news = _entries('news');
    final provinces = _entries('province');
    final citizens = _entries('citizen');
    final historical = _entries('historical');

    final sections = <Widget>[
      if (effective != null) _featuredSection(effective, slides),
      if (effective != null) _exploreGrid(effective),
      if (country == null) ...[
        _buildStatsStrip(),
        if (moments.isNotEmpty) _momentBanner(moments),
        _buildMosaic(),
      ] else ...[
        _buildCountryProfile(country),
        // Même squelette complet pour les 54 pays, comme la RDC.
        if (isDrc)
          _drcAuthorities()
        else
          _authoritiesSection(authorities),
        if (isDrc) _drcNews() else _newsSection(news),
        if (isDrc)
          _drcProvinces()
        else
          _provincesSection(provinces),
        if (isDrc)
          _drcCitizens()
        else
          _citizensSection(citizens),
      ],
      if (_show(moments))
        _hSection(
          kind: 'moment',
          title: country == null
              ? 'Ce qui marque le temps'
              : 'Temps forts',
          subtitle: country == null
              ? "Les grands rendez-vous qui font l'Afrique d'aujourd'hui."
              : 'Les moments forts de ${country.name}.',
          items: moments,
          height: 160,
          builder: (i, idx) => _mediaCard(i, idx),
        ),
      if (_show(videos))
        _hSection(
          kind: 'video',
          title: 'Vidéos & Documentaires',
          subtitle: 'Reportages, interviews et documentaires.',
          items: videos,
          height: 175,
          builder: (i, idx) => _videoCard(i, idx),
        ),
      if (_show(wonders))
        _hSection(
          kind: 'wonder',
          title: country == null
              ? 'Merveilles d’Afrique'
              : 'Merveilles',
          subtitle:
              'Sites naturels, monuments et paysages légendaires.',
          items: wonders,
          height: 180,
          builder: (i, idx) => _wonderCard(i, idx),
        ),
      if (_show(cultures))
        _hSection(
          kind: 'culture',
          title: 'Cultures & Traditions',
          subtitle:
              'Arts, musique, danse, tissus et patrimoine vivant.',
          items: cultures,
          height: 148,
          builder: (i, idx) => _cultureCard(i, idx),
        ),
      if (_show(languages))
        _hSection(
          kind: 'language',
          title: country == null
              ? 'Langues d’Afrique'
              : 'Langues',
          subtitle:
              'Familles linguistiques, langues majeures et expressions.',
          items: languages,
          height: 112,
          builder: (i, idx) => _languageCard(i, idx),
        ),
      if (_show(peoples))
        _hSection(
          kind: 'people',
          title: 'Peuples & Communautés',
          subtitle: 'La mosaïque humaine du continent.',
          items: peoples,
          height: 108,
          builder: (i, idx) => _peopleCard(i),
        ),
      if (_show(figures))
        _hSection(
          kind: 'figure',
          title: 'Figures emblématiques',
          subtitle:
              'Celles et ceux qui ont marqué l’histoire et inspirent le continent.',
          items: figures,
          height: 150,
          builder: (i, idx) => _figureCard(i),
        ),
      if (country != null) ...[
        if (isDrc)
          _drcHistorical()
        else
          _historicalSection(historical),
        if (isDrc) _buildAlertsRow(),
      ],
    ];

    return Scaffold(
      backgroundColor: _kBg,
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openAdmin(
                kind: 'hero',
                country: _country,
              ),
              backgroundColor: _kNavy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Publier',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          : null,
      body: CustomScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _immersiveHeader(country, topImage),
          ),
          SliverToBoxAdapter(
            child: KeyedSubtree(
              key: ValueKey(_country ?? 'africa-$_featured'),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 96),
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    for (var i = 0; i < sections.length; i++) ...[
                      Reveal(index: i, child: sections[i]),
                      const SizedBox(height: 18),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── HEADER IMMERSIF + SÉLECTEUR ────────────────────────────────────────
  Widget _immersiveHeader(Country? country, String? topImage) {
    return SizedBox(
      height: 478,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 372,
            child: _topHero(country, topImage),
          ),
          Positioned(
            top: 336,
            left: 16,
            right: 16,
            child: _selectorCard(),
          ),
        ],
      ),
    );
  }

  Widget _topHero(Country? country, String? imageUrl) {
    final width = MediaQuery.of(context).size.width;
    final img = (imageUrl ?? '').trim();
    final hasImg = img.startsWith('http');
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');
    final parts = country == null
        ? const ['AFRIQUE', 'DÉCOUVERTE']
        : country.name.toUpperCase().split(' ');
    final first = parts.first;
    final rest = parts.length > 1
        ? parts.skip(1).join(' ')
        : 'DÉCOUVERTE';
    final slogan = country == null
        ? 'Explorez l’Afrique.\nDécouvrez ses peuples.\nComprenez ses nations.'
        : ((_t.motto ?? '').isNotEmpty
            ? '« ${_t.motto} »'
            : 'Découvrez ${country.name},\nsa culture et ses opportunités.');

    return ClipRRect(
      borderRadius:
          const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImg)
            CachedNetworkImage(
              imageUrl: img,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) =>
                  const SizedBox.shrink(),
            ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  _kNavy.withOpacity(hasImg ? 0.94 : 1),
                  _kNavy2.withOpacity(hasImg ? 0.72 : 1),
                  _kNavy2.withOpacity(hasImg ? 0.35 : 0.92),
                ],
                stops: const [0, 0.55, 1],
              ),
            ),
          ),
          CustomPaint(
            painter: PatternPainter(
              _bgCtrl,
              Colors.white.withOpacity(0.07),
            ),
          ),
          Positioned(
            right: -34,
            bottom: 34,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: _t.gradient),
                border: Border.all(color: _kGold, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: _kGold.withOpacity(0.35),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: hasEmblem
                  ? Padding(
                      padding: const EdgeInsets.all(34),
                      child: CachedNetworkImage(
                        imageUrl: _t.emblemUrl!,
                        fit: BoxFit.contain,
                      ),
                    )
                  : Text(
                      country?.flag ??
                          _effectiveCountry?.flag ??
                          '🌍',
                      style: const TextStyle(fontSize: 92),
                    ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 52),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _glassIcon(
                        Icons.arrow_back_rounded,
                        onTap: () {
                          if (_country != null) {
                            _selectCountry(null);
                          } else if (Navigator.of(context)
                              .canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            colors: [_kGold, _kNavy2],
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                          ),
                        ),
                        child: const Text(
                          'T',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'THIX HUB',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                              height: 1,
                            ),
                          ),
                          Text(
                            'Votre Hub, Votre Univers',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _glassIcon(
                        Icons.search_rounded,
                        onTap: _openCountryPicker,
                      ),
                      const SizedBox(width: 10),
                      if (_isAdmin)
                        _adminMenu()
                      else
                        _glassIcon(
                          Icons.notifications_none_rounded,
                          onTap: _showComingSoon,
                        ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 54,
                        decoration: BoxDecoration(
                          color: _kGold,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: width > 420 ? 320 : width * 0.64,
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: country == null ? 40 : 34,
                                fontWeight: FontWeight.w900,
                                height: 1,
                                letterSpacing: 0.4,
                              ),
                            ),
                            Text(
                              rest,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _kGold,
                                fontSize: country == null ? 40 : 30,
                                fontWeight: FontWeight.w900,
                                height: 1.02,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    slogan,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => country == null
                        ? _selectCountry(_featured)
                        : _selectCountry(null),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _kGold,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: _kGold.withOpacity(0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.navigation_rounded,
                            size: 17,
                            color: _kNavy,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            country == null
                                ? 'Découvrir l’Afrique'
                                : 'Toute l’Afrique',
                            style: const TextStyle(
                              color: _kNavy,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: _kNavy,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassIcon(IconData icon, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.14),
          border: Border.all(
            color: Colors.white.withOpacity(0.25),
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _adminMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Espace Admin',
      onSelected: (v) {
        if (v == 'africa') {
          _openAdmin(country: _country);
        } else {
          _navigateTo('/mon-pays/admin');
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'africa',
          child: Text('Publier du contenu Africa'),
        ),
        PopupMenuItem(
          value: 'drc',
          child: Text('Espace admin RDC'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Af.red.withOpacity(0.9),
          border: Border.all(color: Colors.white24),
        ),
        child: const Icon(
          Icons.admin_panel_settings_rounded,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }

  Widget _selectorCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(
            color: _kNavy.withOpacity(0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: _kGoldSoft,
                ),
                child: const Icon(
                  Icons.public_rounded,
                  color: _kGold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choisissez un pays',
                      style: TextStyle(
                        color: _kNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'Découvrez un pays, sa culture et ses opportunités',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _openCountryPicker,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF3FB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Voir tous',
                        style: TextStyle(
                          color: _kNavy,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: _kNavy,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 84,
            child: ListView.separated(
              controller: _selectorCtrl,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: kCountries.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: 8),
              itemBuilder: (_, i) =>
                  _flagSelectorItem(kCountries[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flagSelectorItem(Country c) {
    final selected = c.code == _effectiveCode;
    final th = themeFor(c.code, _profiles);
    return InkWell(
      onTap: () => _selectFeatured(c.code),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 58,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: th.gradient),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? _kGold : _kBorder,
                  width: selected ? 3 : 1,
                ),
                color: selected ? _kGoldSoft : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: _kGold.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                c.flag,
                style: const TextStyle(fontSize: 29),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              c.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected
                    ? _kNavy
                    : const Color(0xFF475569),
                fontSize: 10.5,
                fontWeight:
                    selected ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CARTE PAYS VEDETTE ─────────────────────────────────────────────────
  Widget _featuredSection(Country c, List<_Slide> slides) {
    if (slides.isEmpty) {
      return _padded(_featuredCard(c, null, slides.length));
    }
    return SizedBox(
      height: 252,
      child: PageView.builder(
        controller: _heroCtrl,
        itemCount: slides.length,
        onPageChanged: (i) =>
            setState(() => _currentHero = i),
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: _featuredCard(c, slides[i], slides.length),
        ),
      ),
    );
  }

  Widget _featuredCard(
    Country c,
    _Slide? slide,
    int total,
  ) {
    final th = themeFor(c.code, _profiles);
    final profile = _profiles[c.code];
    final img = (slide?.imageUrl ?? '').trim();
    final hasImg = img.startsWith('http');
    final hasVideo = (slide?.videoUrl ?? '').trim().isNotEmpty;
    final title = (slide?.title.isNotEmpty ?? false)
        ? slide!.title
        : c.name;
    final subtitle = (slide?.subtitle.isNotEmpty ?? false)
        ? slide!.subtitle
        : ((_t.motto ?? '').isNotEmpty
            ? _t.motto!
            : 'Terre de traditions et de grandes découvertes');
    final population = _meta(profile, 'population');
    final languagesMeta = _meta(profile, 'languages') ??
        (_itemsForCountry('language', c.code).isNotEmpty
            ? _itemsForCountry('language', c.code).first.title
            : null);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 252,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImg)
              KenBurns(
                child: CachedNetworkImage(
                  imageUrl: img,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: hasImg
                      ? [
                          Colors.black.withOpacity(0.62),
                          Colors.black.withOpacity(0.18),
                          Colors.transparent,
                        ]
                      : th.gradient,
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
            if (!hasImg)
              CustomPaint(
                painter: PatternPainter(
                  _bgCtrl,
                  Colors.white.withOpacity(0.08),
                ),
              ),
            Positioned(
              left: -8,
              top: 14,
              child: Text(
                c.flag,
                style: const TextStyle(fontSize: 64),
              ),
            ),
            Positioned(
              right: 14,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 13,
                      color: _kGold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      c.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (hasVideo)
              const Center(
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: 54,
                ),
              ),
            Positioned(
              left: 16,
              right: 158,
              bottom: 58,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _chip(
                    (slide?.tag ?? 'AFRIQUE ${c.region}')
                        .toUpperCase(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1.02,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 3,
                        height: 30,
                        color: _kGold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.92),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              width: 132,
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.58),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _statRow(
                      Icons.groups_rounded,
                      population != null
                          ? 'Population'
                          : 'Région',
                      population ?? 'Afrique ${c.region}',
                    ),
                    const SizedBox(height: 9),
                    _statRow(
                      Icons.location_city_rounded,
                      'Capitale',
                      c.capital,
                    ),
                    const SizedBox(height: 9),
                    _statRow(
                      Icons.translate_rounded,
                      languagesMeta != null
                          ? 'Langues'
                          : 'Code pays',
                      languagesMeta ?? c.code,
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (slide?.item != null) {
                      _showItemDetail(slide!.item!);
                    } else if (_country == null) {
                      _selectCountry(c.code);
                    }
                  },
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: InkWell(
                onTap: () => _country == null
                    ? _selectCountry(c.code)
                    : _selectCountry(null),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_circle_outline_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _country == null
                            ? 'Découvrir ${c.name}'
                            : 'Toute l’Afrique',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (total > 1)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    total,
                    (i) => AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(right: 4),
                      width: i == _currentHero ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _currentHero
                            ? _kGold
                            : Colors.white.withOpacity(0.65),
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

  Widget _statRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _kGold),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9.5,
                  height: 1.1,
                ),
              ),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(String text) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _kGold,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: _kNavy,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  // ─── GRILLE EXPLORER ────────────────────────────────────────────────────
  Widget _exploreGrid(Country c) {
    return _padded(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: _kGold,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Explorez ${c.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kNavy,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _country == null
                    ? _selectCountry(c.code)
                    : _openCountryPicker(),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Voir plus',
                      style: TextStyle(
                        color: _kNavy2,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: _kNavy2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _kCategories.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.80,
            ),
            itemBuilder: (_, i) =>
                _categoryTile(_kCategories[i], c),
          ),
        ],
      ),
    );
  }

  Widget _categoryTile(_Category cat, Country c) {
    final items = _itemsForCountry(cat.kind, c.code);
    final img = items.isNotEmpty
        ? (items.first.thumbnailUrl ?? '')
        : '';
    final hasImg = img.startsWith('http');
    return InkWell(
      onTap: () => _openCategory(cat, c),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorder),
          boxShadow: [
            BoxShadow(
              color: _kNavy.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(15),
                    ),
                    child: hasImg
                        ? CachedNetworkImage(
                            imageUrl: img,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                _categoryIcon(cat),
                          )
                        : _categoryIcon(cat),
                  ),
                  if (items.isNotEmpty)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _kNavy.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${items.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 5, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      cat.title,
                      maxLines: 2,
                      style: const TextStyle(
                        color: _kNavy,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryIcon(_Category cat) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cat.color.withOpacity(0.16),
            cat.color.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(cat.icon, color: cat.color, size: 34),
    );
  }

  void _openCategory(_Category cat, Country c) {
    HapticFeedback.lightImpact();
    if (c.code == kDrcCode) {
      switch (cat.kind) {
        case 'authority':
          _navigateTo('/mon-pays/authorities');
          return;
        case 'news':
          _navigateTo('/mon-pays/news');
          return;
        case 'province':
          _navigateTo('/mon-pays/provinces');
          return;
      }
    }
    final entries = _entriesFor(cat.kind, c.code);
    if (entries.isEmpty) {
      if (_isAdmin) {
        _openAdmin(kind: cat.kind, country: c.code);
      } else {
        _showSnack(
          'Contenu bientôt disponible pour ${c.name}',
        );
      }
      return;
    }
    _showAllSheet(
      cat.title.replaceAll('\n', ' '),
      entries,
    );
  }

  // ─── BANNIÈRE ÉVÉNEMENT + STATS + MOSAÏQUE ──────────────────────────────
  Widget _momentBanner(List<AfricaItem> moments) {
    final item = moments.firstWhere(
      (i) =>
          (i.tag ?? '').toUpperCase().contains('CAN') ||
          (i.tag ?? '').toUpperCase().contains('AFCON') ||
          i.title.toUpperCase().contains('AFCON'),
      orElse: () => moments.first,
    );
    final img = item.thumbnailUrl ?? '';
    return _padded(
      InkWell(
        onTap: () => _showItemDetail(item),
        borderRadius: BorderRadius.circular(20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 118,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kNavy, _kNavy2],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (img.startsWith('http'))
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 150,
                    child: CachedNetworkImage(
                      imageUrl: img,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _kNavy,
                        _kNavy.withOpacity(0.88),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.58, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _kGold.withOpacity(0.18),
                          border: Border.all(color: _kGold),
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          color: _kGold,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (item.subtitle != null)
                              Text(
                                item.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            const SizedBox(height: 9),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _kGold,
                                borderRadius:
                                    BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Découvrir',
                                    style: TextStyle(
                                      color: _kNavy,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 15,
                                    color: _kNavy,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildStatsStrip() {
    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kNavy, Color(0xFF12301F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Af.red.withOpacity(0.88),
                  ),
                  child: const Ticker(
                    texts: [
                      "Journée de l'Afrique • 25 mai",
                      '54 pays • 1 continent',
                      '5 régions',
                      'ZLECAf',
                      'Agenda 2063',
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: AnimatedStat(
                        value: 54,
                        decimals: 0,
                        suffix: '',
                        label: 'Pays',
                      ),
                    ),
                    Expanded(
                      child: AnimatedStat(
                        value: 5,
                        decimals: 0,
                        suffix: '',
                        label: 'Régions',
                      ),
                    ),
                    Expanded(
                      child: AnimatedStat(
                        value: 1.5,
                        decimals: 1,
                        suffix: ' Md',
                        label: 'Habitants',
                      ),
                    ),
                    Expanded(
                      child: AnimatedStat(
                        value: 30.3,
                        decimals: 1,
                        suffix: ' M km²',
                        label: 'Superficie',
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

  Widget _buildMosaic() {
    final list = kCountries
        .where((c) => _region == 'Tous' || c.region == _region)
        .toList();
    final shown = (_showAllCountries || _region != 'Tous')
        ? list
        : list.take(9).toList();

    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader(
              'Explorer par pays',
              actionText: 'Rechercher',
              onTap: _openCountryPicker,
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Chaque pays a ses couleurs, son emblème, ses autorités et son histoire.',
                style: ThixPolicy.microStyle,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  for (final r in kRegions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _regionChip(r),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: shown.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
              ),
              itemBuilder: (_, i) => _countryTile(shown[i]),
            ),
            if (_region == 'Tous' && list.length > 9) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(
                  () => _showAllCountries = !_showAllCountries,
                ),
                icon: Icon(
                  _showAllCountries
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                ),
                label: Text(
                  _showAllCountries
                      ? 'Réduire'
                      : 'Afficher les ${list.length} pays',
                ),
              ),
            ],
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
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? _kNavy : _kBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: sel ? _kNavy : _kBorder),
        ),
        child: Text(
          r,
          style: ThixPolicy.microStyle.copyWith(
            color: sel ? Colors.white : _kNavy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _countryTile(Country c) {
    final th = themeFor(c.code, _profiles);
    return InkWell(
      onTap: () => _selectCountry(c.code),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: th.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -10,
                bottom: -12,
                child: Opacity(
                  opacity: 0.22,
                  child: Text(
                    c.flag,
                    style: const TextStyle(fontSize: 62),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.flag,
                      style: const TextStyle(fontSize: 26),
                    ),
                    const Spacer(),
                    Text(
                      c.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c.capital,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 9.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: 3,
                      width: 24,
                      decoration: BoxDecoration(
                        color: th.accent,
                        borderRadius: BorderRadius.circular(2),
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

  // ─── PROFIL PAYS ────────────────────────────────────────────────────────
  Widget _buildCountryProfile(Country c) {
    final profile = _profiles[c.code];
    final th = themeFor(c.code, _profiles);
    final hasEmblem = (th.emblemUrl ?? '').startsWith('http');

    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: th.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  hasEmblem
                      ? CachedNetworkImage(
                          imageUrl: th.emblemUrl!,
                          height: 56,
                          width: 56,
                          fit: BoxFit.contain,
                        )
                      : Text(
                          c.flag,
                          style: const TextStyle(fontSize: 52),
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.title.isNotEmpty == true
                              ? profile!.title
                              : c.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_city_rounded,
                              size: 14,
                              color: th.accent,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Capitale : ${c.capital}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white
                                      .withOpacity(0.9),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if ((th.motto ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '« ${th.motto} »',
                  style: TextStyle(
                    color: th.accent,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
              if ((profile?.body ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  profile!.body!,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  _glassChip('Afrique ${c.region}'),
                  const SizedBox(width: 8),
                  _glassChip(c.code),
                  const Spacer(),
                  if (_isAdmin) ...[
                    InkWell(
                      onTap: () => _openAdmin(
                        kind: 'profile',
                        country: c.code,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  InkWell(
                    onTap: () => _selectCountry(null),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _kGold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 14,
                            color: _kNavy,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Toute l’Afrique',
                            style: TextStyle(
                              color: _kNavy,
                              fontSize: 11,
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

  Widget _glassChip(String text) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withOpacity(0.25),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS PAR PAYS (design commun, données RDC ou admin)
  // ═══════════════════════════════════════════════════════════════════════
  Widget _avatar(String? url, String name, double r) {
    final has = (url ?? '').startsWith('http');
    return CircleAvatar(
      radius: r,
      backgroundColor: _kNavy,
      backgroundImage:
          has ? CachedNetworkImageProvider(url!) : null,
      child: has
          ? null
          : Text(
              initialsOf(name),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: r * 0.6,
              ),
            ),
    );
  }

  Widget _authoritiesSection(
    List<_Entry> list, {
    String? firstTag,
    VoidCallback? onAdd,
    VoidCallback? onAction,
  }) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Les Hautes Autorités',
              actionText:
                  list.length > 4 || onAction != null
                      ? 'Annuaire'
                      : null,
              onTap: onAction ??
                  () => _showAllSheet(
                        'Les Hautes Autorités',
                        list,
                      ),
              onAdd: _isAdmin
                  ? (onAdd ??
                      () => _openAdmin(
                            kind: 'authority',
                            country: _country,
                          ))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              _emptyState('Aucune autorité enregistrée')
            else
              _authoritiesBlock(list, firstTag: firstTag),
          ],
        ),
      ),
    );
  }

  Widget _authoritiesBlock(
    List<_Entry> list, {
    String? firstTag,
  }) {
    final first = list.first;
    final others = list.skip(1).take(3).toList();
    return Column(
      children: [
        InkWell(
          onTap: first.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kGold, width: 1.5),
            ),
            child: Row(
              children: [
                ProfileAvatar(
                  imageUrl: first.imageUrl,
                  name: first.title,
                  radius: 32,
                  theme: _t,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _kNavy,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          (firstTag ??
                                  first.tag ??
                                  'HAUTE AUTORITÉ')
                              .toUpperCase(),
                          style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: _kGold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        first.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: _kNavy,
                        ),
                      ),
                      if (first.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          first.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.microStyle,
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _kNavy,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: others
                .map(
                  (e) => Expanded(
                    child: InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _kGold,
                                  width: 1.5,
                                ),
                              ),
                              child:
                                  _avatar(e.imageUrl, e.title, 26),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _kNavy,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              e.subtitle ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: ThixPolicy.microStyle
                                  .copyWith(height: 1.25),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _newsSection(
    List<_Entry> list, {
    VoidCallback? onAdd,
    VoidCallback? onAction,
  }) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'À la Une',
              actionText: 'Tout lire',
              onTap: onAction ??
                  () => _showAllSheet('À la Une', list),
              onAdd: _isAdmin
                  ? (onAdd ??
                      () => _openAdmin(
                            kind: 'news',
                            country: _country,
                          ))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              _emptyState('Aucune actualité disponible')
            else
              SizedBox(
                height: 165,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                  itemBuilder: (_, i) => _newsCard(list[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _newsCard(_Entry e) {
    final has = (e.imageUrl ?? '').isNotEmpty;
    return InkWell(
      onTap: e.onTap,
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(13),
              ),
              child: has
                  ? CachedNetworkImage(
                      imageUrl: e.imageUrl!,
                      height: 85,
                      width: 150,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        height: 85,
                        width: 150,
                        color: _kBg,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) =>
                          _newsPlaceholder(),
                    )
                  : _newsPlaceholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((e.tag ?? '').isNotEmpty)
                    Text(
                      e.tag!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        color: _kNavy2,
                        letterSpacing: 0.5,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    e.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kNavy,
                      fontSize: 12,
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
    );
  }

  Widget _newsPlaceholder() => Container(
        height: 85,
        width: 150,
        color: _kBg,
        child: const Icon(
          Icons.newspaper_rounded,
          color: Color(0xFF94A3B8),
          size: 28,
        ),
      );

  Widget _provincesSection(
    List<_Entry> list, {
    VoidCallback? onAdd,
    VoidCallback? onAction,
  }) {
    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader(
              'Découpage Territorial',
              actionText: 'Carte',
              onTap: onAction ??
                  () => _showAllSheet(
                        'Découpage Territorial',
                        list,
                      ),
              onAdd: _isAdmin
                  ? (onAdd ??
                      () => _openAdmin(
                            kind: 'province',
                            country: _country,
                          ))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              _emptyState('Aucune province disponible')
            else
              SizedBox(
                height: 74,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                  itemBuilder: (_, i) => _provinceCard(list[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _provinceCard(_Entry e) {
    final has = (e.imageUrl ?? '').isNotEmpty;
    final code = (e.tag ?? e.title).trim();
    return InkWell(
      onTap: e.onTap,
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kBg,
                border: Border.all(color: _kGold),
                image: has
                    ? DecorationImage(
                        image: CachedNetworkImageProvider(
                          e.imageUrl!,
                        ),
                        fit: BoxFit.contain,
                      )
                    : null,
              ),
              child: has
                  ? null
                  : Center(
                      child: Text(
                        code.isEmpty
                            ? '?'
                            : (code.length >= 2
                                ? code
                                    .substring(0, 2)
                                    .toUpperCase()
                                : code.toUpperCase()),
                        style: const TextStyle(
                          color: _kNavy,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kNavy,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.subtitle ?? '',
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
    );
  }

  Widget _citizensSection(
    List<_Entry> list, {
    String? title,
    String? action,
    VoidCallback? onAdd,
    VoidCallback? onAction,
  }) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              title ?? 'Fierté de la Nation',
              actionText: action ?? 'Tous les profils',
              onTap: onAction ??
                  () => _showAllSheet(
                        title ?? 'Fierté de la Nation',
                        list,
                      ),
              onAdd: _isAdmin
                  ? (onAdd ??
                      () => _openAdmin(
                            kind: 'citizen',
                            country: _country,
                          ))
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              'Ils bâtissent leur pays au quotidien par leur excellence.',
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              _emptyState('Aucun profil pour le moment')
            else
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        e.onTap?.call();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 74,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _kGold,
                                  width: 2,
                                ),
                              ),
                              child:
                                  _avatar(e.imageUrl, e.title, 27),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _kNavy,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              e.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 8,
                                color: _kNavy2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _historicalSection(List<_Entry> list) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Figures historiques',
              actionText: 'Explorer',
              onTap: () =>
                  _showAllSheet('Figures historiques', list),
              onAdd: _isAdmin
                  ? () => _openAdmin(
                        kind: 'historical',
                        country: _country,
                      )
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              "Ceux qui ont façonné l'histoire de la nation.",
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              _emptyState('Aucune figure historique')
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 110,
                        child: Column(
                          children: [
                            ProfileAvatar(
                              imageUrl: e.imageUrl,
                              name: e.title,
                              radius: 40,
                              theme: _t,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              e.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _kNavy,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              e.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _kNavy2,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // RDC : données existantes, design commun
  // ═══════════════════════════════════════════════════════════════════════
  Widget _drcAuthorities() {
    final async = ref.watch(topAuthoritiesProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(190))),
      error: (_, __) => _padded(
        _card(
          child: _errorState(
            'Erreur de chargement',
            () => ref.invalidate(topAuthoritiesProvider),
          ),
        ),
      ),
      data: (authorities) {
        int prio(String? title) {
          final t = (title ?? '').toLowerCase();
          if (t.contains('république') ||
              t.contains('republique')) {
            return 1;
          }
          if (t.contains('premier') ||
              t.contains('première')) {
            return 2;
          }
          if (t.contains('sénat') || t.contains('senat')) {
            return 3;
          }
          if (t.contains('assemblée') ||
              t.contains('assemblee')) {
            return 4;
          }
          return 99;
        }

        final sorted = [...authorities]
          ..sort(
            (a, b) => prio(a.title).compareTo(prio(b.title)),
          );
        final entries = sorted
            .map(
              (a) => _Entry(
                id: '${a.id}',
                title: '${a.name}',
                subtitle:
                    a.title == null ? null : '${a.title}',
                imageUrl: a.imageUrl,
                onTap: () =>
                    _navigateTo('/mon-pays/authorities/${a.id}'),
              ),
            )
            .toList();
        return _authoritiesSection(
          entries,
          firstTag: 'PRÉSIDENT DE LA RÉPUBLIQUE',
          onAction: () => _navigateTo('/mon-pays/authorities'),
          onAdd: () =>
              _navigateTo('/mon-pays/admin/authorities'),
        );
      },
    );
  }

  Widget _drcNews() {
    final async = ref.watch(newsProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(165))),
      error: (e, _) => _padded(
        _card(
          child: _errorState(
            'Erreur de chargement des actualités',
            () => ref.invalidate(newsProvider),
          ),
        ),
      ),
      data: (articles) {
        final entries = articles
            .map(
              (a) => _Entry(
                id: '${a.id}',
                title: '${a.title}',
                imageUrl: a.coverImageUrl,
                tag: a.publishedAt != null
                    ? DateFormat('dd MMM yyyy', 'fr_FR')
                        .format(a.publishedAt!)
                    : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        NewsDetailPage(article: a),
                  ),
                ),
              ),
            )
            .toList();
        return _newsSection(
          entries,
          onAction: () => _navigateTo('/mon-pays/news'),
          onAdd: () => _navigateTo('/mon-pays/admin/articles'),
        );
      },
    );
  }

  Widget _drcProvinces() {
    final async = ref.watch(provincesProvider(null));
    return async.when(
      loading: () => _padded(_card(child: _skeleton(74))),
      error: (e, st) => _padded(
        _card(
          child: _errorState(
            _isAdmin
                ? 'Provinces : ${e.runtimeType} : $e'
                : 'Erreur de chargement',
            () => ref.invalidate(provincesProvider),
          ),
        ),
      ),
      data: (list) {
        final entries = list
            .map(
              (p) => _Entry(
                id: '${p.id}',
                title: '${p.name}',
                subtitle: '${p.capital}',
                tag: '${p.code}',
                imageUrl: p.coatOfArmsUrl,
                onTap: () =>
                    _navigateTo('/mon-pays/provinces/${p.id}'),
              ),
            )
            .toList();
        return _provincesSection(
          entries,
          onAction: () => _navigateTo('/mon-pays/provinces'),
          onAdd: () =>
              _navigateTo('/mon-pays/admin/provinces'),
        );
      },
    );
  }

  Widget _drcCitizens() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(citizensProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(104))),
      error: (e, _) => _padded(
        _card(
          child: _errorState(
            l10n.t('mon_pays_citizens_error'),
            () => ref.invalidate(citizensProvider),
          ),
        ),
      ),
      data: (citizens) {
        final entries = citizens
            .map(
              (c) => _Entry(
                id: '${c.id}',
                title: '${c.fullName}',
                subtitle: '${c.domain}',
                imageUrl: c.photoUrl,
                onTap: () => showCitizenDetailSheet(context, c),
              ),
            )
            .toList();
        return _citizensSection(
          entries,
          title: l10n.t('mon_pays_citizens_title'),
          onAction: () => _navigateTo(MonPaysRoutes.citizens),
          onAdd: () => _navigateTo('/mon-pays/admin'),
        );
      },
    );
  }

  Widget _drcHistorical() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(historicalFiguresProvider);
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              l10n.t('mon_pays_figures_title'),
              actionText: l10n.t('mon_pays_figures_explore'),
              onTap: () =>
                  _navigateTo(MonPaysRoutes.historicalFigures),
              onAdd: _isAdmin
                  ? () => _navigateTo('/mon-pays/admin')
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.t('mon_pays_figures_subtitle'),
              style: ThixPolicy.microStyle,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: async.when(
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 12),
                  itemBuilder: (_, __) => Container(
                    width: 110,
                    decoration: BoxDecoration(
                      color: _kBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                error: (_, __) => Center(
                  child: TextButton.icon(
                    onPressed: () => ref
                        .invalidate(historicalFiguresProvider),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 16,
                    ),
                    label: Text(
                      l10n.t('common_retry'),
                      style: ThixPolicy.captionStyle,
                    ),
                  ),
                ),
                data: (figures) {
                  if (figures.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.t('mon_pays_figures_empty'),
                        style: ThixPolicy.captionStyle,
                      ),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: figures.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 12),
                    itemBuilder: (_, i) =>
                        HistoricalFigureTile(figure: figures[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsRow() {
    Widget alert(Color color, String title, IconData icon) =>
        InkWell(
          onTap: _showComingSoon,
          borderRadius: BorderRadius.circular(20),
          child: _card(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

    return _padded(
      Row(
        children: [
          Expanded(
            child: alert(
              Af.red,
              'Personne\nRecherchée',
              Icons.warning_amber_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: alert(
              _kNavy,
              'Recherche\nCitoyenne',
              Icons.person_search_rounded,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS MULTIMÉDIA
  // ═══════════════════════════════════════════════════════════════════════
  Widget _hSection({
    required String kind,
    required String title,
    required String subtitle,
    required List<AfricaItem> items,
    required double height,
    required Widget Function(AfricaItem item, int index) builder,
  }) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              title,
              onAdd: _isAdmin
                  ? () => _openAdmin(
                        kind: kind,
                        country: _country,
                      )
                  : null,
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: ThixPolicy.microStyle),
            const SizedBox(height: 12),
            if (items.isEmpty)
              _emptyState(
                'Aucun contenu. Utilisez + pour en ajouter.',
              )
            else
              SizedBox(
                height: height,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                  itemBuilder: (_, i) => builder(items[i], i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _flagBadge(AfricaItem m) {
    final c = countryByCode(m.countryCode);
    if (c == null || _country != null) {
      return const SizedBox.shrink();
    }
    return Positioned(
      right: 8,
      top: 8,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          c.flag,
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }

  Widget _mediaCard(AfricaItem m, int index) {
    final g = _gradFor(m, index);
    final th = themeFor(m.countryCode ?? _country, _profiles);
    final img = m.thumbnailUrl;
    final hasImg = (img ?? '').startsWith('http');

    return InkWell(
      onTap: () => _showItemDetail(m),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 225,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: g,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImg)
                CachedNetworkImage(
                  imageUrl: img!,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.05),
                      Colors.black.withOpacity(0.78),
                    ],
                  ),
                ),
              ),
              if (m.hasVideo)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.6),
                      border:
                          Border.all(color: _kGold, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: _kGold,
                      size: 26,
                    ),
                  ),
                ),
              Positioned(
                right: -8,
                top: -8,
                child: Icon(
                  iconForTag(m.tag),
                  size: 76,
                  color: Colors.white.withOpacity(0.12),
                ),
              ),
              _flagBadge(m),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        if (m.tag != null)
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _kGold,
                              borderRadius:
                                  BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.tag!.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                color: _kNavy,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        if (m.allPhotos.length > 1) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius:
                                  BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.photo_library_rounded,
                                  size: 10,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${m.allPhotos.length}',
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                                             ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (m.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        m.subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoCard(AfricaItem v, int index) {
    final thumb = v.thumbnailUrl;
    final has = (thumb ?? '').startsWith('http');
    final g = _gradFor(v, index);
    return InkWell(
      onTap: () => _showItemDetail(v),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 235,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              child: SizedBox(
                height: 110,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    has
                        ? CachedNetworkImage(imageUrl: thumb!, fit: BoxFit.cover)
                        : Container(
                            decoration: BoxDecoration(gradient: LinearGradient(colors: g)),
                            child: const Icon(Icons.movie_rounded, color: Colors.white24, size: 46),
                          ),
                    Container(color: Colors.black26),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Af.red.withOpacity(0.92),
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                      ),
                    ),
                    if (v.tag != null)
                      Positioned(left: 8, top: 8, child: _chip(v.tag!.toUpperCase())),
                    _flagBadge(v),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _kNavy, fontSize: 12, fontWeight: FontWeight.w900, height: 1.2)),
                  if (v.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(v.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wonderCard(AfricaItem w, int index) {
    final img = w.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    final c = countryByCode(w.countryCode);
    final location = w.metadata['location']?.toString() ?? c?.name;
    return InkWell(
      onTap: () => _showItemDetail(w),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 190,
          decoration: BoxDecoration(
            color: _kNavy,
            border: Border.all(color: _kGold.withOpacity(0.4)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (has)
                CachedNetworkImage(imageUrl: img!, fit: BoxFit.cover)
              else
                Container(
                  decoration: BoxDecoration(gradient: LinearGradient(colors: _gradFor(w, index))),
                  child: const Icon(Icons.landscape_rounded, color: Colors.white24, size: 54),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.85)],
                    stops: const [0.35, 1.0],
                  ),
                ),
              ),
              if (w.tag != null)
                Positioned(top: 10, left: 10, child: _chip(w.tag!.toUpperCase())),
              _flagBadge(w),
              Positioned(
                left: 12, right: 12, bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                    if (location != null && location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(children: [
                        const Icon(Icons.location_on_rounded, size: 12, color: _kGold),
                        const SizedBox(width: 3),
                        Expanded(child: Text(location, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _kGold, fontSize: 10.5))),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cultureCard(AfricaItem it, int index) {
    final g = _gradFor(it, index);
    final img = it.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    return InkWell(
      onTap: () => _showItemDetail(it),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _kBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: g[0].withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: g)),
                clipBehavior: Clip.antiAlias,
                child: has
                    ? CachedNetworkImage(imageUrl: img!, fit: BoxFit.cover)
                    : Icon(iconForTag(it.tag), color: Colors.white, size: 20),
              ),
              const Spacer(),
              if (it.tag != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: g[0].withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                  child: Text(it.tag!.toUpperCase(),
                      style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w900, color: g[0])),
                ),
            ]),
            const Spacer(),
            Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _kNavy, fontSize: 12, fontWeight: FontWeight.w900, height: 1.2)),
            if (it.subtitle != null) ...[
              const SizedBox(height: 2),
              Text(it.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
            ],
          ],
        ),
      ),
    );
  }

  Widget _languageCard(AfricaItem l, int index) {
    final g = _gradFor(l, index);
    return InkWell(
      onTap: () => _showItemDetail(l),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: _kBorder)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.translate_rounded, color: g[0], size: 20),
              const SizedBox(width: 6),
              if (l.tag != null)
                Expanded(child: Text(l.tag!.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: g[0]))),
            ]),
            const SizedBox(height: 8),
            Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w900, color: _kNavy, fontSize: 12)),
            const SizedBox(height: 2),
            Text(l.subtitle ?? l.body ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
          ],
        ),
      ),
    );
  }

  Widget _peopleCard(AfricaItem p) {
    final th = themeFor(p.countryCode ?? _country, _profiles);
    return InkWell(
      onTap: () => _showItemDetail(p),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: _kBorder)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w900, color: _kNavy, fontSize: 12)),
            if (p.subtitle != null) ...[
              const SizedBox(height: 2),
              Text(p.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: th.primary, fontWeight: FontWeight.w800, fontSize: 10.5)),
            ],
            const Spacer(),
            Text(p.body ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
          ],
        ),
      ),
    );
  }

  Widget _figureCard(AfricaItem f) {
    final c = countryByCode(f.countryCode);
    final th = themeFor(f.countryCode ?? _country, _profiles);
    return InkWell(
      onTap: () => _showItemDetail(f),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 104,
        child: Column(
          children: [
            ProfileAvatar(imageUrl: f.imageUrl, name: f.title, radius: 36, theme: th),
            const SizedBox(height: 8),
            Text(f.title, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                style: const TextStyle(color: _kNavy, fontSize: 12, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 2),
            Text('${c?.flag ?? '🌍'} ${f.subtitle ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center, style: ThixPolicy.microStyle.copyWith(height: 1.2)),
          ],
        ),
      ),
    );
  }

  // ─── UTILITAIRES ────────────────────────────────────────────────────────
  Widget _padded(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(color: _kNavy.withOpacity(0.05), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionHeader(String title, {String? actionText, VoidCallback? onTap, VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(
          width: 4, height: 18,
          decoration: BoxDecoration(color: _kGold, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _kNavy, fontSize: 16, fontWeight: FontWeight.w900)),
        ),
        if (onAdd != null) ...[
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Af.red.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, size: 16, color: Af.red),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (actionText != null && onTap != null)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFFEEF3FB), borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionText, style: const TextStyle(color: _kNavy, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 9, color: _kNavy),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _skeleton(double height) => Container(
        height: height,
        decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(14)),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: _kNavy2)),
      );

  Widget _errorState(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: ThixPolicy.danger.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: ThixPolicy.danger, size: 34),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, maxLines: 8, overflow: TextOverflow.ellipsis,
              style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger)),
          const SizedBox(height: 10),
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
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: _kBg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded, color: Color(0xFF94A3B8), size: 34),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: ThixPolicy.captionStyle),
        ],
      ),
    );
  }
}
