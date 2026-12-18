// lib/presentation/mon_pays/africa/africa_country_page.dart
//
// AFRIQUE DÉCOUVERTE v9 — PAGE D'UN PAYS (fr · en · sw · ar selon le système)
// • Fond blanc, aucune couleur or
// • Hautes Autorités : classement hiérarchique, sans numéros, Chef de l'État en rouge
// • Institutions & Autorités : page triée par rang
// • Personne recherchée : page fonctionnelle
// • Lois / Annuaire / Provinces + admin : pages RDC (route + ?country=CODE)

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import 'africa_design.dart';
import 'africa_i18n.dart';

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

/// « Explorez le Rwanda » en français, « Explore Rwanda » ailleurs.
String _countryRef(Country c) => afLang() == 'fr' ? withArt(c) : c.name;

// ============================================================================
// PAGE PAYS
// ============================================================================
class AfricaCountryPage extends ConsumerStatefulWidget {
  final String code;
  const AfricaCountryPage({super.key, required this.code});

  @override
  ConsumerState<AfricaCountryPage> createState() => _AfricaCountryPageState();
}

class _AfricaCountryPageState extends ConsumerState<AfricaCountryPage> with WidgetsBindingObserver {
  final PageController _heroCtrl = PageController();
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _exploreKey = GlobalKey();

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

