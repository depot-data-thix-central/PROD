// lib/presentation/mon_pays/africa/africa_country_page.dart
//
// AFRICA DÉCOUVERTE v6 — PAGE D'UN PAYS (design de l'ancien Mon Pays)
// Hero carousel • Hautes Autorités • À la Une • Institutions • Découpage
// Territorial • Fierté de la Nation • Accès rapides • Alertes • Figures
// historiques + modules « Explorez le pays » et contenus publiés par l'admin.
//
// RDC  : providers / routes / admin existants.
// Autre pays : même design, contenu publié via l'Espace Admin (africa_content).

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
import '../pages/citizens_page.dart';
import '../providers/news_provider.dart';
import '../providers/provinces_provider.dart';
import '../providers/authorities_provider.dart';
import '../providers/citizens_provider.dart';
import '../pages/news/news_detail_page.dart';
import '../mon_pays_routes.dart';
import '../providers/historical_figures_provider.dart';
import '../pages/historical_figures_page.dart';
import '../providers/hero_banners_provider.dart';
import '../models/hero_banner.dart';
import 'africa_core.dart';
import 'africa_widgets.dart';
import 'africa_admin_sheet.dart';
import 'africa_modules.dart';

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

String _officialName(Country c) {
  if (c.code == kDrcCode) return 'RÉPUBLIQUE DÉMOCRATIQUE\nDU CONGO';
  return c.name.toUpperCase();
}

// ============================================================================
// PAGE PAYS
// ============================================================================
class AfricaCountryPage extends ConsumerStatefulWidget {
  final String code;
  const AfricaCountryPage({super.key, required this.code});

  @override
  ConsumerState<AfricaCountryPage> createState() => _AfricaCountryPageState();
}

