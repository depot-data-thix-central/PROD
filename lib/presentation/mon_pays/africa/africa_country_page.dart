// lib/presentation/mon_pays/africa/africa_country_page.dart
//
// AFRIQUE DÉCOUVERTE v11.1 : PAGE D'UN PAYS COMPACTE (THIX HUB)
// fr · en · sw · ar selon la langue du système (arabe en lecture RTL)
// • Fond sable, motifs africains, kente, savane et animaux en CustomPainter
// • Glassmorphism, couleurs institutionnelles, icônes réduites
// • Hautes Autorités : classement hiérarchique, sans numéros, Chef de l'État en rouge
// • Institutions & Autorités : page triée par rang
// • Personne recherchée : page fonctionnelle
// • Lois / Annuaire / Provinces + admin : pages RDC (route + ?country=CODE)

import 'dart:async';
import 'dart:math' as math;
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

// ============================================================================
// PALETTE THIX HUB
// ============================================================================
class _Cp {
  const _Cp._();

  static const Color bg = Color(0xFFF3EAD8);
  static const Color bgSoft = Color(0xFFFBF6EA);
  static const Color ink = Color(0xFF0B211B);
  static const Color emerald = Color(0xFF0E5B3F);
  static const Color emeraldLight = Color(0xFF15946B);
  static const Color gold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFE8C766);
  static const Color terracotta = Color(0xFFC75B39);
  static const Color ochre = Color(0xFFD98E32);
  static const Color indigo = Color(0xFF1E3A5F);
  static const Color line = Color(0xFFE4D5B8);
  static const Color muted = Color(0xFF6F7A72);

  // Couleur unique (équivalent de deep[1]) pour les icônes et textes dorés.
  // Nécessaire car deep est une List<Color>, pas une Color.
  static const Color deepGold = Color(0xFF9A650F);

  static const List<List<Color>> gradients = [
    [Color(0xFF0E5B3F), Color(0xFF15946B)],
    [Color(0xFF8A5A12), Color(0xFFD98E32)],
    [Color(0xFF9C3D24), Color(0xFFC75B39)],
    [Color(0xFF162E4D), Color(0xFF2C5F8A)],
    [Color(0xFF0B211B), Color(0xFF24584A)],
    [Color(0xFF5B2A4A), Color(0xFF9C4A6E)],
  ];

  static const List<Color> soft = [
    Color(0xFFE1F0E7),
    Color(0xFFF7EAD2),
    Color(0xFFF9E3D8),
    Color(0xFFE2EAF3),
    Color(0xFFE8E4D8),
    Color(0xFFF3E2EC),
  ];

  static const List<Color> deep = [
    Color(0xFF0E5B3F),
    Color(0xFF9A650F),
    Color(0xFFB04A2C),
    Color(0xFF1E3A5F),
    Color(0xFF14342A),
    Color(0xFF7A3358),
  ];
}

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

Widget _kenteStripWidget() {
  return ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(
      width: double.infinity,
      height: 8,
      child: CustomPaint(painter: _KentePainter()),
    ),
  );
}

