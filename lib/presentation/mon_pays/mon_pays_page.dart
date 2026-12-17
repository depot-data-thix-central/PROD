// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE — Portail panafricain (v4)
// • Accueil Afrique : hero de marque, mosaïque des 54 pays (couleurs du
//   drapeau), stats animées, contenu publié par l'admin
// • Vue pays : thème, emblème, devise, hero banners, autorités, actualités,
//   provinces, citoyens, figures historiques + temps forts, vidéos, etc.
// • RDC : conserve providers / routes / admin existants
// • Autres pays : même design, contenu publié via l'Espace Admin

import 'dart:async';
import 'dart:ui' show ImageFilter;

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

export 'africa/africa_core.dart' show isAdminProvider, AfricaItem, africaContentProvider;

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

  String? _country;
  String _region = 'Tous';
  bool _showAllCountries = false;

  // Calculés à chaque build
  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};
  CountryTheme _t = kPanTheme;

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
      _scrollCtrl.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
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

  Future<void> _openAdmin({String kind = 'hero'}) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminSheet(initialKind: kind, initialCountry: _country),
    );
  }

  void _showItemDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    final th = themeFor(item.countryCode ?? _country, _profiles);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(item: item, theme: th, onOpenCountry: _selectCountry),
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: ThixPolicy.border, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(title, style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900)),
              ),
              Expanded(
                child: ListView.separated(
                  controller: ctrl,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return ListTile(
                      leading: _avatar(e.imageUrl, e.title, 22),
                      title: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: e.subtitle != null ? Text(e.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis) : null,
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
        return _country == null ? true : i.countryCode == _country;
      }).toList();

  _Entry _entryOf(AfricaItem i) => _Entry(
        id: i.id,
        title: i.title,
        subtitle: i.subtitle,
        imageUrl: i.thumbnailUrl,
        tag: i.tag ??
            (i.kind == 'news' && i.createdAt != null
                ? DateFormat('dd MMM yyyy', 'fr_FR').format(i.createdAt!).toUpperCase()
                : null),
        onTap: () => _showItemDetail(i),
      );

  List<_Entry> _entries(String kind) => _itemsBy(kind).map(_entryOf).toList();

  List<_Slide> _heroSlides() {
    final slides = <_Slide>[];
    final code = _country;

    for (final i in _all.where((i) =>
        i.kind == 'hero' &&
        (code == null ? (i.countryCode == null || i.countryCode!.isEmpty) : i.countryCode == code))) {
      slides.add(_Slide(
        tag: i.tag ?? (countryByCode(code)?.region ?? 'AFRIQUE'),
        title: i.title,
        subtitle: i.subtitle ?? '',
        imageUrl: i.thumbnailUrl,
        videoUrl: i.videoUrl,
        item: i,
      ));
    }

    if (code == kDrcCode) {
      final banners = ref.watch(heroBannersProvider).valueOrNull ?? const <HeroBanner>[];
      for (final b in banners) {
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

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  List<Color> _gradFor(AfricaItem i, int idx) {
    if (i.countryCode != null) return themeFor(i.countryCode, _profiles).gradient;
    return Af.palettes[idx % Af.palettes.length];
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    _profiles = {};
    for (final i in _all) {
      if (i.kind == 'profile' && i.countryCode != null) {
        _profiles.putIfAbsent(i.countryCode!, () => i);
      }
    }
    final country = countryByCode(_country);
    _t = themeFor(_country, _profiles);
    final isDrc = _country == kDrcCode;

    final slides = _heroSlides();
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
      _buildHero(slides, country),
      if (country == null) ...[
        _buildMosaic(),
        _buildStatsStrip(),
      ] else
        _buildCountryProfile(country),
      if (country != null) ...[
        if (isDrc) _drcAuthorities() else if (_show(authorities)) _authoritiesSection(authorities),
        if (isDrc) _drcNews() else if (_show(news)) _newsSection(news),
        if (isDrc) _drcProvinces() else if (_show(provinces)) _provincesSection(provinces),
        if (isDrc) _drcCitizens() else if (_show(citizens)) _citizensSection(citizens),
      ],
      if (_show(moments))
        _hSection(
          kind: 'moment',
          title: country == null ? 'Ce qui marque le temps' : 'Temps forts',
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
          title: country == null ? 'Merveilles d’Afrique' : 'Merveilles',
          subtitle: 'Sites naturels, monuments et paysages légendaires.',
          items: wonders,
          height: 180,
          builder: (i, idx) => _wonderCard(i, idx),
        ),
      if (_show(cultures))
        _hSection(
          kind: 'culture',
          title: 'Cultures & Traditions',
          subtitle: 'Arts, musique, danse, tissus et patrimoine vivant.',
          items: cultures,
          height: 148,
          builder: (i, idx) => _cultureCard(i, idx),
        ),
      if (_show(languages))
        _hSection(
          kind: 'language',
          title: country == null ? 'Langues d’Afrique' : 'Langues',
          subtitle: 'Familles linguistiques, langues majeures et expressions.',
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
          subtitle: 'Celles et ceux qui ont marqué l’histoire et inspirent le continent.',
          items: figures,
          height: 150,
          builder: (i, idx) => _figureCard(i),
        ),
      if (country != null) ...[
        if (isDrc) _drcHistorical() else if (_show(historical)) _historicalSection(historical),
        if (isDrc) _buildAlertsRow(),
      ],
    ];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      extendBodyBehindAppBar: true,
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openAdmin(kind: 'hero'),
              backgroundColor: _t.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Publier', style: TextStyle(fontWeight: FontWeight.w900)),
            )
          : null,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 460,
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_t.primary.withOpacity(0.12), Colors.transparent],
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(painter: PatternPainter(_bgCtrl, _t.primary.withOpacity(0.06))),
                  ),
                ],
              ),
            ),
          ),
          CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildTopBar(country),
              SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: ValueKey(_country ?? 'africa'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Column(
                      children: [
                        const SizedBox(height: ThixPolicy.s10),
                        for (var i = 0; i < sections.length; i++) ...[
                          Reveal(index: i, child: sections[i]),
                          const SizedBox(height: 22),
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
  SliverAppBar _buildTopBar(Country? country) {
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
              color: ThixPolicy.card.withOpacity(0.88),
              border: Border(bottom: BorderSide(color: _t.primary.withOpacity(0.25), width: 1)),
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          country == null
              ? RotationTransition(
                  turns: _bgCtrl,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: _t.gradient),
                    ),
                    child: Icon(Icons.public_rounded, color: _t.accent, size: 18),
                  ),
                )
              : Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: _t.gradient),
                    image: (_t.emblemUrl ?? '').startsWith('http')
                        ? DecorationImage(image: CachedNetworkImageProvider(_t.emblemUrl!), fit: BoxFit.contain)
                        : null,
                  ),
                  child: (_t.emblemUrl ?? '').startsWith('http')
                      ? null
                      : Text(country.flag, style: const TextStyle(fontSize: 18)),
                ),
          const SizedBox(width: ThixPolicy.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'AFRICA DÉCOUVERTE',
                  maxLines: 1,
                  style: ThixPolicy.microStyle.copyWith(
                    color: _t.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                    height: 1.1,
                  ),
                ),
                Text(
                  country != null ? country.name.toUpperCase() : 'UN CONTINENT • 54 NATIONS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.microStyle.copyWith(
                    color: ThixPolicy.inkDeep,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          _countryChip(country),
          if (_isAdmin) ...[
            const SizedBox(width: ThixPolicy.s8),
            _adminMenu(),
          ],
        ],
      ),
    );
  }

  Widget _countryChip(Country? country) {
    return InkWell(
      onTap: _openCountryPicker,
      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(ThixPolicy.rFull),
          border: Border.all(color: _t.primary.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(country?.flag ?? '🌍', style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                country?.name ?? 'Pays',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ThixPolicy.microStyle.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
              ),
            ),
            const Icon(Icons.expand_more_rounded, size: 16, color: ThixPolicy.inkDeep),
          ],
        ),
      ),
    );
  }

  Widget _adminMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Espace Admin',
      onSelected: (v) {
        if (v == 'africa') {
          _openAdmin();
        } else {
          _navigateTo('/mon-pays/admin');
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'africa', child: Text('Publier du contenu Africa')),
        PopupMenuItem(value: 'drc', child: Text('Espace admin RDC')),
      ],
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Af.red.withOpacity(0.1),
          border: Border.all(color: Af.red.withOpacity(0.25)),
        ),
        child: const Icon(Icons.admin_panel_settings_rounded, color: Af.red, size: 18),
      ),
    );
  }

  // ─── HERO ──────────────────────────────────────────────────────────────
  Widget _buildHero(List<_Slide> slides, Country? country) {
    if (slides.isEmpty) {
      return _padded(
        country == null
            ? BrandHero(
                anim: _bgCtrl,
                isAdmin: _isAdmin,
                onSelect: _selectCountry,
                onAdmin: () => _openAdmin(),
              )
            : _countryFallbackHero(country),
      );
    }
    return SizedBox(
      height: 220,
      child: PageView.builder(
        controller: _heroCtrl,
        itemCount: slides.length,
        onPageChanged: (i) => setState(() => _currentHero = i),
        itemBuilder: (_, index) => _heroCard(slides[index], index, slides.length),
      ),
    );
  }

  Widget _countryFallbackHero(Country c) {
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(ThixPolicy.rLg),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _t.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: PatternPainter(_bgCtrl, Colors.white.withOpacity(0.08))),
            Positioned(
              right: -30,
              top: -30,
              child: Transform.rotate(
                angle: 0.6,
                child: Container(width: 230, height: 30, color: _t.accent.withOpacity(0.35)),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 14,
              child: hasEmblem
                  ? CachedNetworkImage(imageUrl: _t.emblemUrl!, height: 90, fit: BoxFit.contain)
                  : Opacity(opacity: 0.9, child: Text(c.flag, style: const TextStyle(fontSize: 78))),
            ),
            Positioned(
              left: 18,
              right: 120,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _chip('AFRIQUE ${c.region.toUpperCase()}'),
                  const SizedBox(height: 8),
                  Text(
                    c.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, height: 1.05),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (_t.motto ?? '').isNotEmpty ? _t.motto! : 'Capitale : ${c.capital}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 12),
                  ),
                  if (_isAdmin) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Publiez une bannière pour ${c.name} avec « Publier ».',
                      style: TextStyle(color: _t.accent, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroCard(_Slide s, int index, int total) {
    final img = (s.imageUrl ?? '').trim();
    final hasImg = img.startsWith('http://') || img.startsWith('https://');
    final hasVideo = (s.videoUrl ?? '').trim().isNotEmpty;
    final c = countryByCode(_country);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Stack(
          fit: StackFit.expand,
          children: [
            hasImg
                ? KenBurns(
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
                  colors: [Colors.transparent, _t.night.withOpacity(0.95)],
                  stops: const [0.28, 1.0],
                ),
              ),
            ),
            if (hasVideo)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withOpacity(0.55),
                    border: Border.all(color: _t.accent, width: 1.5),
                  ),
                  child: Icon(Icons.play_arrow_rounded, color: _t.accent, size: 32),
                ),
              ),
            if (c != null)
              Positioned(right: 18, top: 14, child: Text(c.flag, style: const TextStyle(fontSize: 44))),
            Positioned(
              bottom: ThixPolicy.s16,
              left: ThixPolicy.s16,
              right: ThixPolicy.s16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _chip(s.tag.toUpperCase()),
                      if (hasVideo) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: Af.red, borderRadius: BorderRadius.circular(6)),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.videocam_rounded, size: 10, color: Colors.white),
                              SizedBox(width: 3),
                              Text('VIDÉO',
                                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white)),
                            ],
                          ),
                        ),
                      ],
                    ],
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
                        color: i == _currentHero ? _t.accent : Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            if (s.item != null)
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(onTap: () => _showItemDetail(s.item!)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _heroBackdrop(int index) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _t.gradient,
            ),
          ),
        ),
        CustomPaint(painter: PatternPainter(_bgCtrl, Colors.white.withOpacity(0.08))),
        Positioned(
          right: 16,
          bottom: 30,
          child: Icon(Icons.star_rounded, size: 100, color: _t.accent.withOpacity(0.18)),
        ),
      ],
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: _t.accent, borderRadius: BorderRadius.circular(6)),
      child: Text(
        text,
        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.onAccent, letterSpacing: 0.7),
      ),
    );
  }

  // ─── MOSAÏQUE DES PAYS (accueil) ───────────────────────────────────────
  Widget _buildMosaic() {
    final list = kCountries.where((c) => _region == 'Tous' || c.region == _region).toList();
    final shown = (_showAllCountries || _region != 'Tous') ? list : list.take(9).toList();

    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader('Explorer par pays', actionText: 'Rechercher', onTap: _openCountryPicker),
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
                    Padding(padding: const EdgeInsets.only(right: 8), child: _regionChip(r)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: shown.map(_countryTile).toList(),
            ),
            if (_region == 'Tous' && list.length > 9) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() => _showAllCountries = !_showAllCountries),
                icon: Icon(_showAllCountries ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                label: Text(_showAllCountries ? 'Réduire' : 'Afficher les ${list.length} pays'),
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
      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? _t.primary : ThixPolicy.surfaceSoft,
          borderRadius: BorderRadius.circular(ThixPolicy.rFull),
          border: Border.all(color: sel ? _t.primary : ThixPolicy.border),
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
                child: Opacity(opacity: 0.22, child: Text(c.flag, style: const TextStyle(fontSize: 62))),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.flag, style: const TextStyle(fontSize: 26)),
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
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 9.5),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: 3,
                      width: 24,
                      decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(2)),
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

  Widget _buildStatsStrip() {
    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Af.night, Color(0xFF12301F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Af.red.withOpacity(0.85)),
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
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                child: Row(
                  children: [
                    Expanded(child: AnimatedStat(value: 54, decimals: 0, suffix: '', label: 'Pays')),
                    Expanded(child: AnimatedStat(value: 5, decimals: 0, suffix: '', label: 'Régions')),
                    Expanded(child: AnimatedStat(value: 1.5, decimals: 1, suffix: ' Md', label: 'Habitants')),
                    Expanded(child: AnimatedStat(value: 30.3, decimals: 1, suffix: ' M km²', label: 'Superficie')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── PROFIL PAYS ───────────────────────────────────────────────────────
  Widget _buildCountryProfile(Country c) {
    final profile = _profiles[c.code];
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');

    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _t.gradient,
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
                      ? CachedNetworkImage(imageUrl: _t.emblemUrl!, height: 56, width: 56, fit: BoxFit.contain)
                      : Text(c.flag, style: const TextStyle(fontSize: 52)),
                  const SizedBox(width: ThixPolicy.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.title.isNotEmpty == true ? profile!.title : c.name,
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
                            Icon(Icons.location_city_rounded, size: 14, color: _t.accent),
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
              if ((_t.motto ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '« ${_t.motto} »',
                  style: TextStyle(
                    color: _t.accent,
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
                  style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 12.5, height: 1.4),
                ),
              ],
              const SizedBox(height: ThixPolicy.s12),
              Row(
                children: [
                  _glassChip('Afrique ${c.region}'),
                  const SizedBox(width: 8),
                  _glassChip(c.code),
                  const Spacer(),
                  if (_isAdmin) ...[
                    InkWell(
                      onTap: () => _openAdmin(kind: 'profile'),
                      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  InkWell(
                    onTap: () => _selectCountry(null),
                    borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: _t.accent,
                        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.public_rounded, size: 14, color: _t.onAccent),
                          const SizedBox(width: 5),
                          Text(
                            'Toute l’Afrique',
                            style: ThixPolicy.microStyle.copyWith(color: _t.onAccent, fontWeight: FontWeight.w900),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Text(text, style: ThixPolicy.microStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS PAR PAYS (design commun, données RDC existantes ou admin)
  // ═══════════════════════════════════════════════════════════════════════
  Widget _avatar(String? url, String name, double r) {
    final has = (url ?? '').startsWith('http');
    return CircleAvatar(
      radius: r,
      backgroundColor: _t.primary,
      backgroundImage: has ? CachedNetworkImageProvider(url!) : null,
      child: has
          ? null
          : Text(initialsOf(name),
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: r * 0.6)),
    );
  }

  // ─── Autorités ─────────────────────────────────────────────────────────
  Widget _authoritiesSection(List<_Entry> list, {String? firstTag, VoidCallback? onAdd, VoidCallback? onAction}) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Les Hautes Autorités',
              actionText: list.length > 4 || onAction != null ? 'Annuaire' : null,
              onTap: onAction ?? () => _showAllSheet('Les Hautes Autorités', list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'authority')) : null,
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

  Widget _authoritiesBlock(List<_Entry> list, {String? firstTag}) {
    final first = list.first;
    final others = list.skip(1).take(3).toList();
    return Column(
      children: [
        InkWell(
          onTap: first.onTap,
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          child: Container(
            padding: const EdgeInsets.all(ThixPolicy.s12),
            decoration: BoxDecoration(
              color: ThixPolicy.card,
              borderRadius: BorderRadius.circular(ThixPolicy.rMd),
              border: Border.all(color: _t.accent.withOpacity(0.7), width: 1.5),
            ),
            child: Row(
              children: [
                ProfileAvatar(imageUrl: first.imageUrl, name: first.title, radius: 32, theme: _t),
                const SizedBox(width: ThixPolicy.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _t.night, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          (firstTag ?? first.tag ?? 'HAUTE AUTORITÉ').toUpperCase(),
                          style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.accent, letterSpacing: 0.5),
                        ),
                      ),
                      const SizedBox(height: ThixPolicy.s6),
                      Text(
                        first.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ThixPolicy.titleStyle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: ThixPolicy.inkDeep,
                        ),
                      ),
                      if (first.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(first.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: ThixPolicy.inkDeep, size: 20),
              ],
            ),
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: others
                .map((e) => Expanded(
                      child: InkWell(
                        onTap: e.onTap,
                        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                        child: Padding(
                          padding: const EdgeInsets.all(ThixPolicy.s6),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: _t.primary.withOpacity(0.5), width: 1.5),
                                ),
                                child: _avatar(e.imageUrl, e.title, 26),
                              ),
                              const SizedBox(height: ThixPolicy.s8),
                              Text(
                                e.title,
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
                                e.subtitle ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: ThixPolicy.microStyle.copyWith(height: 1.25),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }

  // ─── Actualités ────────────────────────────────────────────────────────
  Widget _newsSection(List<_Entry> list, {VoidCallback? onAdd, VoidCallback? onAction}) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'À la Une',
              actionText: 'Tout lire',
              onTap: onAction ?? () => _showAllSheet('À la Une', list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'news')) : null,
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
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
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
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          border: Border.all(color: ThixPolicy.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
              child: has
                  ? CachedNetworkImage(
                      imageUrl: e.imageUrl!,
                      height: 85,
                      width: 150,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        height: 85,
                        width: 150,
                        color: ThixPolicy.surfaceSoft,
                        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      errorWidget: (_, __, ___) => _newsPlaceholder(),
                    )
                  : _newsPlaceholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(ThixPolicy.s10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((e.tag ?? '').isNotEmpty)
                    Text(
                      e.tag!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.primary, letterSpacing: 0.5),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    e.title,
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
    );
  }

  Widget _newsPlaceholder() => Container(
        height: 85,
        width: 150,
        color: ThixPolicy.surfaceSoft,
        child: const Icon(Icons.newspaper_rounded, color: ThixPolicy.textMuted, size: 28),
      );

  // ─── Provinces ─────────────────────────────────────────────────────────
  Widget _provincesSection(List<_Entry> list, {VoidCallback? onAdd, VoidCallback? onAction}) {
    return _padded(
      _card(
        child: Column(
          children: [
            _sectionHeader(
              'Découpage Territorial',
              actionText: 'Carte',
              onTap: onAction ?? () => _showAllSheet('Découpage Territorial', list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'province')) : null,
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
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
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
        padding: const EdgeInsets.all(ThixPolicy.s10),
        decoration: BoxDecoration(
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          border: Border.all(color: ThixPolicy.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ThixPolicy.surfaceSoft,
                border: Border.all(color: _t.primary.withOpacity(0.4)),
                image: has ? DecorationImage(image: CachedNetworkImageProvider(e.imageUrl!), fit: BoxFit.contain) : null,
              ),
              child: has
                  ? null
                  : Center(
                      child: Text(
                        code.isEmpty ? '?' : (code.length >= 2 ? code.substring(0, 2).toUpperCase() : code.toUpperCase()),
                        style: ThixPolicy.captionStyle.copyWith(color: _t.primary, fontWeight: FontWeight.w900),
                      ),
                    ),
            ),
            const SizedBox(width: ThixPolicy.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(e.subtitle ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Citoyens (Fierté de la Nation) ────────────────────────────────────
  Widget _citizensSection(List<_Entry> list, {String? title, String? action, VoidCallback? onAdd, VoidCallback? onAction}) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              title ?? 'Fierté de la Nation',
              actionText: action ?? 'Tous les profils',
              onTap: onAction ?? () => _showAllSheet(title ?? 'Fierté de la Nation', list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'citizen')) : null,
            ),
            const SizedBox(height: 4),
            Text('Ils bâtissent leur pays au quotidien par leur excellence.', style: ThixPolicy.microStyle),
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
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        e.onTap?.call();
                      },
                      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                      child: SizedBox(
                        width: 74,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: _t.accent, width: 2),
                              ),
                              child: _avatar(e.imageUrl, e.title, 27),
                            ),
                            const SizedBox(height: ThixPolicy.s6),
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: ThixPolicy.microStyle.copyWith(
                                color: ThixPolicy.inkDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              e.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 8, color: _t.primary, fontWeight: FontWeight.w800),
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

  // ─── Figures historiques (autres pays) ─────────────────────────────────
  Widget _historicalSection(List<_Entry> list) {
    return _padded(
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Figures historiques',
              actionText: 'Explorer',
              onTap: () => _showAllSheet('Figures historiques', list),
              onAdd: _isAdmin ? () => _openAdmin(kind: 'historical') : null,
            ),
            const SizedBox(height: 4),
            Text("Ceux qui ont façonné l'histoire de la nation.", style: ThixPolicy.microStyle),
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
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                      child: SizedBox(
                        width: 110,
                        child: Column(
                          children: [
                            ProfileAvatar(imageUrl: e.imageUrl, name: e.title, radius: 40, theme: _t),
                            const SizedBox(height: 8),
                            Text(
                              e.title,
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
                              e.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ThixPolicy.microStyle.copyWith(color: _t.primary, fontWeight: FontWeight.w800),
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
  // RDC : données existantes (providers) rendues avec le design commun
  // ═══════════════════════════════════════════════════════════════════════
  Widget _drcAuthorities() {
    final async = ref.watch(topAuthoritiesProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(190))),
      error: (_, __) => _padded(_card(
        child: _errorState('Erreur de chargement', () => ref.invalidate(topAuthoritiesProvider)),
      )),
      data: (authorities) {
        int prio(String? title) {
          final t = (title ?? '').toLowerCase();
          if (t.contains('république') || t.contains('republique')) return 1;
          if (t.contains('premier') || t.contains('première')) return 2;
          if (t.contains('sénat') || t.contains('senat')) return 3;
          if (t.contains('assemblée') || t.contains('assemblee')) return 4;
          return 99;
        }

        final sorted = authorities..sort((a, b) => prio(a.title).compareTo(prio(b.title)));
        final entries = sorted
            .map((a) => _Entry(
                  id: '${a.id}',
                  title: '${a.name}',
                  subtitle: a.title == null ? null : '${a.title}',
                  imageUrl: a.imageUrl,
                  onTap: () => _navigateTo('/mon-pays/authorities/${a.id}'),
                ))
            .toList();
        return _authoritiesSection(
          entries,
          firstTag: 'PRÉSIDENT DE LA RÉPUBLIQUE',
          onAction: () => _navigateTo('/mon-pays/authorities'),
          onAdd: () => _navigateTo('/mon-pays/admin/authorities'),
        );
      },
    );
  }

  Widget _drcNews() {
    final async = ref.watch(newsProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(165))),
      error: (e, _) => _padded(_card(
        child: _errorState('Erreur de chargement des actualités', () => ref.invalidate(newsProvider)),
      )),
      data: (articles) {
        final entries = articles
            .map((a) => _Entry(
                  id: '${a.id}',
                  title: '${a.title}',
                  imageUrl: a.coverImageUrl,
                  tag: a.publishedAt != null ? DateFormat('dd MMM yyyy', 'fr_FR').format(a.publishedAt!) : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NewsDetailPage(article: a)),
                  ),
                ))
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
      error: (e, st) => _padded(_card(
        child: _errorState(
          _isAdmin ? 'Provinces : ${e.runtimeType} — $e' : 'Erreur de chargement',
          () => ref.invalidate(provincesProvider),
        ),
      )),
      data: (list) {
        final entries = list
            .map((p) => _Entry(
                  id: '${p.id}',
                  title: '${p.name}',
                  subtitle: '${p.capital}',
                  tag: '${p.code}',
                  imageUrl: p.coatOfArmsUrl,
                  onTap: () => _navigateTo('/mon-pays/provinces/${p.id}'),
                ))
            .toList();
        return _provincesSection(
          entries,
          onAction: () => _navigateTo('/mon-pays/provinces'),
          onAdd: () => _navigateTo('/mon-pays/admin/provinces'),
        );
      },
    );
  }

  Widget _drcCitizens() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(citizensProvider);
    return async.when(
      loading: () => _padded(_card(child: _skeleton(104))),
      error: (e, _) => _padded(_card(
        child: _errorState(l10n.t('mon_pays_citizens_error'), () => ref.invalidate(citizensProvider)),
      )),
      data: (citizens) {
        final entries = citizens
            .map((c) => _Entry(
                  id: '${c.id}',
                  title: '${c.fullName}',
                  subtitle: '${c.domain}',
                  imageUrl: c.photoUrl,
                  onTap: () => showCitizenDetailSheet(context, c),
                ))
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
              onTap: () => _navigateTo(MonPaysRoutes.historicalFigures),
              onAdd: _isAdmin ? () => _navigateTo('/mon-pays/admin') : null,
            ),
            const SizedBox(height: 4),
            Text(l10n.t('mon_pays_figures_subtitle'), style: ThixPolicy.microStyle),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: async.when(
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
                    return Center(child: Text(l10n.t('mon_pays_figures_empty'), style: ThixPolicy.captionStyle));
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

  Widget _buildAlertsRow() {
    Widget alert(Color color, String title, IconData icon) => InkWell(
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
        );

    return _padded(
      Row(
        children: [
          Expanded(child: alert(Af.red, 'Personne\nRecherchée', Icons.warning_amber_rounded)),
          const SizedBox(width: ThixPolicy.s12),
          Expanded(child: alert(ThixPolicy.inkDeep, 'Recherche\nCitoyenne', Icons.person_search_rounded)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS MULTIMÉDIA (Afrique + chaque pays)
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
            _sectionHeader(title, onAdd: _isAdmin ? () => _openAdmin(kind: kind) : null),
            const SizedBox(height: 4),
            Text(subtitle, style: ThixPolicy.microStyle),
            const SizedBox(height: 12),
            if (items.isEmpty)
              _emptyState('Aucun contenu. Utilisez + pour en ajouter.')
            else
              SizedBox(
                height: height,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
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
    if (c == null || _country != null) return const SizedBox.shrink();
    return Positioned(
      right: 8,
      top: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
        child: Text(c.flag, style: const TextStyle(fontSize: 13)),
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
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: Container(
          width: 225,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImg)
                CachedNetworkImage(imageUrl: img!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox.shrink()),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.78)],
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
                      border: Border.all(color: th.accent, width: 1.5),
                    ),
                    child: Icon(Icons.play_arrow_rounded, color: th.accent, size: 26),
                  ),
                ),
              Positioned(
                right: -8,
                top: -8,
                child: Icon(iconForTag(m.tag), size: 76, color: Colors.white.withOpacity(0.12)),
              ),
              _flagBadge(m),
              Padding(
                padding: const EdgeInsets.all(ThixPolicy.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        if (m.tag != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              m.tag!.toUpperCase(),
                              style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: th.onAccent, letterSpacing: 0.6),
                            ),
                          ),
                        if (m.allPhotos.length > 1) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.photo_library_rounded, size: 10, color: Colors.white),
                                const SizedBox(width: 3),
                                Text('${m.allPhotos.length}',
                                    style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.w800)),
                              ],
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
                      style: ThixPolicy.titleStyle.copyWith(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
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
    );
  }

  Widget _videoCard(AfricaItem v, int index) {
    final thumb = v.thumbnailUrl;
    final has = (thumb ?? '').startsWith('http');
    final g = _gradFor(v, index);
    final th = themeFor(v.countryCode ?? _country, _profiles);

    return InkWell(
      onTap: () => _showItemDetail(v),
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: Container(
        width: 235,
        decoration: BoxDecoration(
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          border: Border.all(color: ThixPolicy.border),
          boxShadow: ThixPolicy.shadowCard(opacity: 0.06),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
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
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3))],
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                      ),
                    ),
                    if (v.tag != null)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            v.tag!.toUpperCase(),
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: th.onAccent),
                          ),
                        ),
                      ),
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
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.captionStyle.copyWith(
                      color: ThixPolicy.inkDeep,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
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
    final th = themeFor(w.countryCode ?? _country, _profiles);
    final location = w.metadata['location']?.toString() ?? c?.name;

    return InkWell(
      onTap: () => _showItemDetail(w),
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: Container(
          width: 190,
          decoration: BoxDecoration(
            color: th.night,
            border: Border.all(color: th.accent.withOpacity(0.4)),
            borderRadius: BorderRadius.circular(ThixPolicy.rMd),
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
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: th.primary, borderRadius: BorderRadius.circular(6)),
                    child: Text(
                      w.tag!.toUpperCase(),
                      style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ),
                ),
              _flagBadge(w),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.titleStyle.copyWith(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                    if (location != null && location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded, size: 12, color: th.accent),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ThixPolicy.microStyle.copyWith(color: th.accent),
                            ),
                          ),
                        ],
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

  Widget _cultureCard(AfricaItem it, int index) {
    final g = _gradFor(it, index);
    final img = it.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    return InkWell(
      onTap: () => _showItemDetail(it),
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ThixPolicy.surfaceSoft,
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          border: Border.all(color: g[0].withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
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
                    child: Text(
                      it.tag!.toUpperCase(),
                      style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w900, color: g[0]),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              it.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w900, height: 1.2),
            ),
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
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ThixPolicy.surfaceSoft,
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          border: Border.all(color: ThixPolicy.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate_rounded, color: g[0], size: 20),
                const SizedBox(width: 6),
                if (l.tag != null)
                  Expanded(
                    child: Text(
                      l.tag!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: g[0]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w900, color: ThixPolicy.inkDeep),
            ),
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
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ThixPolicy.surfaceSoft,
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          border: Border.all(color: ThixPolicy.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.captionStyle.copyWith(fontWeight: FontWeight.w900)),
            if (p.subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                p.subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ThixPolicy.microStyle.copyWith(color: th.primary, fontWeight: FontWeight.w800),
              ),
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
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: SizedBox(
        width: 104,
        child: Column(
          children: [
            ProfileAvatar(imageUrl: f.imageUrl, name: f.title, radius: 36, theme: th),
            const SizedBox(height: ThixPolicy.s8),
            Text(
              f.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800, height: 1.2),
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
    );
  }

  // ─── UTILITAIRES ───────────────────────────────────────────────────────
  Widget _padded(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: ThixPolicy.s16), child: child);

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        border: Border.all(color: _t.primary.withOpacity(0.08), width: 1.2),
        boxShadow: ThixPolicy.shadowCard(opacity: 0.04),
      ),
      child: child,
    );
  }

  Widget _sectionHeader(String title, {String? actionText, VoidCallback? onTap, VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_t.primary, _t.accent],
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
            style: ThixPolicy.h3Style.copyWith(color: ThixPolicy.inkDeep, fontSize: 16, fontWeight: FontWeight.w900),
          ),
        ),
        if (onAdd != null) ...[
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(ThixPolicy.rFull),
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
            borderRadius: BorderRadius.circular(ThixPolicy.rMd),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _t.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(ThixPolicy.rMd),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: ThixPolicy.microStyle.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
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

  Widget _skeleton(double height) => Container(
        height: height,
        decoration: BoxDecoration(color: ThixPolicy.surfaceStrong, borderRadius: BorderRadius.circular(ThixPolicy.rSm)),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _t.primary)),
      );

  Widget _errorState(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(ThixPolicy.s20),
      decoration: BoxDecoration(
        color: ThixPolicy.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(ThixPolicy.s20),
      decoration: BoxDecoration(color: ThixPolicy.surfaceSoft, borderRadius: BorderRadius.circular(ThixPolicy.rSm)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