class _AfricaCountryPageState extends ConsumerState<AfricaCountryPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final PageController _heroCtrl = PageController(viewportFraction: 0.95);
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _exploreKey = GlobalKey();
  late final AnimationController _bgCtrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 22))..repeat();

  Timer? _carouselTimer;
  int _currentHero = 0;
  bool _isBackgrounded = false;
  int _slideCount = 0;

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};
  CountryTheme _t = kPanTheme;

  Country get _c => countryByCode(widget.code) ?? kCountries.first;
  bool get _isDrc => widget.code == kDrcCode;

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
    _carouselTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (_heroCtrl.hasClients && !_isBackgrounded && mounted && _slideCount > 1) {
        _currentHero = (_currentHero + 1) % _slideCount;
        _heroCtrl.animateToPage(
          _currentHero,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  // ─── Actions ────────────────────────────────────────────────────────────
  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: ThixPolicy.bodySmallStyle.copyWith(color: ThixPolicy.onBrand)),
      backgroundColor: error ? ThixPolicy.danger : ThixPolicy.inkDeep,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ThixPolicy.rSm)),
    ));
  }

  void _go(String route) {
    HapticFeedback.lightImpact();
    try {
      context.push(route);
    } catch (_) {
      _toast('Navigation impossible', error: true);
    }
  }

  Future<void> _openAdmin({String kind = 'hero'}) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdminSheet(initialKind: kind, initialCountry: widget.code),
    );
  }

  Future<void> _switchCountry() async {
    HapticFeedback.lightImpact();
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CountryPickerSheet(selected: widget.code),
    );
    if (res == null || res.isEmpty || res == widget.code || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AfricaCountryPage(code: res)),
    );
  }

  void _showDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(item: item, theme: _t, onOpenCountry: (_) {}),
    );
  }

  void _scrollToExplore() {
    final ctx = _exploreKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    }
  }

  void _showAll(String title, List<_Entry> list) {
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
                      subtitle: e.subtitle != null
                          ? Text(e.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis)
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

  // ─── Données ────────────────────────────────────────────────────────────
  List<AfricaItem> _itemsBy(String kind) =>
      _all.where((i) => i.kind == kind && i.countryCode == widget.code).toList();

  _Entry _entryOf(AfricaItem i) => _Entry(
        id: i.id,
        title: i.title,
        subtitle: i.subtitle,
        imageUrl: i.thumbnailUrl,
        tag: i.tag ??
            (i.kind == 'news' && i.createdAt != null
                ? DateFormat('dd MMM yyyy', 'fr_FR').format(i.createdAt!).toUpperCase()
                : null),
        onTap: () => _showDetail(i),
      );

  List<_Entry> _entries(String kind) => _itemsBy(kind).map(_entryOf).toList();

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  List<_Slide> _slides() {
    final slides = <_Slide>[];
    for (final i in _itemsBy('hero')) {
      slides.add(_Slide(
        tag: i.tag ?? _c.region,
        title: i.title,
        subtitle: i.subtitle ?? '',
        imageUrl: i.thumbnailUrl,
        videoUrl: i.videoUrl,
        item: i,
      ));
    }
    if (_isDrc) {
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
    if (slides.isEmpty) {
      slides.add(_Slide(
        tag: 'AFRIQUE ${_c.region.toUpperCase()}',
        title: _c.name,
        subtitle: (_t.motto ?? '').isNotEmpty ? _t.motto! : 'Capitale : ${_c.capital}',
      ));
    }
    return slides;
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    _profiles = profilesOf(_all);
    _t = themeFor(widget.code, _profiles);

    final slides = _slides();
    if (_slideCount != slides.length) {
      _slideCount = slides.length;
      if (_currentHero >= _slideCount) _currentHero = 0;
    }

    final authorities = _entries('authority');
    final news = _entries('news');
    final provinces = _entries('province');
    final citizens = _entries('citizen');
    final historical = _entries('historical');
    final moments = _itemsBy('moment');
    final videos = _itemsBy('video');
    final wonders = _itemsBy('wonder');
    final cultures = _itemsBy('culture');
    final languages = _itemsBy('language');
    final peoples = _itemsBy('people');
    final figures = _itemsBy('figure');

    final hasContent = [
      authorities, news, provinces, citizens, historical,
      moments, videos, wonders, cultures, languages, peoples, figures,
    ].any((l) => l.isNotEmpty);

    final sections = <Widget>[
      _identityCard(),
      _heroCarousel(slides),
      _exploreSection(),
      if (_isDrc) _drcAuthorities() else if (_show(authorities)) _authoritiesCard(authorities),
      if (_isDrc) _drcNews() else if (_show(news)) _newsCard(news),
      _institutionsGrid(),
      if (_isDrc) _drcProvinces() else if (_show(provinces)) _provincesCard(provinces),
      if (_isDrc) _drcCitizens() else if (_show(citizens)) _citizensCard(citizens),
      _quickAccessDock(),
      _alertsRow(),
      if (_isDrc) _drcHistorical() else if (_show(historical)) _historicalCard(historical),
      if (_show(moments)) _mediaSection('moment', 'Temps forts', moments),
      if (_show(videos)) _mediaSection('video', 'Vidéos & Reportages', videos),
      if (_show(wonders)) _mediaSection('wonder', 'Merveilles', wonders),
      if (_show(cultures)) _mediaSection('culture', 'Cultures & Traditions', cultures),
      if (_show(languages)) _mediaSection('language', 'Langues', languages),
      if (_show(peoples)) _mediaSection('people', 'Peuples & Communautés', peoples),
      if (_show(figures)) _figuresSection(figures),
      if (!_isDrc && !_isAdmin && !hasContent) _soonCard(),
    ];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      extendBodyBehindAppBar: true,
      floatingActionButton: _isAdmin
          ? FloatingActionButton.small(
              onPressed: () => _openAdmin(),
              backgroundColor: _t.accent,
              foregroundColor: _t.onAccent,
              tooltip: 'Publier',
              child: const Icon(Icons.add_rounded, size: 22),
            )
          : null,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 420,
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_t.primary.withOpacity(0.10), Colors.transparent],
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(painter: PatternPainter(_bgCtrl, _t.primary.withOpacity(0.05))),
                  ),
                ],
              ),
            ),
          ),
          CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _topBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 90),
                  child: Column(
                    children: [
                      const SizedBox(height: ThixPolicy.s10),
                      for (var i = 0; i < sections.length; i++) ...[
                        Reveal(index: i, child: sections[i]),
                        const SizedBox(height: 20),
                      ],
                    ],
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
  SliverAppBar _topBar() {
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
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.arrow_back_rounded, color: ThixPolicy.inkDeep, size: 22),
            ),
          ),
          const SizedBox(width: ThixPolicy.s8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _t.gradient),
              borderRadius: BorderRadius.circular(ThixPolicy.rXs),
            ),
            child: Text(
              widget.code,
              style: ThixPolicy.microStyle.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: ThixPolicy.s10),
          Expanded(
            child: Text(
              _officialName(_c),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.microStyle.copyWith(
                color: ThixPolicy.inkDeep,
                fontWeight: FontWeight.w900,
                height: 1.25,
                letterSpacing: 0.2,
              ),
            ),
          ),
          _circleBtn(Icons.search_rounded, _switchCountry),
          const SizedBox(width: ThixPolicy.s8),
          _circleBtn(Icons.notifications_none_rounded, () => _toast('Bientôt disponible')),
          if (_isAdmin) ...[
            const SizedBox(width: ThixPolicy.s8),
            _adminMenu(),
          ],
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ThixPolicy.card,
          border: Border.all(color: ThixPolicy.border),
        ),
        child: Icon(icon, size: 17, color: ThixPolicy.inkDeep),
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
          _go('/mon-pays/admin');
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'africa', child: Text('Publier pour ${_c.name}')),
        if (_isDrc) const PopupMenuItem(value: 'drc', child: Text('Espace admin RDC')),
      ],
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Af.red.withOpacity(0.1),
          border: Border.all(color: Af.red.withOpacity(0.25)),
        ),
        child: const Icon(Icons.admin_panel_settings_rounded, color: Af.red, size: 17),
      ),
    );
  }

  // ─── IDENTITÉ DU PAYS ──────────────────────────────────────────────────
  Widget _identityCard() {
    final f = factsFor(_c, _profiles);
    final profile = _profiles[widget.code];
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');

    Widget fact(IconData icon, String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 14, color: _t.accent),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(color: Colors.white70, fontSize: 8.5)),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1.15),
                ),
              ],
            ),
          ),
        );

    return _padded(
      ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rLg),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _t.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: PatternPainter(_bgCtrl, Colors.white.withOpacity(0.06))),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      hasEmblem
                          ? CachedNetworkImage(imageUrl: _t.emblemUrl!, height: 48, width: 48, fit: BoxFit.contain)
                          : Text(_c.flag, style: const TextStyle(fontSize: 42)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?.title.isNotEmpty == true ? profile!.title : _c.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ThixPolicy.h2Style.copyWith(
                                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                            ),
                            Text('Afrique ${_c.region} • ${_c.code}',
                                style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
                          ],
                        ),
                      ),
                      if (_isAdmin)
                        InkWell(
                          onTap: () => _openAdmin(kind: 'profile'),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  if ((_t.motto ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('« ${_t.motto} »',
                        style: TextStyle(
                            color: _t.accent,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5)),
                  ],
                  if ((profile?.body ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(profile!.body!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 12, height: 1.4)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      fact(Icons.groups_rounded, 'Population', f.population),
                      const SizedBox(width: 8),
                      fact(Icons.account_balance_rounded, 'Capitale', f.capital),
                      const SizedBox(width: 8),
                      fact(Icons.translate_rounded, 'Langues', f.languages),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HERO CAROUSEL ─────────────────────────────────────────────────────
  Widget _heroCarousel(List<_Slide> slides) {
    return SizedBox(
      height: 190,
      child: PageView.builder(
        controller: _heroCtrl,
        itemCount: slides.length,
        onPageChanged: (i) => setState(() => _currentHero = i),
        itemBuilder: (_, i) => _heroCard(slides[i], i, slides.length),
      ),
    );
  }

  Widget _heroCard(_Slide s, int index, int total) {
    final img = (s.imageUrl ?? '').trim();
    final hasImg = img.startsWith('http://') || img.startsWith('https://');
    final hasVideo = (s.videoUrl ?? '').trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: ThixPolicy.s10),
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
                      placeholder: (_, __) => _heroBackdrop(),
                      errorWidget: (_, __, ___) => _heroBackdrop(),
                    ),
                  )
                : _heroBackdrop(),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, _t.night.withOpacity(0.95)],
                  stops: const [0.35, 1.0],
                ),
              ),
            ),
            if (hasVideo)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withOpacity(0.55),
                    border: Border.all(color: _t.accent, width: 1.5),
                  ),
                  child: Icon(Icons.play_arrow_rounded, color: _t.accent, size: 28),
                ),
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
                    decoration: BoxDecoration(color: _t.accent, borderRadius: BorderRadius.circular(6)),
                    child: Text(
                      s.tag.toUpperCase(),
                      style: TextStyle(
                          fontSize: 8, fontWeight: FontWeight.w900, color: _t.onAccent, letterSpacing: 0.7),
                    ),
                  ),
                  const SizedBox(height: ThixPolicy.s8),
                  Text(
                    s.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.h2Style.copyWith(
                        color: ThixPolicy.onBrand, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  if (s.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      s.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.captionStyle.copyWith(color: Colors.white.withOpacity(0.85)),
                    ),
                  ],
                ],
              ),
            ),
            if (total > 1)
              Positioned(
                bottom: ThixPolicy.s8,
                right: ThixPolicy.s16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    total,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(left: 4),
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
                  child: InkWell(onTap: () => _showDetail(s.item!)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _heroBackdrop() {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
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
          right: -30,
          top: -30,
          child: Transform.rotate(
            angle: 0.6,
            child: Container(width: 220, height: 30, color: _t.accent.withOpacity(0.35)),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 30,
          child: Opacity(opacity: 0.22, child: Text(_c.flag, style: const TextStyle(fontSize: 90))),
        ),
      ],
    );
  }

  // ─── EXPLOREZ LE PAYS ──────────────────────────────────────────────────
  Widget _exploreSection() {
    return KeyedSubtree(
      key: _exploreKey,
      child: _padded(
        Column(
          children: [
            Row(
              children: [
                Container(width: 4, height: 20, color: _t.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Explorez ${withArt(_c)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Af.navy)),
                ),
                InkWell(
                  onTap: () => openAllOfCountry(context, _c),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Text('Voir plus',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Af.royal)),
                        Icon(Icons.chevron_right_rounded, size: 16, color: Af.royal),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.98,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final t in kCountryTiles) _exploreTile(t),
              ],
            ),
          ],
        ),
      ),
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

  Widget _exploreTile(HubTile t) {
    return InkWell(
      onTap: () => openCountryTile(context, t, _c),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(color: Af.cream, boxShadow: ThixPolicy.shadowCard(opacity: 0.05)),
          child: Column(
            children: [
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_t.primary.withOpacity(0.16), _t.primary.withOpacity(0.06)],
                    ),
                  ),
                  child: Text(t.emoji, style: const TextStyle(fontSize: 24)),
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _tileText(t.label),
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w800, color: Af.navy, height: 1.2),
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 12, color: Af.navy),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── INSTITUTIONS ──────────────────────────────────────────────────────
  Widget _institutionsGrid() {
    final items = <Map<String, Object>>[
      {'icon': Icons.account_balance_rounded, 'label': 'Présidence'},
      {'icon': Icons.flag_rounded, 'label': 'Gouvernement'},
      {'icon': Icons.gavel_rounded, 'label': 'Parlement'},
      {'icon': Icons.work_rounded, 'label': 'Ministères'},
      {'icon': Icons.business_rounded, 'label': 'Entreprises'},
      {'icon': Icons.shield_rounded, 'label': 'Sécurité'},
    ];

    return _padded(
      _card(
        Column(
          children: [
            _sectionHeader('Institutions', onAdd: _isAdmin ? () => _openAdmin(kind: 'institution') : null),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.15,
                crossAxisSpacing: ThixPolicy.s10,
                mainAxisSpacing: ThixPolicy.s10,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final it = items[i];
                final label = it['label'] as String;
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _InstitutionPage(country: _c, category: label, theme: _t),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThixPolicy.surfaceSoft,
                      borderRadius: BorderRadius.circular(ThixPolicy.rSm),
                      border: Border.all(color: ThixPolicy.card, width: 1.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(ThixPolicy.s10),
                          decoration: BoxDecoration(
                            color: ThixPolicy.card,
                            shape: BoxShape.circle,
                            boxShadow: ThixPolicy.shadowSoft(opacity: 0.06),
                          ),
                          child: Icon(it['icon'] as IconData, color: _t.primary, size: 20),
                        ),
                        const SizedBox(height: ThixPolicy.s8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: ThixPolicy.captionStyle.copyWith(
                              color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── ACCÈS RAPIDES ─────────────────────────────────────────────────────
  Widget _quickAccessDock() {
    void open(String title, List<String> kinds) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AfricaListPage(title: title, kinds: kinds, countryCode: widget.code)),
      );
    }

    final items = <Map<String, Object?>>[
      {'icon': Icons.play_circle_filled_rounded, 'label': 'Vidéos', 'run': () => open('Vidéos & Reportages', ['video'])},
      {'icon': Icons.folder_shared_rounded, 'label': 'Documents', 'run': () => open('Documents & infos', ['info', 'visa'])},
      {
        'icon': Icons.account_balance_rounded,
        'label': 'Lois',
        'run': () => _isDrc ? _go('/mon-pays/laws') : _toast('Bientôt disponible'),
      },
      {'icon': Icons.campaign_rounded, 'label': 'Participer', 'run': () => _toast('Bientôt disponible')},
    ];

    return SizedBox(
      height: 78,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: ThixPolicy.s16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
        itemBuilder: (_, i) {
          final it = items[i];
          return InkWell(
            onTap: it['run'] as VoidCallback,
            borderRadius: BorderRadius.circular(ThixPolicy.rMd),
            child: Container(
              width: 82,
              padding: const EdgeInsets.all(ThixPolicy.s10),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                border: Border.all(color: ThixPolicy.border),
                boxShadow: ThixPolicy.shadowSoft(opacity: 0.03),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(it['icon'] as IconData, color: _t.primary, size: 22),
                  const SizedBox(height: ThixPolicy.s6),
                  Text(
                    it['label'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.microStyle.copyWith(
                        color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── ALERTES ───────────────────────────────────────────────────────────
  Widget _alertsRow() {
    Widget alert(Color color, String title, IconData icon) => Expanded(
          child: InkWell(
            onTap: () => _toast('Bientôt disponible'),
            borderRadius: BorderRadius.circular(ThixPolicy.rLg),
            child: Container(
              padding: const EdgeInsets.all(ThixPolicy.s12),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(ThixPolicy.rLg),
                boxShadow: ThixPolicy.shadowCard(opacity: 0.04),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(width: ThixPolicy.s10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      style: ThixPolicy.captionStyle.copyWith(
                          color: color, fontWeight: FontWeight.w800, height: 1.25),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return _padded(
      Row(
        children: [
          alert(Af.red, 'Personne\nRecherchée', Icons.warning_amber_rounded),
          const SizedBox(width: ThixPolicy.s12),
          alert(ThixPolicy.inkDeep, 'Recherche\nCitoyenne', Icons.person_search_rounded),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS (design ancien Mon Pays)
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
  Widget _authoritiesCard(List<_Entry> list, {String? firstTag, VoidCallback? onAction, VoidCallback? onAdd}) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Les Hautes Autorités',
              actionText: 'Annuaire',
              onTap: onAction ?? () => _showAll('Les Hautes Autorités', list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'authority')) : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty) _emptyState('Aucune autorité enregistrée') else _authoritiesBlock(list, firstTag),
          ],
        ),
      ),
    );
  }

  Widget _authoritiesBlock(List<_Entry> list, String? firstTag) {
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
                          style: TextStyle(
                              fontSize: 8, fontWeight: FontWeight.w900, color: _t.accent, letterSpacing: 0.5),
                        ),
                      ),
                      const SizedBox(height: ThixPolicy.s6),
                      Text(
                        first.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ThixPolicy.titleStyle.copyWith(
                            fontSize: 15, fontWeight: FontWeight.w900, color: ThixPolicy.inkDeep),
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
                                  border: Border.all(color: ThixPolicy.border, width: 1.5),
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
                                    color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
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

  // ─── À la Une ──────────────────────────────────────────────────────────
  Widget _newsCard(List<_Entry> list, {VoidCallback? onAction, VoidCallback? onAdd}) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'À la Une',
              actionText: 'Tout lire',
              onTap: onAction ?? () => _showAll('À la Une', list),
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
                  itemBuilder: (_, i) {
                    final e = list[i];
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
                                      errorWidget: (_, __, ___) => _newsPh(),
                                    )
                                  : _newsPh(),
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
                                      style: TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.w900,
                                          color: _t.primary,
                                          letterSpacing: 0.5),
                                    ),
                                  const SizedBox(height: 4),
                                  Text(
                                    e.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ThixPolicy.captionStyle.copyWith(
                                        color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800, height: 1.25),
                                  ),
                                ],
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

  Widget _newsPh() => Container(
        height: 85,
        width: 150,
        color: ThixPolicy.surfaceSoft,
        child: const Icon(Icons.newspaper_rounded, color: ThixPolicy.textMuted, size: 28),
      );

  // ─── Provinces ─────────────────────────────────────────────────────────
  Widget _provincesCard(List<_Entry> list, {VoidCallback? onAction, VoidCallback? onAdd}) {
    return _padded(
      _card(
        Column(
          children: [
            _sectionHeader(
              'Découpage Territorial',
              actionText: 'Carte',
              onTap: onAction ?? () => _showAll('Découpage Territorial', list),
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
                  itemBuilder: (_, i) {
                    final e = list[i];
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
                                border: Border.all(color: ThixPolicy.border),
                                image: has
                                    ? DecorationImage(
                                        image: CachedNetworkImageProvider(e.imageUrl!), fit: BoxFit.contain)
                                    : null,
                              ),
                              child: has
                                  ? null
                                  : Center(
                                      child: Text(
                                        code.isEmpty
                                            ? '?'
                                            : (code.length >= 2 ? code.substring(0, 2) : code).toUpperCase(),
                                        style: ThixPolicy.captionStyle.copyWith(
                                            color: ThixPolicy.inkDeep, fontWeight: FontWeight.w900),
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
                                    style: ThixPolicy.captionStyle.copyWith(
                                        color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(e.subtitle ?? '',
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                                ],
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

  // ─── Fierté de la Nation ───────────────────────────────────────────────
  Widget _citizensCard(List<_Entry> list, {String? title, VoidCallback? onAction, VoidCallback? onAdd}) {
    final name = title ?? 'Fierté de la Nation';
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              name,
              actionText: 'Tous les profils',
              onTap: onAction ?? () => _showAll(name, list),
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
                                  color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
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
  Widget _historicalCard(List<_Entry> list) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Figures historiques',
              actionText: 'Explorer',
              onTap: () => _showAll('Figures historiques', list),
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
                                  color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800, height: 1.2),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              e.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ThixPolicy.microStyle.copyWith(
                                  color: _t.primary, fontWeight: FontWeight.w800),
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
  // RDC : providers existants
  // ═══════════════════════════════════════════════════════════════════════
  Widget _drcAuthorities() {
    final async = ref.watch(topAuthoritiesProvider);
    return async.when(
      loading: () => _padded(_card(_skeleton(190))),
      error: (_, __) => _padded(_card(_errorState('Erreur de chargement', () => ref.invalidate(topAuthoritiesProvider)))),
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
                  onTap: () => _go('/mon-pays/authorities/${a.id}'),
                ))
            .toList();
        return _authoritiesCard(
          entries,
          firstTag: 'PRÉSIDENT DE LA RÉPUBLIQUE',
          onAction: () => _go('/mon-pays/authorities'),
          onAdd: () => _go('/mon-pays/admin/authorities'),
        );
      },
    );
  }

  Widget _drcNews() {
    final async = ref.watch(newsProvider);
    return async.when(
      loading: () => _padded(_card(_skeleton(165))),
      error: (e, _) => _padded(_card(_errorState('Erreur de chargement des actualités', () => ref.invalidate(newsProvider)))),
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
        return _newsCard(entries, onAction: () => _go('/mon-pays/news'), onAdd: () => _go('/mon-pays/admin/articles'));
      },
    );
  }

  Widget _drcProvinces() {
    final async = ref.watch(provincesProvider(null));
    return async.when(
      loading: () => _padded(_card(_skeleton(74))),
      error: (e, st) => _padded(_card(_errorState(
        _isAdmin ? 'Provinces : ${e.runtimeType} — $e' : 'Erreur de chargement',
        () => ref.invalidate(provincesProvider),
      ))),
      data: (list) {
        final entries = list
            .map((p) => _Entry(
                  id: '${p.id}',
                  title: '${p.name}',
                  subtitle: '${p.capital}',
                  tag: '${p.code}',
                  imageUrl: p.coatOfArmsUrl,
                  onTap: () => _go('/mon-pays/provinces/${p.id}'),
                ))
            .toList();
        return _provincesCard(entries, onAction: () => _go('/mon-pays/provinces'), onAdd: () => _go('/mon-pays/admin/provinces'));
      },
    );
  }

  Widget _drcCitizens() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(citizensProvider);
    return async.when(
      loading: () => _padded(_card(_skeleton(104))),
      error: (e, _) => _padded(_card(_errorState(l10n.t('mon_pays_citizens_error'), () => ref.invalidate(citizensProvider)))),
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
        return _citizensCard(
          entries,
          title: l10n.t('mon_pays_citizens_title'),
          onAction: () => _go(MonPaysRoutes.citizens),
          onAdd: () => _go('/mon-pays/admin'),
        );
      },
    );
  }

  Widget _drcHistorical() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(historicalFiguresProvider);
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              l10n.t('mon_pays_figures_title'),
              actionText: l10n.t('mon_pays_figures_explore'),
              onTap: () => _go(MonPaysRoutes.historicalFigures),
              onAdd: _isAdmin ? () => _go('/mon-pays/admin') : null,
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

  // ═══════════════════════════════════════════════════════════════════════
  // CONTENUS PUBLIÉS PAR L'ADMIN (multimédia)
  // ═══════════════════════════════════════════════════════════════════════
  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(title, onAdd: _isAdmin ? () => _openAdmin(kind: kind) : null),
            const SizedBox(height: 12),
            if (items.isEmpty)
              _emptyState('Aucun contenu. Utilisez + pour en ajouter.')
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: ThixPolicy.s10),
                  itemBuilder: (_, i) => _itemCard(items[i], i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(AfricaItem m, int index) {
    final g = index.isEven ? _t.gradient : [_t.night, _t.primary];
    final img = m.thumbnailUrl;
    final has = (img ?? '').startsWith('http');

    return InkWell(
      onTap: () => _showDetail(m),
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: Container(
          width: 215,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (has)
                CachedNetworkImage(imageUrl: img!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox()),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.05), Colors.black.withOpacity(0.8)],
                  ),
                ),
              ),
              if (m.hasVideo)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.55),
                      border: Border.all(color: _t.accent, width: 1.5),
                    ),
                    child: Icon(Icons.play_arrow_rounded, color: _t.accent, size: 22),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (m.tag != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: _t.accent, borderRadius: BorderRadius.circular(6)),
                        child: Text(m.tag!.toUpperCase(),
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.onAccent)),
                      ),
                    const SizedBox(height: 5),
                    Text(
                      m.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, height: 1.15),
                    ),
                    if (m.subtitle != null)
                      Text(
                        m.subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 10.5),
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

  Widget _figuresSection(List<AfricaItem> figures) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('Figures emblématiques', onAdd: _isAdmin ? () => _openAdmin(kind: 'figure') : null),
            const SizedBox(height: 12),
            if (figures.isEmpty)
              _emptyState('Aucune figure. Utilisez + pour en ajouter.')
            else
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: figures.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final f = figures[i];
                    return InkWell(
                      onTap: () => _showDetail(f),
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            ProfileAvatar(imageUrl: f.imageUrl, name: f.title, radius: 30, theme: _t),
                            const SizedBox(height: 6),
                            Text(
                              f.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w800, color: Af.navy, height: 1.2),
                            ),
                            Text(f.subtitle ?? '',
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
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

  Widget _soonCard() {
    return _padded(
      _card(
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _t.accent.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(Icons.construction_rounded, color: _t.primary, size: 22),
            ),
            const SizedBox(width: ThixPolicy.s12),
            Expanded(
              child: Text(
                "Le contenu de ${withArt(_c)} (autorités, actualités, provinces, figures…) est en cours d'enrichissement.",
                style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── UTILITAIRES ───────────────────────────────────────────────────────
  Widget _padded(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: ThixPolicy.s16), child: child);

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
            style: ThixPolicy.h3Style.copyWith(
                color: ThixPolicy.inkDeep, fontSize: 16, fontWeight: FontWeight.w900),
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
                    style: ThixPolicy.microStyle.copyWith(
                        color: ThixPolicy.inkDeep, fontWeight: FontWeight.w800),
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

  Widget _skeleton(double h) => Container(
        height: h,
        decoration: BoxDecoration(
          color: ThixPolicy.surfaceStrong,
          borderRadius: BorderRadius.circular(ThixPolicy.rSm),
        ),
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
      decoration: BoxDecoration(
        color: ThixPolicy.surfaceSoft,
        borderRadius: BorderRadius.circular(ThixPolicy.rSm),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded, color: ThixPolicy.textMuted, size: 34),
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
// PAGE D'UNE CATÉGORIE D'INSTITUTIONS (Présidence, Gouvernement, …)
// ============================================================================
class _InstitutionPage extends ConsumerWidget {
  final Country country;
  final String category;
  final CountryTheme theme;
  const _InstitutionPage({required this.country, required this.category, required this.theme});

  bool _matches(AfricaItem i) {
    if (i.countryCode != country.code) return false;
    final cat = category.toLowerCase();
    if (i.kind == 'institution') return (i.tag ?? '').toLowerCase().trim() == cat;
    if (category == 'Entreprises') return i.kind == 'economy';
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final items = all.where(_matches).toList();

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      appBar: AppBar(
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        title: Text('$category • ${country.name}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w900)),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AdminSheet(initialKind: 'institution', initialCountry: country.code),
              ),
            )
          : null,
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(country.flag, style: const TextStyle(fontSize: 54)),
                    const SizedBox(height: 10),
                    Text(
                      isAdmin
                          ? 'Rien de publié. Utilisez « Ajouter » (type Institution, étiquette : $category).'
                          : 'Le contenu « $category » arrive bientôt.',
                      textAlign: TextAlign.center,
                      style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final it = items[i];
                final has = (it.thumbnailUrl ?? '').startsWith('http');
                return InkWell(
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => ItemDetailSheet(item: it, theme: theme, onOpenCountry: (_) {}),
                  ),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThixPolicy.card,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: has
                                ? CachedNetworkImage(imageUrl: it.thumbnailUrl!, fit: BoxFit.cover)
                                : Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(gradient: LinearGradient(colors: theme.gradient)),
                                    child: const Text('🏛️', style: TextStyle(fontSize: 28)),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: ThixPolicy.captionStyle.copyWith(
                                    fontWeight: FontWeight.w900, color: ThixPolicy.inkDeep, height: 1.2),
                              ),
                              if (it.subtitle != null)
                                Text(it.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: ThixPolicy.textMuted),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