class _AfricanBackground extends StatelessWidget {
  final Widget child;
  const _AfricanBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_Cp.bg, _Cp.bgSoft, _Cp.bg],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _MotifPainter(
                _Cp.terracotta.withOpacity(0.075),
                _Cp.emerald.withOpacity(0.055),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: -14,
          top: 430,
          child: IgnorePointer(
            child: SizedBox(
              width: 72,
              height: 106,
              child: CustomPaint(
                painter: _AnimalPainter(
                  1,
                  _Cp.terracotta.withOpacity(0.10),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: -22,
          bottom: 44,
          child: IgnorePointer(
            child: SizedBox(
              width: 120,
              height: 80,
              child: CustomPaint(
                painter: _AnimalPainter(
                  0,
                  _Cp.emerald.withOpacity(0.085),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// ============================================================================
// PAGE PAYS
// ============================================================================
class AfricaCountryPage extends ConsumerStatefulWidget {
  final String code;
  const AfricaCountryPage({super.key, required this.code});

  @override
  ConsumerState<AfricaCountryPage> createState() =>
      _AfricaCountryPageState();
}

class _AfricaCountryPageState extends ConsumerState<AfricaCountryPage>
    with WidgetsBindingObserver {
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
  String _rdc(String path) =>
      _isDrc ? path : '$path?country=${widget.code}';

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
      if (_heroCtrl.hasClients &&
          !_isBackgrounded &&
          mounted &&
          _slideCount > 1) {
        _currentHero = (_currentHero + 1) % _slideCount;
        _heroCtrl.animateToPage(
          _currentHero,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  // ==========================================================================
  // ACTIONS
  // ==========================================================================
  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
        backgroundColor: error ? Ad.danger : _Cp.ink,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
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
      builder: (_) => AdminSheet(
        initialKind: kind,
        initialCountry: widget.code,
      ),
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
    if (res == null || res.isEmpty || res == widget.code || !mounted) {
      return;
    }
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
      builder: (_) => ItemDetailSheet(
        item: item,
        theme: _t,
        onOpenCountry: (_) {},
      ),
    );
  }

  void _showAll(String title, List<_Entry> list) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => afDirection(
        DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: _Cp.bgSoft,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _Cp.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 11),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: Ad.serif,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _Cp.ink,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _kenteStripWidget(),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: _Cp.line),
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return ListTile(
                        leading: AdPortrait(
                          url: e.imageUrl,
                          name: e.title,
                          size: 42,
                        ),
                        title: Text(
                          e.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _Cp.ink,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: e.subtitle != null
                            ? Text(
                                e.subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _Cp.muted,
                                  fontSize: 11.5,
                                ),
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(sheetCtx);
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

  // ==========================================================================
  // DONNÉES
  // ==========================================================================
  List<AfricaItem> _itemsBy(String kind) {
    return _all
        .where((i) => i.kind == kind && i.countryCode == widget.code)
        .toList();
  }

  _Entry _entryOf(AfricaItem i) {
    return _Entry(
      id: i.id,
      title: i.title,
      subtitle: i.kind == 'authority' && i.subtitle != null
          ? adTitleCase(i.subtitle)
          : i.subtitle,
      imageUrl: i.thumbnailUrl,
      tag: i.tag ??
          (i.kind == 'news' && i.createdAt != null
              ? afDate(i.createdAt!)
              : null),
      onTap: () => _showDetail(i),
    );
  }

  List<_Entry> _entries(String kind) {
    var items = _itemsBy(kind);
    if (kind == 'authority') {
      items = sortByAuthority<AfricaItem>(
        items,
        (i) => '${i.subtitle ?? ''} ${i.tag ?? ''}',
      );
    }
    return items.map(_entryOf).toList();
  }

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  List<_Slide> _slides() {
    final slides = <_Slide>[];
    for (final i in _itemsBy('hero')) {
      slides.add(
        _Slide(
          tag: i.tag ?? afRegion(_c.region),
          title: i.title,
          subtitle: i.subtitle ?? '',
          imageUrl: i.thumbnailUrl,
          videoUrl: i.videoUrl,
          item: i,
        ),
      );
    }
    if (_isDrc) {
      final banners =
          ref.watch(heroBannersProvider).valueOrNull ??
              const <HeroBanner>[];
      for (final b in banners) {
        slides.add(
          _Slide(
            tag: b.tag ?? 'RDC',
            title: b.title ?? '',
            subtitle: b.subtitle ?? '',
            imageUrl: b.imageUrl,
          ),
        );
      }
    }
    if (slides.isEmpty) {
      slides.add(
        _Slide(
          tag: afRegion(_c.region).toUpperCase(),
          title: _c.name,
          subtitle: (_t.motto ?? '').isNotEmpty
              ? _t.motto!
              : af('cap_of', {'c': _c.capital}),
        ),
      );
    }
    return slides;
  }

  // ==========================================================================
  // BUILD
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ??
        const <AfricaItem>[];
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
      authorities,
      news,
      provinces,
      citizens,
      historical,
      moments,
      videos,
      wonders,
      cultures,
      languages,
      peoples,
      figures,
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
      if (_isDrc)
        _drcNews()
      else if (_show(news))
        _newsCard(news),
      _institutionsGrid(),
      if (_isDrc)
        _drcProvinces()
      else if (_show(provinces))
        _provincesCard(
          provinces,
          onAction: () => _go(_rdc('/mon-pays/provinces')),
          onAdd: () => _go(_rdc('/mon-pays/admin/provinces')),
        ),
      if (_isDrc)
        _drcCitizens()
      else if (_show(citizens))
        _citizensCard(citizens),
      _quickAccessDock(),
      _alertsRow(),
      _africanDivider(),
      if (_isDrc)
        _drcHistorical()
      else if (_show(historical))
        _historicalCard(historical),
      if (_show(moments))
        _mediaSection('moment', af('moments'), moments),
      if (_show(videos))
        _mediaSection('video', af('videos_title'), videos),
      if (_show(wonders))
        _mediaSection('wonder', af('wonders'), wonders),
      if (_show(cultures))
        _mediaSection('culture', af('cultures'), cultures),
      if (_show(languages))
        _mediaSection('language', af('languages'), languages),
      if (_show(peoples))
        _mediaSection('people', af('peoples'), peoples),
      if (_show(figures)) _figuresSection(figures),
      if (!_isDrc && !_isAdmin && !hasContent) _soonCard(),
    ];

    return afDirection(
      Scaffold(
        backgroundColor: _Cp.bg,
        extendBodyBehindAppBar: true,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.small(
                onPressed: () => _openAdmin(),
                backgroundColor: _Cp.emerald,
                foregroundColor: Colors.white,
                tooltip: af('publish'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.add_rounded, size: 20),
              )
            : null,
        body: _AfricanBackground(
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _topBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 110),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      for (var i = 0; i < sections.length; i++) ...[
                        Reveal(index: i, child: sections[i]),
                        const SizedBox(height: 15),
                      ],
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

  // ==========================================================================
  // HEADER GLASS
  // ==========================================================================
  SliverAppBar _topBar() {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      titleSpacing: 10,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: _Cp.bgSoft.withOpacity(0.88),
              border: const Border(
                bottom: BorderSide(color: _Cp.line, width: 1),
              ),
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
              padding: const EdgeInsets.all(6),
              child: Icon(
                afIsAr()
                    ? Icons.arrow_forward_ios_rounded
                    : Icons.arrow_back_ios_new_rounded,
                color: _Cp.ink,
                size: 17,
              ),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_Cp.emerald, _Cp.ink],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: _Cp.goldLight, width: 1.2),
            ),
            child: const Icon(
              Icons.public_rounded,
              color: _Cp.goldLight,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'AFRIQUE DÉCOUVERTE',
                    style: TextStyle(
                      color: _Cp.ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                Text(
                  _c.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _Cp.terracotta,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: _switchCountry,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: _Cp.soft[0],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _Cp.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_c.flag, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 5),
                  Text(
                    widget.code,
                    style: const TextStyle(
                      color: _Cp.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 15,
                    color: _Cp.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _circleBtn(
            Icons.notifications_none_rounded,
            () => _toast(af('soon')),
          ),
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
          color: Colors.white.withOpacity(0.92),
          border: Border.all(color: _Cp.line),
        ),
        child: Icon(icon, size: 16, color: _Cp.ink),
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
        PopupMenuItem(
          value: 'africa',
          child: Text(af('admin_pub_for', {'c': _c.name})),
        ),
        if (_isDrc)
          PopupMenuItem(value: 'drc', child: Text(af('admin_drc'))),
      ],
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _Cp.soft[1],
          border: Border.all(color: _Cp.gold),
        ),
        child: const Icon(
          Icons.admin_panel_settings_outlined,
          color: _Cp.deepGold,
          size: 16,
        ),
      ),
    );
  }

  // ==========================================================================
  // HERO PHOTO COMPACT
  // ==========================================================================
  Widget _hero(List<_Slide> slides) {
    return _padded(
      SizedBox(
        height: 292,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _heroCtrl,
                itemCount: slides.length,
                onPageChanged: (i) =>
                    setState(() => _currentHero = i),
                itemBuilder: (_, i) => _heroSlide(slides[i]),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _MotifPainter(
                      Colors.white.withOpacity(0.055),
                      _Cp.goldLight.withOpacity(0.045),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 64,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter:
                        _SavannaPainter(Colors.black.withOpacity(0.28)),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 12,
                top: 12,
                child: IgnorePointer(
                  child: AdGlass(
                    radius: 19,
                    blur: 12,
                    tintOpacity: 0.20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _c.flag,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          afRegion(_c.region),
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
              ),
              if (_isAdmin)
                PositionedDirectional(
                  end: 12,
                  top: 12,
                  child: GestureDetector(
                    onTap: () => _openAdmin(kind: 'hero'),
                    child: const AdGlass(
                      radius: 19,
                      blur: 12,
                      tintOpacity: 0.20,
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.add_photo_alternate_outlined,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ),
              if (slides.length > 1)
                PositionedDirectional(
                  end: 16,
                  bottom: 16,
                  child: IgnorePointer(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        slides.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin:
                              const EdgeInsetsDirectional.only(start: 4),
                          width: i == _currentHero ? 18 : 6,
                          height: 4,
                          decoration: BoxDecoration(
                            color: i == _currentHero
                                ? _Cp.goldLight
                                : Colors.white.withOpacity(0.55),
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
              colors: [
                _Cp.ink.withOpacity(0.20),
                Colors.transparent,
                _Cp.ink.withOpacity(0.92),
              ],
              stops: const [0, 0.35, 1],
            ),
          ),
        ),
        if (hasVideo)
          const Center(
            child: AdGlass(
              radius: 30,
              blur: 10,
              tintOpacity: 0.25,
              padding: EdgeInsets.all(9),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        PositionedDirectional(
          start: 18,
          end: 60,
          bottom: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.tag.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _Cp.goldLight,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                s.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: Ad.serif,
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                ),
              ),
              if (s.subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  s.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontSize: 12,
                    height: 1.3,
                  ),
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

  // ==========================================================================
  // IDENTITÉ DU PAYS
  // ==========================================================================
  Widget _identityCard() {
    final f = factsFor(_c, _profiles);
    final profile = _profiles[widget.code];
    final hasEmblem = (_t.emblemUrl ?? '').startsWith('http');
    final name =
        profile?.title.isNotEmpty == true ? profile!.title : _c.name;

    Widget fact(
      IconData icon,
      String label,
      String value,
      int index,
    ) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _Cp.soft[index % _Cp.soft.length],
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                icon,
                size: 15,
                color: _Cp.deep[index % _Cp.deep.length],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: _Cp.muted, fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _Cp.ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ],
        ),
      );
    }

    Widget divider() {
      return Container(
        width: 1,
        height: 52,
        margin: const EdgeInsets.symmetric(horizontal: 9),
        color: _Cp.line,
      );
    }

    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kenteStripWidget(),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [_Cp.emerald, _Cp.gold, _Cp.terracotta],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: hasEmblem
                        ? ClipOval(
                            child: AdPhoto(
                              url: _t.emblemUrl,
                              fit: BoxFit.contain,
                              fallback: Center(
                                child: Text(
                                  _c.flag,
                                  style: const TextStyle(fontSize: 30),
                                ),
                              ),
                            ),
                          )
                        : Text(
                            _c.flag,
                            style: const TextStyle(fontSize: 31),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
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
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: _Cp.ink,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${afRegion(_c.region)} • ${_c.code}',
                        style: const TextStyle(
                          color: _Cp.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
                        color: _Cp.soft[1],
                        shape: BoxShape.circle,
                        border: Border.all(color: _Cp.gold),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: _Cp.deepGold,
                      ),
                    ),
                  ),
              ],
            ),
            if ((_t.motto ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 3,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_Cp.emerald, _Cp.gold, _Cp.terracotta],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '« ${_t.motto} »',
                        style: const TextStyle(
                          fontFamily: Ad.serif,
                          color: _Cp.emerald,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if ((profile?.body ?? '').isNotEmpty) ...[
              const SizedBox(height: 11),
              Text(
                profile!.body!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _Cp.ink,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1, color: _Cp.line),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fact(Icons.groups_outlined, af('pop'), f.population, 0),
                divider(),
                fact(
                  Icons.location_city_rounded,
                  af('cap'),
                  f.capital,
                  1,
                ),
                divider(),
                fact(Icons.translate_rounded, af('langs'), f.languages, 3),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // EXPLOREZ LE PAYS : icônes compactes colorées
  // ==========================================================================
  Widget _exploreSection() {
    return KeyedSubtree(
      key: _exploreKey,
      child: _padded(
        Column(
          children: [
            _sectionHeader(
              af('explore_c', {'c': _countryRef(_c)}),
              actionText: af('see_more'),
              onTap: () => openAllOfCountry(context, _c),
            ),
            const SizedBox(height: 11),
            GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 11,
              crossAxisSpacing: 8,
              childAspectRatio: 0.82,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < kCountryTiles.length; i++)
                  _exploreTile(kCountryTiles[i], i),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _tileText(String label) {
    final lines = label.split('\n');
    final first =
        lines.first.replaceAll(RegExp(r'\s*&\s*$'), '').trim();
    if (lines.length > 1 &&
        !lines[1].trimLeft().startsWith('&')) {
      return '$first ${lines[1].trim()}';
    }
    return first;
  }

  void _openTile(HubTile t) {
    if (adNorm(t.label).contains('institution')) {
      HapticFeedback.lightImpact();
      if (_isDrc) {
        _go('/mon-pays/authorities');
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                _AuthorityListPage(country: _c, theme: _t),
          ),
        );
      }
      return;
    }
    openCountryTile(context, t, _c);
  }

  Widget _exploreTile(HubTile t, int index) {
    return InkWell(
      onTap: () => _openTile(t),
      borderRadius: BorderRadius.circular(15),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _Cp.soft[index % _Cp.soft.length],
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _Cp.line),
            ),
            child: Icon(
              AdIcons.forLabel(t.label),
              size: 20,
              color: _Cp.deep[index % _Cp.deep.length],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _tileText(t.label),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _Cp.ink,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // INSTITUTIONS : cartes gradient compactes
  // ==========================================================================
  Widget _institutionsGrid() {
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
            _sectionHeader(
              af('inst'),
              onAdd: _isAdmin
                  ? () => _openAdmin(kind: 'institution')
                  : null,
            ),
            const SizedBox(height: 11),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.22,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final it = items[i];
                final key = it['key'] as String;
                final colors =
                    _Cp.gradients[i % _Cp.gradients.length];
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _InstitutionPage(
                          country: _c,
                          category: key,
                          theme: _t,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: colors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(
                        children: [
                          PositionedDirectional(
                            end: -16,
                            top: -16,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.13),
                              ),
                            ),
                          ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withOpacity(0.18),
                                      borderRadius:
                                          BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white
                                            .withOpacity(0.28),
                                      ),
                                    ),
                                    child: Icon(
                                      it['icon'] as IconData,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    afOr('inst_$key', key),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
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

  // ==========================================================================
  // ACCÈS RAPIDES COMPACTS
  // ==========================================================================
  Widget _quickAccessDock() {
    void open(String title, List<String> kinds) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AfricaListPage(
            title: title,
            kinds: kinds,
            countryCode: widget.code,
          ),
        ),
      );
    }

    final items = <Map<String, Object?>>[
      {
        'icon': Icons.play_circle_outline_rounded,
        'label': af('videos'),
        'run': () => open(af('videos_title'), ['video']),
      },
      {
        'icon': Icons.folder_open_outlined,
        'label': af('documents'),
        'run': () => open(af('docs_title'), ['info', 'visa']),
      },
      {
        'icon': Icons.gavel_rounded,
        'label': af('laws'),
        'run': () => _go(_rdc('/mon-pays/laws')),
      },
      {
        'icon': Icons.campaign_outlined,
        'label': af('participate'),
        'run': () => _toast(af('soon')),
      },
    ];

    return _padded(
      Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 9),
            Expanded(
              child: InkWell(
                onTap: items[i]['run'] as VoidCallback,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _Cp.line),
                    boxShadow: Ad.shadow(0.03),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _Cp.soft[i % _Cp.soft.length],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          items[i]['icon'] as IconData,
                          color: _Cp.deep[i % _Cp.deep.length],
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        items[i]['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _Cp.ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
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

  // ==========================================================================
  // PERSONNE RECHERCHÉE
  // ==========================================================================
  Widget _alertsRow() {
    return _padded(
      InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _WantedPage(country: _c, theme: _t),
            ),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Ad.red.withOpacity(0.35)),
            boxShadow: Ad.shadow(0.03),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Ad.red.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Ad.red,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      af('wanted'),
                      style: const TextStyle(
                        color: Ad.red,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      af('wanted_sub'),
                      style: const TextStyle(
                        color: _Cp.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                afIsAr()
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: Ad.red,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _africanDivider() {
    return _padded(
      Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: CustomPaint(
              painter: _SavannaPainter(_Cp.ink.withOpacity(0.17)),
            ),
          ),
          _kenteStripWidget(),
        ],
      ),
    );
  }

  // ==========================================================================
  // HAUTES AUTORITÉS : hiérarchie, sans numéros, Chef de l'État en rouge
  // ==========================================================================
  Widget _authoritiesCard(
    List<_Entry> list, {
    String? firstTag,
    VoidCallback? onAction,
    VoidCallback? onAdd,
  }) {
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
              onAdd: _isAdmin
                  ? (onAdd ?? () => _openAdmin(kind: 'authority'))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              AdEmpty(
                message: af('auth_none'),
                icon: Icons.account_balance_outlined,
              )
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
    final isHead =
        authorityRank('${first.subtitle ?? ''} ${first.tag ?? ''}') ==
            1;
    final tag = isHead
        ? (firstTag ?? af('head_state'))
        : (first.tag ?? af('high_auth'));
    final accent = isHead ? Ad.red : _Cp.line;

    return Column(
      children: [
        InkWell(
          onTap: first.onTap,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: accent,
                width: isHead ? 1.8 : 1.2,
              ),
              boxShadow: Ad.shadow(0.04),
            ),
            child: Row(
              children: [
                AdPortrait(
                  url: first.imageUrl,
                  name: first.title,
                  size: 78,
                  ringColor: isHead ? Ad.red : _Cp.goldLight,
                  ringWidth: 2.4,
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
                          color: isHead ? Ad.red : _Cp.emerald,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        first.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: Ad.serif,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _Cp.ink,
                          height: 1.15,
                        ),
                      ),
                      if (first.subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          first.subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _Cp.muted,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  afIsAr()
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: _Cp.muted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in others)
                Expanded(
                  child: InkWell(
                    onTap: e.onTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          AdPortrait(
                            url: e.imageUrl,
                            name: e.title,
                            size: 56,
                            ringColor: _Cp.goldLight,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            e.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: _Cp.ink,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            e.subtitle ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: _Cp.muted,
                              height: 1.25,
                            ),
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

  // ==========================================================================
  // À LA UNE
  // ==========================================================================
  Widget _newsCard(
    List<_Entry> list, {
    VoidCallback? onAction,
    VoidCallback? onAdd,
  }) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              af('news'),
              actionText: af('read_all'),
              onTap: onAction ?? () => _showAll(af('news'), list),
              onAdd: _isAdmin
                  ? (onAdd ?? () => _openAdmin(kind: 'news'))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              AdEmpty(
                message: af('news_none'),
                icon: Icons.newspaper_outlined,
              )
            else
              SizedBox(
                height: 176,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return AdPhotoCard(
                      width: 205,
                      imageUrl: e.imageUrl,
                      title: e.title,
                      tag: e.tag,
                      titleSize: 13,
                      titleLines: 3,
                      radius: 19,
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

  // ==========================================================================
  // PROVINCES
  // ==========================================================================
  Widget _provincesCard(
    List<_Entry> list, {
    VoidCallback? onAction,
    VoidCallback? onAdd,
  }) {
    return _padded(
      _card(
        Column(
          children: [
            _sectionHeader(
              af('prov'),
              actionText: af('map'),
              onTap: onAction ?? () => _showAll(af('prov'), list),
              onAdd: _isAdmin
                  ? (onAdd ?? () => _openAdmin(kind: 'province'))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              AdEmpty(
                message: af('prov_none'),
                icon: Icons.map_outlined,
              )
            else
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    final code = (e.tag ?? e.title).trim();
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 164,
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _Cp.line),
                        ),
                        child: Row(
                          children: [
                            AdPortrait(
                              url: e.imageUrl,
                              name: code,
                              size: 38,
                              fit: BoxFit.contain,
                              ringColor: _Cp.line,
                              ringWidth: 1.2,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Text(
                                    e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _Cp.ink,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    e.subtitle ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _Cp.muted,
                                      fontSize: 10,
                                    ),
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

  // ==========================================================================
  // FIERTÉ DE LA NATION
  // ==========================================================================
  Widget _citizensCard(
    List<_Entry> list, {
    String? title,
    VoidCallback? onAction,
    VoidCallback? onAdd,
  }) {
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
              onAdd: _isAdmin
                  ? (onAdd ?? () => _openAdmin(kind: 'citizen'))
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              AdEmpty(
                message: af('profile_none'),
                icon: Icons.groups_outlined,
              )
            else
              SizedBox(
                height: 102,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 11),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        e.onTap?.call();
                      },
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        width: 72,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AdPortrait(
                              url: e.imageUrl,
                              name: e.title,
                              size: 54,
                              ringColor: _Cp.gold,
                              ringWidth: 1.6,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _Cp.ink,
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
                                fontSize: 9,
                                color: _Cp.deepGold,
                                fontWeight: FontWeight.w700,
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

  // ==========================================================================
  // FIGURES HISTORIQUES AUTRES PAYS
  // ==========================================================================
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
              onAdd: _isAdmin
                  ? () => _openAdmin(kind: 'historical')
                  : null,
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              AdEmpty(
                message: af('hist_none'),
                icon: Icons.history_edu_outlined,
              )
            else
              SizedBox(
                height: 136,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return InkWell(
                      onTap: e.onTap,
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        width: 96,
                        child: Column(
                          children: [
                            AdPortrait(
                              url: e.imageUrl,
                              name: e.title,
                              size: 70,
                              ringColor: _Cp.goldLight,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              e.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _Cp.ink,
                                fontSize: 11.5,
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
                                color: _Cp.deepGold,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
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

  // ==========================================================================
  // RDC : providers existants inchangés
  // ==========================================================================
  Widget _drcAuthorities() {
    final async = ref.watch(topAuthoritiesProvider);
    return async.when(
      loading: () => _padded(_card(const AdSkeleton(176))),
      error: (_, __) => _padded(
        _card(
          _errorState(
            af('load_err'),
            () => ref.invalidate(topAuthoritiesProvider),
          ),
        ),
      ),
      data: (authorities) {
        final sorted =
            sortByAuthority(authorities, (a) => a.title);
        final entries = sorted
            .map(
              (a) => _Entry(
                id: '${a.id}',
                title: '${a.name}',
                subtitle: a.title == null
                    ? null
                    : adTitleCase('${a.title}'),
                imageUrl: a.imageUrl,
                onTap: () => _go('/mon-pays/authorities/${a.id}'),
              ),
            )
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
      loading: () => _padded(_card(const AdSkeleton(176))),
      error: (e, _) => _padded(
        _card(
          _errorState(
            af('load_err_news'),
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
                    ? afDate(a.publishedAt!)
                    : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NewsDetailPage(article: a),
                  ),
                ),
              ),
            )
            .toList();
        return _newsCard(
          entries,
          onAction: () => _go('/mon-pays/news'),
          onAdd: () => _go('/mon-pays/admin/articles'),
        );
      },
    );
  }

  Widget _drcProvinces() {
    final async = ref.watch(provincesProvider(null));
    return async.when(
      loading: () => _padded(_card(const AdSkeleton(64))),
      error: (e, st) => _padded(
        _card(
          _errorState(
            _isAdmin
                ? 'Provinces : ${e.runtimeType} : $e'
                : af('load_err'),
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
                onTap: () => _go('/mon-pays/provinces/${p.id}'),
              ),
            )
            .toList();
        return _provincesCard(
          entries,
          onAction: () => _go('/mon-pays/provinces'),
          onAdd: () => _go('/mon-pays/admin/provinces'),
        );
      },
    );
  }

  Widget _drcCitizens() {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(citizensProvider);
    return async.when(
      loading: () => _padded(_card(const AdSkeleton(102))),
      error: (e, _) => _padded(
        _card(
          _errorState(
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
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: async.when(
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 11),
                  itemBuilder: (_, __) => Container(
                    width: 104,
                    decoration: BoxDecoration(
                      color: _Cp.soft[4],
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                error: (_, __) => Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        ref.invalidate(historicalFiguresProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: Text(
                      l10n.t('common_retry'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                data: (figures) {
                  if (figures.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.t('mon_pays_figures_empty'),
                        style: const TextStyle(
                          color: _Cp.muted,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: figures.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 11),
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

  // ==========================================================================
  // CONTENUS ADMIN MULTIMÉDIA
  // ==========================================================================
  Widget _mediaSection(
    String kind,
    String title,
    List<AfricaItem> items,
  ) {
    return _padded(
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              title,
              onAdd:
                  _isAdmin ? () => _openAdmin(kind: kind) : null,
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              AdEmpty(
                message: af('none_pub'),
                icon: AdIcons.forLabel(title),
                actionLabel: _isAdmin ? af('publish') : null,
                onAction:
                    _isAdmin ? () => _openAdmin(kind: kind) : null,
              )
            else
              SizedBox(
                height: 152,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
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
      width: 198,
      imageUrl: m.thumbnailUrl,
      title: m.title,
      subtitle: m.subtitle,
      tag: m.tag,
      hasVideo: m.hasVideo,
      radius: 20,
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
            _sectionHeader(
              af('figures'),
              onAdd: _isAdmin
                  ? () => _openAdmin(kind: 'figure')
                  : null,
            ),
            const SizedBox(height: 12),
            if (figures.isEmpty)
              AdEmpty(
                message: af('fig_none'),
                icon: Icons.history_edu_outlined,
                actionLabel: _isAdmin ? af('publish') : null,
                onAction: _isAdmin
                    ? () => _openAdmin(kind: 'figure')
                    : null,
              )
            else
              SizedBox(
                height: 122,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: figures.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 11),
                  itemBuilder: (_, i) {
                    final f = figures[i];
                    return InkWell(
                      onTap: () => _showDetail(f),
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        width: 86,
                        child: Column(
                          children: [
                            AdPortrait(
                              url: f.imageUrl,
                              name: f.title,
                              size: 58,
                              ringColor: _Cp.goldLight,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              f.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _Cp.ink,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              f.subtitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: _Cp.muted,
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

  Widget _soonCard() {
    return _padded(
      _card(
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _Cp.soft[1],
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_empty_rounded,
                color: _Cp.deepGold,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                af('soon_card', {'c': _countryRef(_c)}),
                style: const TextStyle(
                  color: _Cp.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // UTILITAIRES DESIGN
  // ==========================================================================
  Widget _padded(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: child,
    );
  }

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Cp.line),
        boxShadow: Ad.shadow(0.04),
      ),
      child: child,
    );
  }

  Widget _sectionHeader(
    String title, {
    String? subtitle,
    String? actionText,
    VoidCallback? onTap,
    VoidCallback? onAdd,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_Cp.emerald, _Cp.gold, _Cp.terracotta],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'THIX HUB',
                style: TextStyle(
                  color: _Cp.terracotta,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: Ad.serif,
                  color: _Cp.ink,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _Cp.muted,
                    fontSize: 10.5,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (onAdd != null)
          IconButton(
            onPressed: onAdd,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: _Cp.emerald,
              size: 20,
            ),
          ),
        if (actionText != null && onTap != null)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _Cp.soft[0],
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: const TextStyle(
                      color: _Cp.emerald,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    afIsAr()
                        ? Icons.arrow_back_rounded
                        : Icons.arrow_forward_rounded,
                    color: _Cp.emerald,
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _errorState(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Ad.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Ad.danger,
            size: 28,
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Ad.danger, fontSize: 12),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 14),
            label: Text(
              af('retry'),
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ad.danger,
              side: const BorderSide(color: Ad.danger),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PAGE INSTITUTIONS & AUTORITÉS : ordre protocolaire
// ============================================================================
class _AuthorityListPage extends ConsumerWidget {
  final Country country;
  final CountryTheme theme;
  const _AuthorityListPage({
    required this.country,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ??
        const <AfricaItem>[];

    final authorities = sortByAuthority<AfricaItem>(
      all.where(
        (i) =>
            i.kind == 'authority' && i.countryCode == country.code,
      ),
      (i) => '${i.subtitle ?? ''} ${i.tag ?? ''}',
    );
    final institutions = all
        .where(
          (i) =>
              i.kind == 'institution' &&
              i.countryCode == country.code,
        )
        .toList();

    void detail(AfricaItem it) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ItemDetailSheet(
          item: it,
          theme: theme,
          onOpenCountry: (_) {},
        ),
      );
    }

    Widget label(String t) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(2, 8, 2, 10),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_Cp.emerald, _Cp.gold, _Cp.terracotta],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 9),
            Text(
              t,
              style: const TextStyle(
                fontFamily: Ad.serif,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _Cp.ink,
              ),
            ),
          ],
        ),
      );
    }

    Widget tile(AfricaItem it) {
      final subtitle = it.kind == 'authority'
          ? adTitleCase(it.subtitle)
          : (it.subtitle ?? '');
      final head = it.kind == 'authority' &&
          authorityRank('${it.subtitle ?? ''} ${it.tag ?? ''}') == 1;

      return InkWell(
        onTap: () => detail(it),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: head ? Ad.red : _Cp.line,
              width: head ? 1.8 : 1,
            ),
            boxShadow: Ad.shadow(0.04),
          ),
          child: Row(
            children: [
              AdPortrait(
                url: it.thumbnailUrl,
                name: it.title,
                size: head ? 64 : 52,
                ringColor: head ? Ad.red : _Cp.goldLight,
                ringWidth: head ? 2.4 : 2,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (head)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Ad.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          af('head_state'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    Text(
                      it.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _Cp.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _Cp.muted,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                afIsAr()
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: _Cp.muted,
                size: 20,
              ),
            ],
          ),
        ),
      );
    }

    return afDirection(
      Scaffold(
        backgroundColor: _Cp.bg,
        appBar: AppBar(
          backgroundColor: _Cp.emerald,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            af('inst_auth_title', {'c': country.name}),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_Cp.emerald, _Cp.ink],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(8),
            child: _kenteStripWidget(),
          ),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: _Cp.emerald,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  af('add'),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AdminSheet(
                    initialKind: 'authority',
                    initialCountry: country.code,
                  ),
                ),
              )
            : null,
        body: _AfricanBackground(
          child: (authorities.isEmpty && institutions.isEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Text(
                      isAdmin
                          ? af('inst_empty_admin')
                          : af('inst_empty_user'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _Cp.muted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
                  children: [
                    if (authorities.isNotEmpty) ...[
                      label(af('auth')),
                      for (final a in authorities) tile(a),
                    ],
                    if (institutions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      label(af('inst')),
                      for (final i in institutions) tile(i),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

// ============================================================================
// PAGE PERSONNE RECHERCHÉE
// ============================================================================
class _WantedPage extends ConsumerWidget {
  final Country country;
  final CountryTheme theme;
  const _WantedPage({required this.country, required this.theme});

  bool _isWanted(AfricaItem i) {
    if (i.countryCode != country.code) return false;
    if (i.kind == 'wanted') return true;
    return i.kind == 'info' &&
        adNorm(i.tag ?? '').contains('recherch');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ??
        const <AfricaItem>[];
    final items = all.where(_isWanted).toList();

    return afDirection(
      Scaffold(
        backgroundColor: _Cp.bg,
        appBar: AppBar(
          backgroundColor: _Cp.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            af('wanted_title', {'c': country.name}),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_Cp.ink, _Cp.emerald],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(8),
            child: _kenteStripWidget(),
          ),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: Ad.red,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  af('add'),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AdminSheet(
                    initialKind: 'info',
                    initialCountry: country.code,
                  ),
                ),
              )
            : null,
        body: _AfricanBackground(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Ad.red.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_user_outlined,
                            color: Ad.red,
                            size: 29,
                          ),
                        ),
                        const SizedBox(height: 13),
                        Text(
                          af('wanted_none'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _Cp.ink,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAdmin
                              ? af('wanted_admin')
                              : af('wanted_user'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _Cp.muted,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return InkWell(
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ItemDetailSheet(
                          item: it,
                          theme: theme,
                          onOpenCountry: (_) {},
                        ),
                      ),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Ad.red.withOpacity(0.35),
                          ),
                          boxShadow: Ad.shadow(0.04),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 64,
                                height: 74,
                                child: AdPhoto(
                                  url: it.thumbnailUrl,
                                  alignment: Alignment.topCenter,
                                  fallback: const AdGradientBox(
                                    icon:
                                        Icons.person_search_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Ad.red,
                                      borderRadius:
                                          BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      af('wanted_badge'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    it.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _Cp.ink,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (it.subtitle != null)
                                    Text(
                                      it.subtitle!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _Cp.muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              afIsAr()
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                              color: _Cp.muted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

// ============================================================================
// PAGE CATÉGORIE D'INSTITUTIONS
// ============================================================================
class _InstitutionPage extends ConsumerWidget {
  final Country country;
  final String category;
  final CountryTheme theme;
  const _InstitutionPage({
    required this.country,
    required this.category,
    required this.theme,
  });

  bool _matches(AfricaItem i) {
    if (i.countryCode != country.code) return false;
    final cat = category.toLowerCase();
    if (i.kind == 'institution') {
      return (i.tag ?? '').toLowerCase().trim() == cat;
    }
    if (category == 'Entreprises') return i.kind == 'economy';
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final all = ref.watch(africaContentProvider).valueOrNull ??
        const <AfricaItem>[];
    final items = all.where(_matches).toList();
    final shown = afOr('inst_$category', category);

    return afDirection(
      Scaffold(
        backgroundColor: _Cp.bg,
        appBar: AppBar(
          backgroundColor: _Cp.emerald,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            '$shown • ${country.name}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_Cp.emerald, _Cp.ink],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(8),
            child: _kenteStripWidget(),
          ),
        ),
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: _Cp.emerald,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  af('add'),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AdminSheet(
                    initialKind: 'institution',
                    initialCountry: country.code,
                  ),
                ),
              )
            : null,
        body: _AfricanBackground(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          country.flag,
                          style: const TextStyle(fontSize: 42),
                        ),
                        const SizedBox(height: 11),
                        Text(
                          isAdmin
                              ? af(
                                  'cat_empty_admin',
                                  {'t': category},
                                )
                              : af(
                                  'cat_empty_user',
                                  {'t': shown},
                                ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _Cp.muted,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return InkWell(
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ItemDetailSheet(
                          item: it,
                          theme: theme,
                          onOpenCountry: (_) {},
                        ),
                      ),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _Cp.line),
                          boxShadow: Ad.shadow(0.04),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 56,
                                height: 56,
                                child: AdPhoto(
                                  url: it.thumbnailUrl,
                                  fallback: AdGradientBox(
                                    colors: theme.gradient,
                                    icon: Icons
                                        .account_balance_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    it.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: _Cp.ink,
                                      fontSize: 13,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (it.subtitle != null)
                                    Text(
                                      it.subtitle!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _Cp.muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              afIsAr()
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                              color: _Cp.muted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

// ============================================================================
// PAINTERS : MOTIFS AFRICAINS, KENTE, SAVANE, ANIMAUX
// ============================================================================
Path _poly(Rect r, List<Offset> points) {
  final path = Path();
  for (int i = 0; i < points.length; i++) {
    final p = Offset(
      r.left + points[i].dx * r.width,
      r.top + points[i].dy * r.height,
    );
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  return path;
}

void _drawElephant(Canvas canvas, Rect r, Paint paint) {
  canvas.drawPath(
    _poly(r, const [
      Offset(0.18, 0.38),
      Offset(0.31, 0.27),
      Offset(0.68, 0.25),
      Offset(0.83, 0.36),
      Offset(0.85, 0.58),
      Offset(0.79, 0.58),
      Offset(0.77, 0.80),
      Offset(0.68, 0.80),
      Offset(0.66, 0.60),
      Offset(0.43, 0.62),
      Offset(0.41, 0.80),
      Offset(0.32, 0.80),
      Offset(0.30, 0.60),
      Offset(0.23, 0.62),
      Offset(0.21, 0.80),
      Offset(0.14, 0.80),
      Offset(0.16, 0.52),
      Offset(0.11, 0.44),
    ]),
    paint,
  );
}

void _drawGiraffe(Canvas canvas, Rect r, Paint paint) {
  canvas.drawPath(
    _poly(r, const [
      Offset(0.70, 0.08),
      Offset(0.86, 0.12),
      Offset(0.81, 0.20),
      Offset(0.67, 0.18),
      Offset(0.53, 0.42),
      Offset(0.29, 0.44),
      Offset(0.21, 0.53),
      Offset(0.23, 0.90),
      Offset(0.30, 0.90),
      Offset(0.32, 0.61),
      Offset(0.48, 0.59),
      Offset(0.50, 0.90),
      Offset(0.57, 0.90),
      Offset(0.55, 0.48),
      Offset(0.64, 0.22),
    ]),
    paint,
  );

  final stroke = Paint()
    ..color = paint.color
    ..strokeWidth = math.max(1.6, r.width * 0.035)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(
    Offset(r.left + r.width * 0.72, r.top + r.height * 0.09),
    Offset(r.left + r.width * 0.69, r.top + r.height * 0.02),
    stroke,
  );
  canvas.drawLine(
    Offset(r.left + r.width * 0.79, r.top + r.height * 0.10),
    Offset(r.left + r.width * 0.78, r.top + r.height * 0.03),
    stroke,
  );
}

void _drawLion(Canvas canvas, Rect r, Paint paint) {
  final stroke = Paint()
    ..color = paint.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.8, r.width * 0.045)
    ..strokeCap = StrokeCap.round;

  final tail = Path()
    ..moveTo(r.left + r.width * 0.10, r.top + r.height * 0.46)
    ..quadraticBezierTo(
      r.left - r.width * 0.04,
      r.top + r.height * 0.28,
      r.left + r.width * 0.03,
      r.top + r.height * 0.16,
    );
  canvas.drawPath(tail, stroke);

  canvas.drawPath(
    _poly(r, const [
      Offset(0.10, 0.44),
      Offset(0.34, 0.36),
      Offset(0.70, 0.38),
      Offset(0.78, 0.52),
      Offset(0.70, 0.62),
      Offset(0.24, 0.62),
      Offset(0.12, 0.56),
    ]),
    paint,
  );
  canvas.drawRect(
    Rect.fromLTWH(
      r.left + r.width * 0.18,
      r.top + r.height * 0.58,
      r.width * 0.09,
      r.height * 0.30,
    ),
    paint,
  );
  canvas.drawRect(
    Rect.fromLTWH(
      r.left + r.width * 0.60,
      r.top + r.height * 0.58,
      r.width * 0.09,
      r.height * 0.30,
    ),
    paint,
  );
  canvas.drawCircle(
    Offset(r.left + r.width * 0.79, r.top + r.height * 0.36),
    r.width * 0.20,
    paint,
  );
}

void _drawAcacia(Canvas canvas, Rect r, Paint paint) {
  final stroke = Paint()
    ..color = paint.color
    ..strokeWidth = math.max(2, r.width * 0.035)
    ..strokeCap = StrokeCap.round;

  final base = Offset(r.center.dx, r.bottom);
  final fork = Offset(r.center.dx, r.top + r.height * 0.46);
  canvas.drawLine(base, fork, stroke);
  canvas.drawLine(
    fork,
    Offset(r.left + r.width * 0.22, r.top + r.height * 0.30),
    stroke,
  );
  canvas.drawLine(
    fork,
    Offset(r.center.dx, r.top + r.height * 0.26),
    stroke,
  );
  canvas.drawLine(
    fork,
    Offset(r.left + r.width * 0.80, r.top + r.height * 0.30),
    stroke,
  );

  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(r.center.dx, r.top + r.height * 0.24),
      width: r.width,
      height: r.height * 0.27,
    ),
    paint,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(
        r.left + r.width * 0.30,
        r.top + r.height * 0.32,
      ),
      width: r.width * 0.55,
      height: r.height * 0.20,
    ),
    paint,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(
        r.left + r.width * 0.72,
        r.top + r.height * 0.32,
      ),
      width: r.width * 0.55,
      height: r.height * 0.20,
    ),
    paint,
  );
}

class _AnimalPainter extends CustomPainter {
  final int kind;
  final Color color;
  const _AnimalPainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final rect = Offset.zero & size;
    if (kind == 0) {
      _drawElephant(canvas, rect, paint);
    } else if (kind == 1) {
      _drawGiraffe(canvas, rect, paint);
    } else {
      _drawLion(canvas, rect, paint);
    }
  }

  @override
  bool shouldRepaint(_AnimalPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color;
  }
}

class _SavannaPainter extends CustomPainter {
  final Color color;
  const _SavannaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;

    final ground = Path()
      ..moveTo(0, h * 0.93)
      ..quadraticBezierTo(w * 0.28, h * 0.83, w * 0.52, h * 0.90)
      ..quadraticBezierTo(w * 0.78, h * 0.97, w, h * 0.90)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(ground, paint);

    _drawAcacia(
      canvas,
      Rect.fromLTWH(w * 0.015, h * 0.08, w * 0.25, h * 0.84),
      paint,
    );
    _drawLion(
      canvas,
      Rect.fromLTWH(w * 0.27, h * 0.42, w * 0.14, h * 0.48),
      paint,
    );
    _drawElephant(
      canvas,
      Rect.fromLTWH(w * 0.44, h * 0.25, w * 0.29, h * 0.65),
      paint,
    );
    _drawGiraffe(
      canvas,
      Rect.fromLTWH(w * 0.80, h * 0.02, w * 0.14, h * 0.88),
      paint,
    );
  }

  @override
  bool shouldRepaint(_SavannaPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _MotifPainter extends CustomPainter {
  final Color colorA;
  final Color colorB;
  const _MotifPainter(this.colorA, this.colorB);

  @override
  void paint(Canvas canvas, Size size) {
    const step = 56.0;
    int row = 0;

    for (double y = 28; y < size.height; y += step, row++) {
      int col = 0;
      for (double x = 28; x < size.width; x += step, col++) {
        final center = Offset(x, y);
        final paint = Paint()
          ..color = (row + col).isEven ? colorA : colorB
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3;

        switch ((row + col) % 4) {
          case 0:
            final diamond = Path()
              ..moveTo(center.dx, center.dy - 13)
              ..lineTo(center.dx + 13, center.dy)
              ..lineTo(center.dx, center.dy + 13)
              ..lineTo(center.dx - 13, center.dy)
              ..close();
            canvas.drawPath(diamond, paint);
            canvas.drawCircle(center, 3, paint);
            break;
          case 1:
            canvas.drawCircle(center, 7, paint);
            for (int i = 0; i < 8; i++) {
              final angle = i * math.pi / 4;
              canvas.drawLine(
                Offset(
                  center.dx + math.cos(angle) * 10,
                  center.dy + math.sin(angle) * 10,
                ),
                Offset(
                  center.dx + math.cos(angle) * 15,
                  center.dy + math.sin(angle) * 15,
                ),
                paint,
              );
            }
            break;
          case 2:
            final zigzag = Path()
              ..moveTo(center.dx - 15, center.dy + 7)
              ..lineTo(center.dx - 8, center.dy - 7)
              ..lineTo(center.dx, center.dy + 7)
              ..lineTo(center.dx + 8, center.dy - 7)
              ..lineTo(center.dx + 15, center.dy + 7);
            canvas.drawPath(zigzag, paint);
            break;
          default:
            final fill = Paint()..color = paint.color;
            canvas.drawCircle(
              Offset(center.dx - 10, center.dy),
              2.4,
              fill,
            );
            canvas.drawCircle(center, 3.2, fill);
            canvas.drawCircle(
              Offset(center.dx + 10, center.dy),
              2.4,
              fill,
            );
            break;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MotifPainter oldDelegate) {
    return oldDelegate.colorA != colorA ||
        oldDelegate.colorB != colorB;
  }
}

class _KentePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      _Cp.emerald,
      _Cp.gold,
      _Cp.terracotta,
      _Cp.indigo,
      _Cp.ink,
      _Cp.ochre,
    ];
    const block = 42.0;
    int index = 0;

    for (double x = 0; x < size.width; x += block, index++) {
      final rect = Rect.fromLTWH(x, 0, block, size.height);
      canvas.drawRect(
        rect,
        Paint()..color = colors[index % colors.length],
      );

      final stripe = Paint()
        ..color = Colors.black.withOpacity(0.18)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(x + 8, 0),
        Offset(x + 8, size.height),
        stripe,
      );
      canvas.drawLine(
        Offset(x + block - 8, 0),
        Offset(x + block - 8, size.height),
        stripe,
      );

      final center = rect.center;
      final diamond = Path()
        ..moveTo(center.dx, 1)
        ..lineTo(center.dx + 6, center.dy)
        ..lineTo(center.dx, size.height - 1)
        ..lineTo(center.dx - 6, center.dy)
        ..close();
      canvas.drawPath(
        diamond,
        Paint()..color = Colors.white.withOpacity(0.88),
      );
    }
  }

  @override
  bool shouldRepaint(_KentePainter oldDelegate) => false;
}