  /// Route RDC réutilisée pour tous les pays (le pays est passé en query).
  String _rdc(String path) => _isDrc ? path : '$path?country=${widget.code}';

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
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) setState(() {});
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
      content: Text(msg, style: const TextStyle(color: Colors.white, fontSize: 13)),
      backgroundColor: error ? Ad.danger : Ad.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  void _go(String route) {
    HapticFeedback.lightImpact();
    try {
      context.push(route);
    } catch (_) {
      _toast(af('nav_fail'), error: true);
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

  void _showAll(String title, List<_Entry> list) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => afDirection(
        DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Ad.line, borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(title,
                        style: const TextStyle(
                            fontFamily: Ad.serif, fontSize: 21, fontWeight: FontWeight.w700, color: Ad.ink)),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: Ad.line),
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return ListTile(
                        leading: AdPortrait(url: e.imageUrl, name: e.title, size: 46),
                        title: Text(e.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, color: Ad.ink, fontSize: 14)),
                        subtitle: e.subtitle != null
                            ? Text(e.subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Ad.muted, fontSize: 12))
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
      ),
    );
  }

  // ─── Données ────────────────────────────────────────────────────────────
  List<AfricaItem> _itemsBy(String kind) =>
      _all.where((i) => i.kind == kind && i.countryCode == widget.code).toList();

  _Entry _entryOf(AfricaItem i) => _Entry(
        id: i.id,
        title: i.title,
        subtitle: i.kind == 'authority' && i.subtitle != null ? adTitleCase(i.subtitle) : i.subtitle,
        imageUrl: i.thumbnailUrl,
        tag: i.tag ?? (i.kind == 'news' && i.createdAt != null ? afDate(i.createdAt!) : null),
        onTap: () => _showDetail(i),
      );

  List<_Entry> _entries(String kind) {
    var items = _itemsBy(kind);
    if (kind == 'authority') {
      items = sortByAuthority<AfricaItem>(items, (i) => '${i.subtitle ?? ''} ${i.tag ?? ''}');
    }
    return items.map(_entryOf).toList();
  }

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  List<_Slide> _slides() {
    final slides = <_Slide>[];
    for (final i in _itemsBy('hero')) {
      slides.add(_Slide(
        tag: i.tag ?? afRegion(_c.region),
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
        tag: afRegion(_c.region).toUpperCase(),
        title: _c.name,
        subtitle: (_t.motto ?? '').isNotEmpty ? _t.motto! : af('cap_of', {'c': _c.capital}),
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
      _hero(slides),
      _identityCard(),
      _exploreSection(),
      if (_isDrc)
        _drcAuthorities()
      else if (_show(authorities))
        _authoritiesCard(
          authorities,
          onAction: () => _go(_rdc('/mon-pays/authorities')),
          onAdd: () => _go(_rdc('/mon-pays/admin/authorities')),
        ),
      if (_isDrc) _drcNews() else if (_show(news)) _newsCard(news),
      _institutionsGrid(),
      if (_isDrc)
        _drcProvinces()
      else if (_show(provinces))
        _provincesCard(
          provinces,
          onAction: () => _go(_rdc('/mon-pays/provinces')),
          onAdd: () => _go(_rdc('/mon-pays/admin/provinces')),
        ),
      if (_isDrc) _drcCitizens() else if (_show(citizens)) _citizensCard(citizens),
      _quickAccessDock(),
      _alertsRow(),
      if (_isDrc) _drcHistorical() else if (_show(historical)) _historicalCard(historical),
      if (_show(moments)) _mediaSection('moment', af('moments'), moments),
      if (_show(videos)) _mediaSection('video', af('videos_title'), videos),
      if (_show(wonders)) _mediaSection('wonder', af('wonders'), wonders),
      if (_show(cultures)) _mediaSection('culture', af('cultures'), cultures),
      if (_show(languages)) _mediaSection('language', af('languages'), languages),
      if (_show(peoples)) _mediaSection('people', af('peoples'), peoples),
      if (_show(figures)) _figuresSection(figures),
      if (!_isDrc && !_isAdmin && !hasContent) _soonCard(),
    ];

    return afDirection(
      Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.small(
                onPressed: () => _openAdmin(),
                backgroundColor: Ad.ink,
                foregroundColor: Colors.white,
                tooltip: af('publish'),
                child: const Icon(Icons.add_rounded, size: 22),
              )
            : null,
        body: CustomScrollView(
          controller: _scrollCtrl,
          physics: const BouncingScrollPhysics(),
          slivers: [
            _topBar(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 120),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    for (var i = 0; i < sections.length; i++) ...[
                      Reveal(index: i, child: sections[i]),
                      const SizedBox(height: 22),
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

  // ─── HEADER ────────────────────────────────────────────────────────────
  SliverAppBar _topBar() {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 12,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              border: const Border(bottom: BorderSide(color: Ad.line, width: 1)),
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(afIsAr() ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                  color: Ad.ink, size: 18),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Ad.ink,
              shape: BoxShape.circle,
              border: Border.all(color: Ad.gold, width: 1.2),
            ),
            child: const Icon(Icons.public_rounded, color: Ad.gold, size: 18),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('AFRIQUE DÉCOUVERTE',
                      style: TextStyle(
                          color: Ad.ink, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
                ),
                Text(_c.name.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Ad.muted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.6)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: _switchCountry,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Ad.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_c.flag, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 5),
                  Text(widget.code,
                      style: const TextStyle(color: Ad.ink, fontSize: 11.5, fontWeight: FontWeight.w800)),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Ad.muted),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _circleBtn(Icons.notifications_none_rounded, () => _toast(af('soon'))),
          if (_isAdmin) ...[
            const SizedBox(width: 6),
            _adminMenu(),
          ],
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: Ad.line),
        ),
        child: Icon(icon, size: 17, color: Ad.ink),
      ),
    );
  }

  Widget _adminMenu() {
    return PopupMenuButton<String>(
      tooltip: af('admin_tip'),
      onSelected: (v) {
        if (v == 'africa') {
          _openAdmin();
        } else {
          _go('/mon-pays/admin');
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'africa', child: Text(af('admin_pub_for', {'c': _c.name}))),
        if (_isDrc) PopupMenuItem(value: 'drc', child: Text(af('admin_drc'))),
      ],
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Ad.goldSoft,
          border: Border.all(color: Ad.goldDeep),
        ),
        child: const Icon(Icons.admin_panel_settings_outlined, color: Ad.goldDeep, size: 17),
      ),
    );
  }

  // ─── HERO PHOTO ────────────────────────────────────────────────────────
  Widget _hero(List<_Slide> slides) {
    return _padded(
      SizedBox(
        height: 320,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _heroCtrl,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => _currentHero = i),
                itemBuilder: (_, i) => _heroSlide(slides[i]),
              ),
              PositionedDirectional(
                start: 14,
                top: 14,
                child: IgnorePointer(
                  child: AdGlass(
                    radius: 20,
                    blur: 12,
                    tintOpacity: 0.2,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_c.flag, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 7),
                        Text(afRegion(_c.region),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
              if (_isAdmin)
                PositionedDirectional(
                  end: 14,
                  top: 14,
                  child: GestureDetector(
                    onTap: () => _openAdmin(kind: 'hero'),
                    child: const AdGlass(
                      radius: 20,
                      blur: 12,
                      tintOpacity: 0.2,
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.add_photo_alternate_outlined, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              if (slides.length > 1)
                PositionedDirectional(
                  end: 18,
                  bottom: 18,
                  child: IgnorePointer(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        slides.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsetsDirectional.only(start: 4),
                          width: i == _currentHero ? 18 : 6,
                          height: 4,
                          decoration: BoxDecoration(
                            color: i == _currentHero ? Ad.gold : Colors.white.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroSlide(_Slide s) {
    final hasVideo = (s.videoUrl ?? '').trim().isNotEmpty;
    return Stack(
      fit: StackFit.expand,
      children: [
        AdPhoto(
          url: s.imageUrl,
          fallback: AdGradientBox(colors: [_t.primary, _t.night]),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Ad.ink.withOpacity(0.18), Colors.transparent, Ad.ink.withOpacity(0.9)],
              stops: const [0, 0.35, 1],
            ),
          ),
        ),
        if (hasVideo)
          const Center(
            child: AdGlass(
              radius: 32,
              blur: 10,
              tintOpacity: 0.25,
              padding: EdgeInsets.all(11),
              child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
            ),
          ),
        PositionedDirectional(
          start: 20,
          end: 64,
          bottom: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.tag.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Ad.gold, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.6),
              ),
              const SizedBox(height: 6),
              Text(
                s.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: Ad.serif,
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.12),
              ),
              if (s.subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  s.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 12.5, height: 1.3),
                ),
              ],
            ],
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
    );
  }

  // ─── IDENTITÉ DU PAYS ──────────────────────────────────────────────────
  Widget _identityCard() {
    final f = factsFor(_c, _profiles);
    final profile = _profiles[widget.code];
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');
    final name = profile?.title.isNotEmpty == true ? profile!.title : _c.name;

    Widget fact(IconData icon, String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: Ad.goldDeep),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(color: Ad.muted, fontSize: 10.5)),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Ad.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.2),
              ),
            ],
          ),
        );

    Widget divider() =>
        Container(width: 1, height: 46, margin: const EdgeInsets.symmetric(horizontal: 10), color: Ad.line);

    return _padded(
      AdCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: hasEmblem
                      ? AdPhoto(
                          url: _t.emblemUrl,
                          fit: BoxFit.contain,
                          fallback: Center(child: Text(_c.flag, style: const TextStyle(fontSize: 38))),
                        )
                      : Center(child: Text(_c.flag, style: const TextStyle(fontSize: 40))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: Ad.serif,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Ad.ink,
                            height: 1.1),
                      ),
                      const SizedBox(height: 3),
                      Text('${afRegion(_c.region)} • ${_c.code}',
                          style: const TextStyle(color: Ad.muted, fontSize: 11.5)),
                    ],
                  ),
                ),
                if (_isAdmin)
                  InkWell(
                    onTap: () => _openAdmin(kind: 'profile'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Ad.goldDeep)),
                      child: const Icon(Icons.edit_outlined, size: 15, color: Ad.goldDeep),
                    ),
                  ),
              ],
            ),
            if ((_t.motto ?? '').isNotEmpty) ...[
              const SizedBox(height: 14),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 3, color: Ad.goldDeep),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('« ${_t.motto} »',
                          style: const TextStyle(
                              fontFamily: Ad.serif,
                              color: Ad.goldDeep,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              height: 1.3)),
                    ),
                  ],
                ),
              ),
            ],
            if ((profile?.body ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(profile!.body!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Ad.text, fontSize: 12.5, height: 1.45)),
            ],
            const SizedBox(height: 16),
            const Divider(height: 1, color: Ad.line),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fact(Icons.groups_outlined, af('pop'), f.population),
                divider(),
                fact(Icons.location_city_rounded, af('cap'), f.capital),
                divider(),
                fact(Icons.translate_rounded, af('langs'), f.languages),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── EXPLOREZ LE PAYS ──────────────────────────────────────────────────
  Widget _exploreSection() {
    return KeyedSubtree(
      key: _exploreKey,
      child: _padded(
        Column(
          children: [
            AdSectionHeader(
              title: af('explore_c', {'c': _countryRef(_c)}),
              actionText: af('see_more'),
              onAction: () => openAllOfCountry(context, _c),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 14,
              crossAxisSpacing: 10,
              childAspectRatio: 0.84,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [for (final t in kCountryTiles) _exploreTile(t)],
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
      return '$first ${lines[1].trim()}';
    }
    return first;
  }

  void _openTile(HubTile t) {
    // « Institutions & Autorités » : page classée par ordre protocolaire
    if (adNorm(t.label).contains('institution')) {
      HapticFeedback.lightImpact();
      if (_isDrc) {
        _go('/mon-pays/authorities');
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => _AuthorityListPage(country: _c, theme: _t)),
        );
      }
      return;
    }
    openCountryTile(context, t, _c);
  }

  Widget _exploreTile(HubTile t) {
    return InkWell(
      onTap: () => _openTile(t),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Ad.line),
              boxShadow: Ad.shadow(0.04),
            ),
            child: Icon(AdIcons.forLabel(t.label), size: 24, color: Ad.ink),
          ),
          const SizedBox(height: 7),
          Text(
            _tileText(t.label),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Ad.text, fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.2),
          ),
        ],
      ),
    );
  }

  // ─── INSTITUTIONS ──────────────────────────────────────────────────────
  Widget _institutionsGrid() {
    // La clé française sert au filtrage des données ; le texte affiché est traduit.
    final items = <Map<String, Object>>[
      {'icon': Icons.account_balance_outlined, 'key': 'Présidence'},
      {'icon': Icons.flag_outlined, 'key': 'Gouvernement'},
      {'icon': Icons.gavel_rounded, 'key': 'Parlement'},
      {'icon': Icons.work_outline_rounded, 'key': 'Ministères'},
      {'icon': Icons.business_outlined, 'key': 'Entreprises'},
      {'icon': Icons.shield_outlined, 'key': 'Sécurité'},
    ];

    return _padded(
      _card(
        Column(
          children: [
            _sectionHeader(af('inst'), onAdd: _isAdmin ? () => _openAdmin(kind: 'institution') : null),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final it = items[i];
                final key = it['key'] as String;
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _InstitutionPage(country: _c, category: key, theme: _t),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Ad.line),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(it['icon'] as IconData, color: Ad.ink, size: 22),
                        const SizedBox(height: 8),
                        Text(
                          afOr('inst_$key', key),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Ad.ink, fontSize: 11.5, fontWeight: FontWeight.w700),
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
      {'icon': Icons.play_circle_outline_rounded, 'label': af('videos'), 'run': () => open(af('videos_title'), ['video'])},
      {'icon': Icons.folder_open_outlined, 'label': af('documents'), 'run': () => open(af('docs_title'), ['info', 'visa'])},
      {'icon': Icons.gavel_rounded, 'label': af('laws'), 'run': () => _go(_rdc('/mon-pays/laws'))},
      {'icon': Icons.campaign_outlined, 'label': af('participate'), 'run': () => _toast(af('soon'))},
    ];

    return _padded(
      Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: items[i]['run'] as VoidCallback,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Ad.line),
                    boxShadow: Ad.shadow(0.03),
                  ),
                  child: Column(
                    children: [
                      Icon(items[i]['icon'] as IconData, color: Ad.ink, size: 22),
                      const SizedBox(height: 7),
                      Text(
                        items[i]['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Ad.ink, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── PERSONNE RECHERCHÉE ───────────────────────────────────────────────
  Widget _alertsRow() {
    return _padded(
      InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => _WantedPage(country: _c, theme: _t)),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Ad.red.withOpacity(0.35)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Ad.red.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.warning_amber_rounded, color: Ad.red, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(af('wanted'),
                        style: const TextStyle(color: Ad.red, fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(af('wanted_sub'), style: const TextStyle(color: Ad.muted, fontSize: 11.5)),
                  ],
                ),
              ),
              Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: Ad.red),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // HAUTES AUTORITÉS — classement hiérarchique, sans numéros
  // ═══════════════════════════════════════════════════════════════════════
  Widget _authoritiesCard(List<_Entry> list, {String? firstTag, VoidCallback? onAction, VoidCallback? onAdd}) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              af('auth'),
              subtitle: af('auth_sub'),
              actionText: af('directory'),
              onTap: onAction ?? () => _showAll(af('auth'), list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'authority')) : null,
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              AdEmpty(message: af('auth_none'), icon: Icons.account_balance_outlined)
            else
              _authoritiesBlock(list, firstTag),
          ],
        ),
      ),
    );
  }

  Widget _authoritiesBlock(List<_Entry> list, String? firstTag) {
    final first = list.first;
    final others = list.skip(1).take(3).toList();
    final isHead = authorityRank('${first.subtitle ?? ''} ${first.tag ?? ''}') == 1;
    final tag = isHead ? (firstTag ?? af('head_state')) : (first.tag ?? af('high_auth'));
    final accent = isHead ? Ad.red : Ad.line;

    return Column(
      children: [
        InkWell(
          onTap: first.onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent, width: isHead ? 1.8 : 1.2),
              boxShadow: Ad.shadow(0.05),
            ),
            child: Row(
              children: [
                AdPortrait(
                  url: first.imageUrl,
                  name: first.title,
                  size: 96,
                  ringColor: isHead ? Ad.red : Ad.goldSoft,
                  ringWidth: 2.5,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                            color: isHead ? Ad.red : Ad.ink, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          tag.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.8),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        first.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: Ad.serif,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Ad.ink,
                            height: 1.15),
                      ),
                      if (first.subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(first.subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: Ad.muted, height: 1.25)),
                      ],
                    ],
                  ),
                ),
                Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    color: Ad.muted, size: 22),
              ],
            ),
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in others)
                Expanded(
                  child: InkWell(
                    onTap: e.onTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Column(
                        children: [
                          AdPortrait(url: e.imageUrl, name: e.title, size: 68, ringColor: Ad.goldSoft),
                          const SizedBox(height: 9),
                          Text(
                            e.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 12, color: Ad.ink, fontWeight: FontWeight.w700, height: 1.2),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            e.subtitle ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10.5, color: Ad.muted, height: 1.25),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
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
              af('news'),
              actionText: af('read_all'),
              onTap: onAction ?? () => _showAll(af('news'), list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'news')) : null,
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              AdEmpty(message: af('news_none'), icon: Icons.newspaper_outlined)
            else
              SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return AdPhotoCard(
                      width: 232,
                      imageUrl: e.imageUrl,
                      title: e.title,
                      tag: e.tag,
                      titleSize: 14,
                      titleLines: 3,
                      fallbackIcon: Icons.newspaper_outlined,
                      onTap: e.onTap,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Provinces ─────────────────────────────────────────────────────────
  Widget _provincesCard(List<_Entry> list, {VoidCallback? onAction, VoidCallback? onAdd}) {
    return _padded(
      _card(
        Column(
          children: [
            _sectionHeader(
              af('prov'),
              actionText: af('map'),
              onTap: onAction ?? () => _showAll(af('prov'), list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'province')) : null,
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              AdEmpty(message: af('prov_none'), icon: Icons.map_outlined)
            else
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    final code = (e.tag ?? e.title).trim();
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 176,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Ad.line),
                        ),
                        child: Row(
                          children: [
                            AdPortrait(
                              url: e.imageUrl,
                              name: code,
                              size: 44,
                              fit: BoxFit.contain,
                              ringColor: Ad.line,
                              ringWidth: 1.2,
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
                                        color: Ad.ink, fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(e.subtitle ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Ad.muted, fontSize: 10.5)),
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
    final name = title ?? af('pride');
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              name,
              subtitle: af('pride_sub'),
              actionText: af('all_profiles'),
              onTap: onAction ?? () => _showAll(name, list),
              onAdd: _isAdmin ? (onAdd ?? () => _openAdmin(kind: 'citizen')) : null,
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              AdEmpty(message: af('profile_none'), icon: Icons.groups_outlined)
            else
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        e.onTap?.call();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 78,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AdPortrait(url: e.imageUrl, name: e.title, size: 62, ringColor: Ad.goldDeep, ringWidth: 1.6),
                            const SizedBox(height: 7),
                            Text(e.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Ad.ink, fontSize: 11, fontWeight: FontWeight.w700)),
                            Text(e.subtitle ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 9.5, color: Ad.goldDeep, fontWeight: FontWeight.w600)),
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
              af('hist'),
              subtitle: af('hist_sub'),
              actionText: af('explore'),
              onTap: () => _showAll(af('hist'), list),
              onAdd: _isAdmin ? () => _openAdmin(kind: 'historical') : null,
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              AdEmpty(message: af('hist_none'), icon: Icons.history_edu_outlined)
            else
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 104,
                        child: Column(
                          children: [
                            AdPortrait(url: e.imageUrl, name: e.title, size: 82, ringColor: Ad.goldSoft),
                            const SizedBox(height: 8),
                            Text(e.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Ad.ink, fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
                            const SizedBox(height: 2),
                            Text(e.subtitle ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Ad.goldDeep, fontSize: 10.5, fontWeight: FontWeight.w600)),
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
      loading: () => _padded(_card(const AdSkeleton(190))),
      error: (_, __) => _padded(_card(_errorState(af('load_err'), () => ref.invalidate(topAuthoritiesProvider)))),
      data: (authorities) {
        final sorted = sortByAuthority(authorities, (a) => a.title);
        final entries = sorted
            .map((a) => _Entry(
                  id: '${a.id}',
                  title: '${a.name}',
                  subtitle: a.title == null ? null : adTitleCase('${a.title}'),
                  imageUrl: a.imageUrl,
                  onTap: () => _go('/mon-pays/authorities/${a.id}'),
                ))
            .toList();
        return _authoritiesCard(
          entries,
          firstTag: af('head_drc'),
          onAction: () => _go('/mon-pays/authorities'),
          onAdd: () => _go('/mon-pays/admin/authorities'),
        );
      },
    );
  }

  Widget _drcNews() {
    final async = ref.watch(newsProvider);
    return async.when(
      loading: () => _padded(_card(const AdSkeleton(200))),
      error: (e, _) => _padded(_card(_errorState(af('load_err_news'), () => ref.invalidate(newsProvider)))),
      data: (articles) {
        final entries = articles
            .map((a) => _Entry(
                  id: '${a.id}',
                  title: '${a.title}',
                  imageUrl: a.coverImageUrl,
                  tag: a.publishedAt != null ? afDate(a.publishedAt!) : null,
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
      loading: () => _padded(_card(const AdSkeleton(70))),
      error: (e, st) => _padded(_card(_errorState(
        _isAdmin ? 'Provinces : ${e.runtimeType} — $e' : af('load_err'),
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
      loading: () => _padded(_card(const AdSkeleton(112))),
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
              subtitle: l10n.t('mon_pays_figures_subtitle'),
              actionText: l10n.t('mon_pays_figures_explore'),
              onTap: () => _go(MonPaysRoutes.historicalFigures),
              onAdd: _isAdmin ? () => _go('/mon-pays/admin') : null,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 150,
              child: async.when(
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => Container(
                    width: 110,
                    decoration: BoxDecoration(color: Ad.mist, borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                error: (_, __) => Center(
                  child: TextButton.icon(
                    onPressed: () => ref.invalidate(historicalFiguresProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(l10n.t('common_retry'), style: const TextStyle(fontSize: 12)),
                  ),
                ),
                data: (figures) {
                  if (figures.isEmpty) {
                    return Center(
                      child: Text(l10n.t('mon_pays_figures_empty'),
                          style: const TextStyle(color: Ad.muted, fontSize: 12.5)),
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
            const SizedBox(height: 14),
            if (items.isEmpty)
              AdEmpty(
                message: af('none_pub'),
                icon: AdIcons.forLabel(title),
                actionLabel: _isAdmin ? af('publish') : null,
                onAction: _isAdmin ? () => _openAdmin(kind: kind) : null,
              )
            else
              SizedBox(
                height: 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _itemCard(items[i], i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(AfricaItem m, int index) {
    return AdPhotoCard(
      width: 216,
      imageUrl: m.thumbnailUrl,
      title: m.title,
      subtitle: m.subtitle,
      tag: m.tag,
      hasVideo: m.hasVideo,
      fallback: index.isEven ? _t.gradient : [_t.night, _t.primary],
      fallbackIcon: AdIcons.forLabel(m.kind),
      onTap: () => _showDetail(m),
    );
  }

  Widget _figuresSection(List<AfricaItem> figures) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(af('figures'), onAdd: _isAdmin ? () => _openAdmin(kind: 'figure') : null),
            const SizedBox(height: 14),
            if (figures.isEmpty)
              AdEmpty(
                message: af('fig_none'),
                icon: Icons.history_edu_outlined,
                actionLabel: _isAdmin ? af('publish') : null,
                onAction: _isAdmin ? () => _openAdmin(kind: 'figure') : null,
              )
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
                    return InkWell(
                      onTap: () => _showDetail(f),
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            AdPortrait(url: f.imageUrl, name: f.title, size: 66, ringColor: Ad.goldSoft),
                            const SizedBox(height: 7),
                            Text(f.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 11.5, fontWeight: FontWeight.w700, color: Ad.ink, height: 1.2)),
                            Text(f.subtitle ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10, color: Ad.muted)),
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
              decoration: const BoxDecoration(color: Ad.goldSoft, shape: BoxShape.circle),
              child: const Icon(Icons.hourglass_empty_rounded, color: Ad.goldDeep, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                af('soon_card', {'c': _countryRef(_c)}),
                style: const TextStyle(color: Ad.muted, fontSize: 12.5, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── UTILITAIRES ───────────────────────────────────────────────────────
  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  Widget _card(Widget child) => AdCard(child: child);

  Widget _sectionHeader(
    String title, {
    String? subtitle,
    String? actionText,
    VoidCallback? onTap,
    VoidCallback? onAdd,
  }) {
    return AdSectionHeader(
      title: title,
      subtitle: subtitle,
      actionText: actionText,
      onAction: onTap,
      onAdd: onAdd,
    );
  }

  Widget _errorState(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Ad.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, color: Ad.danger, size: 30),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Ad.danger, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 15),
            label: Text(af('retry'), style: const TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ad.danger,
              side: const BorderSide(color: Ad.danger),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PAGE « INSTITUTIONS & AUTORITÉS » — classée par ordre protocolaire
// ============================================================================
class _AuthorityListPage extends ConsumerWidget {
  final Country country;
  final CountryTheme theme;
  const _AuthorityListPage({required this.country, required this.theme});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];

    final authorities = sortByAuthority<AfricaItem>(
      all.where((i) => i.kind == 'authority' && i.countryCode == country.code),
      (i) => '${i.subtitle ?? ''} ${i.tag ?? ''}',
    );
    final institutions = all.where((i) => i.kind == 'institution' && i.countryCode == country.code).toList();

    void detail(AfricaItem it) => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => ItemDetailSheet(item: it, theme: theme, onOpenCountry: (_) {}),
        );

    Widget label(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
          child: Text(t,
              style: const TextStyle(
                  fontFamily: Ad.serif, fontSize: 18, fontWeight: FontWeight.w700, color: Ad.ink)),
        );

    Widget tile(AfricaItem it) {
      final subtitle = it.kind == 'authority' ? adTitleCase(it.subtitle) : (it.subtitle ?? '');
      final head = it.kind == 'authority' && authorityRank('${it.subtitle ?? ''} ${it.tag ?? ''}') == 1;
      return InkWell(
        onTap: () => detail(it),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: head ? Ad.red : Ad.line, width: head ? 1.8 : 1),
            boxShadow: Ad.shadow(0.04),
          ),
          child: Row(
            children: [
              AdPortrait(
                url: it.thumbnailUrl,
                name: it.title,
                size: head ? 72 : 58,
                ringColor: head ? Ad.red : Ad.goldSoft,
                ringWidth: head ? 2.4 : 2,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (head)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: Ad.red, borderRadius: BorderRadius.circular(6)),
                        child: Text(af('head_state'),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                      ),
                    Text(it.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Ad.ink, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.2)),
                    if (subtitle.isNotEmpty)
                      Text(subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Ad.muted, fontSize: 12)),
                  ],
                ),
              ),
              Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: Ad.muted),
            ],
          ),
        ),
      );
    }

    return afDirection(
      Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Ad.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(af('inst_auth_title', {'c': country.name}),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: Ad.ink,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: Text(af('add'), style: const TextStyle(fontWeight: FontWeight.w800)),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AdminSheet(initialKind: 'authority', initialCountry: country.code),
                ),
              )
            : null,
        body: (authorities.isEmpty && institutions.isEmpty)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(
                    isAdmin ? af('inst_empty_admin') : af('inst_empty_user'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Ad.muted, fontSize: 13, height: 1.4),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                children: [
                  if (authorities.isNotEmpty) ...[
                    label(af('auth')),
                    for (final a in authorities) tile(a),
                  ],
                  if (institutions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    label(af('inst')),
                    for (final i in institutions) tile(i),
                  ],
                ],
              ),
      ),
    );
  }
}

// ============================================================================
// PAGE « PERSONNE RECHERCHÉE »
// Lit les contenus du pays de type `wanted`, ou `info` avec l'étiquette
// « RECHERCHÉ ». Publication : bouton Ajouter (admin).
// ============================================================================
class _WantedPage extends ConsumerWidget {
  final Country country;
  final CountryTheme theme;
  const _WantedPage({required this.country, required this.theme});

  bool _isWanted(AfricaItem i) {
    if (i.countryCode != country.code) return false;
    if (i.kind == 'wanted') return true;
    return i.kind == 'info' && adNorm(i.tag ?? '').contains('recherch');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    final items = all.where(_isWanted).toList();

    return afDirection(
      Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Ad.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(af('wanted_title', {'c': country.name}),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: Ad.red,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: Text(af('add'), style: const TextStyle(fontWeight: FontWeight.w800)),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AdminSheet(initialKind: 'info', initialCountry: country.code),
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
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Ad.red.withOpacity(0.08), shape: BoxShape.circle),
                        child: const Icon(Icons.verified_user_outlined, color: Ad.red, size: 34),
                      ),
                      const SizedBox(height: 14),
                      Text(af('wanted_none'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Ad.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        isAdmin ? af('wanted_admin') : af('wanted_user'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Ad.muted, fontSize: 12.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final it = items[i];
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Ad.red.withOpacity(0.35)),
                        boxShadow: Ad.shadow(0.04),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox(
                              width: 72,
                              height: 82,
                              child: AdPhoto(
                                url: it.thumbnailUrl,
                                alignment: Alignment.topCenter,
                                fallback: const AdGradientBox(icon: Icons.person_search_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: Ad.red, borderRadius: BorderRadius.circular(6)),
                                  child: Text(af('wanted_badge'),
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                                ),
                                const SizedBox(height: 6),
                                Text(it.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Ad.ink, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.2)),
                                if (it.subtitle != null)
                                  Text(it.subtitle!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Ad.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: Ad.muted),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ============================================================================
// PAGE D'UNE CATÉGORIE D'INSTITUTIONS (Présidence, Gouvernement, …)
// `category` = clé française (sert au filtrage) ; le titre affiché est traduit.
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
    final shown = afOr('inst_$category', category);

    return afDirection(
      Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Ad.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text('$shown • ${country.name}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: Ad.ink,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: Text(af('add'), style: const TextStyle(fontWeight: FontWeight.w800)),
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
                      Text(country.flag, style: const TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text(
                        isAdmin
                            ? af('cat_empty_admin', {'t': category})
                            : af('cat_empty_user', {'t': shown}),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Ad.muted, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final it = items[i];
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Ad.line),
                        boxShadow: Ad.shadow(0.04),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: AdPhoto(
                                url: it.thumbnailUrl,
                                fallback: AdGradientBox(colors: theme.gradient, icon: Icons.account_balance_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(it.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, color: Ad.ink, fontSize: 13.5, height: 1.2)),
                                if (it.subtitle != null)
                                  Text(it.subtitle!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Ad.muted, fontSize: 11.5)),
                              ],
                            ),
                          ),
                          Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: Ad.muted),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
