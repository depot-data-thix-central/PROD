// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRIQUE DÉCOUVERTE v11 : HOME AFRIQUE COMPACTE (THIX HUB)
// fr · en · sw · ar selon la langue du système (arabe en lecture RTL)
// • Pays compacts en 5 colonnes, icônes réduites
// • Homepage : uniquement les données countryCode == null
// • Statistiques africaines en glassmorphism en haut du hero
// • Background motifs africains, kente, savane et animaux en CustomPainter

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'africa/africa_core.dart';
import 'africa/africa_widgets.dart';
import 'africa/africa_admin_sheet.dart';
import 'africa/africa_modules.dart';
import 'africa/africa_country_page.dart';
import 'africa/africa_design.dart';
import 'africa/africa_i18n.dart';

export 'africa/africa_core.dart'
    show isAdminProvider, AfricaItem, africaContentProvider;

// ============================================================================
// PALETTE
// ============================================================================
class _Hub {
  const _Hub._();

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

// ============================================================================
// WRAPPER (routeur inchangé)
// ============================================================================
class MonPaysPage extends StatelessWidget {
  const MonPaysPage({super.key});

  @override
  Widget build(BuildContext context) => const AfricaDecouvertePage();
}

class _Cat {
  final String titleKey;
  final String subKey;
  final IconData icon;
  final List<String> kinds;
  const _Cat(this.titleKey, this.subKey, this.icon, this.kinds);
}

const List<_Cat> _kCats = [
  _Cat('cat1', 'cat1s', Icons.museum_outlined,
      ['culture', 'wonder', 'people', 'language']),
  _Cat('cat2', 'cat2s', Icons.travel_explore_outlined,
      ['wonder', 'video', 'event']),
  _Cat('cat3', 'cat3s', Icons.trending_up_rounded,
      ['economy', 'opportunity']),
  _Cat('cat4', 'cat4s', Icons.account_balance_outlined,
      ['authority', 'institution']),
  _Cat('cat5', 'cat5s', Icons.newspaper_outlined, ['news', 'moment']),
  _Cat('cat6', 'cat6s', Icons.history_edu_outlined,
      ['historical', 'figure', 'moment']),
];

class AfricaDecouvertePage extends ConsumerStatefulWidget {
  const AfricaDecouvertePage({super.key});

  @override
  ConsumerState<AfricaDecouvertePage> createState() =>
      _AfricaDecouvertePageState();
}

class _AfricaDecouvertePageState
    extends ConsumerState<AfricaDecouvertePage>
    with WidgetsBindingObserver {
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _exploreKey = GlobalKey();

  Timer? _heroTimer;
  int _heroIdx = 0;

  String? _region;
  bool _showAllCountries = false;

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _heroTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) setState(() => _heroIdx++);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heroTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) setState(() {});
  }

  // ==========================================================================
  // RÈGLE HOMEPAGE : uniquement les données chargées directement sur la home
  // ==========================================================================
  List<AfricaItem> _homeItemsBy(String kind) {
    return _all
        .where((i) => i.countryCode == null && i.kind == kind)
        .toList();
  }

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  // ==========================================================================
  // ACTIONS
  // ==========================================================================
  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        backgroundColor: _Hub.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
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
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openAfcon() {
    final path = kAfricaRoutes['afcon'];
    if (path != null) {
      _go(path);
    } else {
      _toast(af('afcon_soon'));
    }
  }

  void _openServices() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AllServicesPage()),
    );
  }

  void _openCategory(_Cat cat, int index) {
    HapticFeedback.lightImpact();

    // Institutions et autres catégories : home uniquement, aucun pays.
    final items = _all
        .where((i) => i.countryCode == null && cat.kinds.contains(i.kind))
        .toList();
    final colors = _Hub.gradients[index % _Hub.gradients.length];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => afDirection(
        DraggableScrollableSheet(
          initialChildSize: 0.84,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: _Hub.bgSoft,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _Hub.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: colors),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(cat.icon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              af(cat.titleKey),
                              style: const TextStyle(
                                fontFamily: Ad.serif,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: _Hub.ink,
                              ),
                            ),
                            Text(
                              af(cat.subKey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _Hub.muted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isAdmin)
                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            _openAdmin(kind: cat.kinds.first);
                          },
                          icon: const Icon(
                            Icons.add_circle_outline_rounded,
                            color: _Hub.emerald,
                            size: 22,
                          ),
                        ),
                    ],
                  ),
                ),
                _kenteStrip(),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: AdEmpty(
                              message: af('cat_empty'),
                              icon: cat.icon,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: ctrl,
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 9),
                          itemBuilder: (_, i) {
                            final it = items[i];
                            return InkWell(
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _showDetail(it);
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: _Hub.line),
                                  boxShadow: Ad.shadow(0.03),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 50,
                                        height: 50,
                                        child: AdPhoto(
                                          url: it.thumbnailUrl,
                                          fallback: AdGradientBox(
                                            icon: AdIcons.forLabel(it.kind),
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
                                              color: _Hub.ink,
                                              fontSize: 13.5,
                                              height: 1.2,
                                            ),
                                          ),
                                          if (it.subtitle != null) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              it.subtitle!,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: _Hub.muted,
                                                fontSize: 11.5,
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
                                      color: _Hub.muted,
                                      size: 20,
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
        ),
      ),
    );
  }

  // ==========================================================================
  // PETITS ÉLÉMENTS AFRICAINS
  // ==========================================================================
  Widget _kenteStrip() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: double.infinity,
        height: 8,
        child: CustomPaint(painter: _KentePainter()),
      ),
    );
  }

  Widget _africanDivider() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: CustomPaint(
            painter: _SavannaPainter(_Hub.ink.withOpacity(0.17)),
          ),
        ),
        _kenteStrip(),
      ],
    );
  }

  Widget _hubHeader({
    required String title,
    String? subtitle,
    String? actionText,
    VoidCallback? onAction,
    VoidCallback? onAdd,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_Hub.emerald, _Hub.gold, _Hub.terracotta],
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
                  color: _Hub.terracotta,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: Ad.serif,
                  color: _Hub.ink,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _Hub.muted,
                    fontSize: 11,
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
              color: _Hub.emerald,
              size: 21,
            ),
          ),
        if (actionText != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _Hub.soft[0],
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: const TextStyle(
                      color: _Hub.emerald,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    afIsAr()
                        ? Icons.arrow_back_rounded
                        : Icons.arrow_forward_rounded,
                    color: _Hub.emerald,
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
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

    final heroImages = _all
        .where((i) => i.kind == 'hero' && i.countryCode == null)
        .map((i) => i.thumbnailUrl)
        .whereType<String>()
        .where((u) => u.startsWith('http'))
        .toList();

    final moments = _homeItemsBy('moment');
    final figures = _homeItemsBy('figure');
    final videos = _homeItemsBy('video');
    final wonders = _homeItemsBy('wonder');
    final cultures = _homeItemsBy('culture');
    final languages = _homeItemsBy('language');
    final peoples = _homeItemsBy('people');

    final sheetChildren = <Widget>[
      _kenteStrip(),
      const SizedBox(height: 12),
      _quickHub(),
      const SizedBox(height: 16),
      KeyedSubtree(key: _exploreKey, child: _countriesSection()),
      const SizedBox(height: 18),
      _categoriesSection(),
      const SizedBox(height: 14),
      _africanDivider(),
      const SizedBox(height: 16),
      _editorial(),
      if (_show(figures)) ...[
        _figuresSection(figures),
        const SizedBox(height: 18),
      ],
      _servicesSection(),
      const SizedBox(height: 12),
      _afconBanner(),
      const SizedBox(height: 18),
      _travelTools(),
      if (_show(moments)) ...[
        const SizedBox(height: 18),
        _mediaSection('moment', af('moments_home'), moments),
      ],
      if (_show(wonders)) ...[
        const SizedBox(height: 18),
        _mediaSection('wonder', af('wonders_home'), wonders),
      ],
      if (_show(videos)) ...[
        const SizedBox(height: 18),
        _mediaSection('video', af('videos_title'), videos),
      ],
      if (_show(cultures)) ...[
        const SizedBox(height: 18),
        _mediaSection('culture', af('cultures'), cultures),
      ],
      if (_show(languages)) ...[
        const SizedBox(height: 18),
        _mediaSection('language', af('langs_home'), languages),
      ],
      if (_show(peoples)) ...[
        const SizedBox(height: 18),
        _mediaSection('people', af('peoples'), peoples),
      ],
      const SizedBox(height: 16),
      _africanDivider(),
    ];

    return afDirection(
      Scaffold(
        backgroundColor: _Hub.bg,
        extendBodyBehindAppBar: true,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.small(
                onPressed: () => _openAdmin(kind: 'hero'),
                backgroundColor: _Hub.emerald,
                foregroundColor: Colors.white,
                tooltip: af('publish'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.add_rounded, size: 20),
              )
            : null,
        body: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_Hub.bg, _Hub.bgSoft, _Hub.bg],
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
                    _Hub.terracotta.withOpacity(0.075),
                    _Hub.emerald.withOpacity(0.055),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: -14,
              top: 452,
              child: IgnorePointer(
                child: SizedBox(
                  width: 74,
                  height: 108,
                  child: CustomPaint(
                    painter: _AnimalPainter(
                      1,
                      _Hub.terracotta.withOpacity(0.10),
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: -22,
              bottom: 48,
              child: IgnorePointer(
                child: SizedBox(
                  width: 122,
                  height: 82,
                  child: CustomPaint(
                    painter: _AnimalPainter(
                      0,
                      _Hub.emerald.withOpacity(0.085),
                    ),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _hero(heroImages),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 104),
                    child: Column(children: sheetChildren),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // HERO + STATISTIQUES EN HAUT
  // ==========================================================================
  Widget _hero(List<String> images) {
    final top = MediaQuery.of(context).padding.top;
    final n = images.length;

    final tickerTexts = <String>[
      ..._homeItemsBy('moment').map((m) => m.title),
      af('africa_day'),
      af('n_countries'),
      'ZLECAf',
      'Agenda 2063',
    ];

    Widget glassIcon(IconData icon, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AdGlass(
            radius: 20,
            blur: 16,
            tintOpacity: 0.22,
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
        );

    Widget heroStat(IconData icon, String value, String label) {
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: _Hub.goldLight, size: 11),
                  const SizedBox(width: 3),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.72),
                fontSize: 7.8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      );
    }

    Widget divider() => Container(
          width: 1,
          height: 28,
          color: Colors.white.withOpacity(0.24),
        );

    return SizedBox(
      height: 545 + top,
      child: ClipRRect(
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: KeyedSubtree(
                key: ValueKey(n == 0 ? -1 : _heroIdx % n),
                child: n == 0
                    ? const AdGradientBox(colors: [_Hub.emerald, _Hub.ink])
                    : KenBurns(
                        child: AdPhoto(
                          url: images[_heroIdx % n],
                          fallback: const AdGradientBox(
                            colors: [_Hub.emerald, _Hub.ink],
                          ),
                        ),
                      ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _Hub.ink.withOpacity(0.72),
                    _Hub.ink.withOpacity(0.10),
                    _Hub.ink.withOpacity(0.52),
                    _Hub.ink.withOpacity(0.96),
                  ],
                  stops: const [0, 0.36, 0.72, 1],
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _MotifPainter(
                    Colors.white.withOpacity(0.055),
                    _Hub.goldLight.withOpacity(0.045),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 78,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SavannaPainter(Colors.black.withOpacity(0.30)),
                ),
              ),
            ),

            // En-tête
            PositionedDirectional(
              start: 14,
              end: 12,
              top: top + 8,
              child: Row(
                children: [
                  if (Navigator.of(context).canPop()) ...[
                    glassIcon(
                      afIsAr()
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_new_rounded,
                      () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_Hub.emerald, _Hub.ink],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: _Hub.goldLight, width: 1.3),
                    ),
                    child: const Icon(
                      Icons.public_rounded,
                      color: _Hub.goldLight,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'AFRIQUE DÉCOUVERTE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        Text(
                          'THIX HUB',
                          style: TextStyle(
                            color: _Hub.goldLight,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isAdmin) ...[_adminMenu(), const SizedBox(width: 7)],
                  glassIcon(Icons.search_rounded, _openPicker),
                ],
              ),
            ),

            // Petite bande statistique africaine en haut du hero
            PositionedDirectional(
              start: 14,
              end: 14,
              top: top + 56,
              child: AdGlass(
                radius: 19,
                blur: 18,
                tintOpacity: 0.20,
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        heroStat(
                          Icons.public_rounded,
                          '54',
                          af('st_countries'),
                        ),
                        divider(),
                        heroStat(
                          Icons.map_outlined,
                          '5',
                          af('st_regions'),
                        ),
                        divider(),
                        heroStat(
                          Icons.groups_outlined,
                          '1.5 Md',
                          af('st_people'),
                        ),
                        divider(),
                        heroStat(
                          Icons.landscape_outlined,
                          '30.3 M km²',
                          af('st_area'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Container(
                      height: 1,
                      color: Colors.white.withOpacity(0.18),
                    ),
                    SizedBox(
                      height: 19,
                      child: Ticker(texts: tickerTexts),
                    ),
                  ],
                ),
              ),
            ),

            // Titre
            PositionedDirectional(
              start: 20,
              end: 20,
              bottom: 88,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdGlass(
                    radius: 18,
                    blur: 14,
                    tintOpacity: 0.20,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: _Hub.goldLight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          af('hero_kicker'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                  Text(
                    af('hero_title'),
                    style: const TextStyle(
                      fontFamily: Ad.serif,
                      color: Colors.white,
                      fontSize: 33,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    af('hero_desc'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _scrollToExplore,
                        icon: Icon(
                          afIsAr()
                              ? Icons.arrow_back_rounded
                              : Icons.arrow_forward_rounded,
                          size: 16,
                        ),
                        label: Text(
                          af('hero_cta'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _Hub.ink,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _openAfcon,
                        child: AdGlass(
                          radius: 26,
                          blur: 14,
                          tintOpacity: 0.20,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 10,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.emoji_events_outlined,
                                color: _Hub.goldLight,
                                size: 15,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'AFCON 2027',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (n > 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: List.generate(
                        math.min(n, 5),
                        (i) => Container(
                          width: i == (_heroIdx % math.min(n, 5)) ? 20 : 6,
                          height: 3.5,
                          margin: const EdgeInsetsDirectional.only(end: 5),
                          decoration: BoxDecoration(
                            color: i == (_heroIdx % math.min(n, 5))
                                ? _Hub.goldLight
                                : Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Recherche
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 16,
              child: GestureDetector(
                onTap: _openPicker,
                child: AdGlass(
                  radius: 20,
                  blur: 18,
                  tintOpacity: 0.22,
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_Hub.goldLight, _Hub.ochre],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: _Hub.ink,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          af('search_ph'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.tune_rounded,
                        color: Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _adminMenu() {
    return PopupMenuButton<String>(
      tooltip: af('admin_tip'),
      onSelected: (v) => v == 'africa' ? _openAdmin() : _go('/mon-pays/admin'),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'africa', child: Text(af('admin_pub_africa'))),
        PopupMenuItem(value: 'drc', child: Text(af('admin_drc'))),
      ],
      child: const AdGlass(
        radius: 20,
        blur: 16,
        tintOpacity: 0.22,
        padding: EdgeInsets.all(8),
        child: Icon(
          Icons.admin_panel_settings_outlined,
          color: Colors.white,
          size: 17,
        ),
      ),
    );
  }

  // ==========================================================================
  // ACCÈS RAPIDES COMPACTS
  // ==========================================================================
  Widget _quickHub() {
    Widget item(IconData icon, String label, int index, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _Hub.soft[index % _Hub.soft.length],
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    icon,
                    color: _Hub.deep[index % _Hub.deep.length],
                    size: 19,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _Hub.ink,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _Hub.line),
        boxShadow: Ad.shadow(0.04),
      ),
      child: Row(
        children: [
          item(Icons.public_rounded, af('st_countries'), 0, _scrollToExplore),
          item(Icons.search_rounded, af('search'), 1, _openPicker),
          item(Icons.grid_view_rounded, af('svc'), 3, _openServices),
          item(Icons.emoji_events_outlined, 'AFCON', 2, _openAfcon),
        ],
      ),
    );
  }

  // ==========================================================================
  // PAYS COMPACTS : 5 colonnes, cercles 44, 10 visibles
  // ==========================================================================
  Widget _countriesSection() {
    final regions = <String>[];
    for (final c in kCountries) {
      if (!regions.contains(c.region)) regions.add(c.region);
    }

    final filtered = orderedCountries()
        .where((c) => _region == null || c.region == _region)
        .toList();
    final canCollapse = _region == null && filtered.length > 10;
    final limit = (!canCollapse || _showAllCountries)
        ? filtered.length
        : math.min(10, filtered.length);
    final visible = filtered.take(limit).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Hub.line),
        boxShadow: Ad.shadow(0.04),
      ),
      child: Column(
        children: [
          _hubHeader(
            title: af('countries_title', {'n': '${kCountries.length}'}),
            subtitle: af('countries_sub'),
            actionText: af('search'),
            onAction: _openPicker,
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _regionChip(
                  af('all'),
                  _region == null,
                  () => setState(() => _region = null),
                ),
                for (final r in regions)
                  _regionChip(
                    afRegionShort(r),
                    _region == r,
                    () => setState(() => _region = r),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 5,
            mainAxisSpacing: 10,
            crossAxisSpacing: 6,
            childAspectRatio: 0.78,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final c in visible) _countryCircle(c)],
          ),
          if (canCollapse) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _showAllCountries = !_showAllCountries),
              icon: Icon(
                _showAllCountries
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 17,
              ),
              label: Text(
                _showAllCountries
                    ? af('collapse')
                    : af('show_all', {'n': '${filtered.length}'}),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _Hub.emerald,
                side: const BorderSide(color: _Hub.line),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _regionChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(17),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? null : _Hub.bg,
            gradient: selected
                ? const LinearGradient(colors: [_Hub.emerald, _Hub.ink])
                : null,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: selected ? _Hub.emerald : _Hub.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _Hub.ink,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _countryCircle(Country c) {
    final th = themeFor(c.code, _profiles);

    return InkWell(
      onTap: () => _openCountry(c.code),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [_Hub.emerald, _Hub.gold, _Hub.terracotta],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: th.gradient.length >= 2
                      ? th.gradient
                      : const [_Hub.emerald, _Hub.ink],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Text(c.flag, style: const TextStyle(fontSize: 19)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            c.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _Hub.ink,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // CATÉGORIES COMPACTES
  // ==========================================================================
  Widget _categoriesSection() {
    return Column(
      children: [
        _hubHeader(title: af('cats_title'), subtitle: af('cats_sub')),
        const SizedBox(height: 11),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 9,
          crossAxisSpacing: 9,
          childAspectRatio: 2.05,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (int i = 0; i < _kCats.length; i++)
              _categoryCard(_kCats[i], i),
          ],
        ),
      ],
    );
  }

  Widget _categoryCard(_Cat cat, int index) {
    final colors = _Hub.gradients[index % _Hub.gradients.length];

    return InkWell(
      onTap: () => _openCategory(cat, index),
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: Ad.shadow(0.05),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -18,
                top: -18,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.13),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.28),
                        ),
                      ),
                      child: Icon(cat.icon, color: Colors.white, size: 17),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            af(cat.titleKey),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              height: 1.12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            af(cat.subKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.76),
                              fontSize: 9,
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
    );
  }

  // ==========================================================================
  // À LA UNE : home uniquement
  // ==========================================================================
  Widget _editorial() {
    final merged = <AfricaItem>[
      ..._homeItemsBy('wonder'),
      ..._homeItemsBy('culture'),
      ..._homeItemsBy('video'),
      ..._homeItemsBy('moment'),
      ..._homeItemsBy('people'),
      ..._homeItemsBy('news'),
    ].take(7).toList();

    if (merged.isEmpty && !_isAdmin) return const SizedBox.shrink();

    AdPhotoCard card(
      AfricaItem m, {
      double? width,
      double? height,
      bool big = false,
    }) {
      return AdPhotoCard(
        width: width,
        height: height,
        imageUrl: m.thumbnailUrl,
        title: m.title,
        subtitle: m.subtitle,
        tag: m.tag,
        flag: null,
        hasVideo: m.hasVideo,
        titleSize: big ? 20 : 13,
        titleLines: big ? 3 : 2,
        serif: big,
        radius: big ? 24 : 19,
        fallback: themeFor(m.countryCode, _profiles).gradient,
        fallbackIcon: AdIcons.forLabel(m.kind),
        onTap: () => _showDetail(m),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          _hubHeader(
            title: af('disc'),
            subtitle: af('disc_sub'),
            onAdd: _isAdmin ? () => _openAdmin(kind: 'wonder') : null,
          ),
          const SizedBox(height: 11),
          if (merged.isEmpty)
            AdEmpty(
              message: af('disc_none'),
              icon: Icons.photo_library_outlined,
              actionLabel: af('publish'),
              onAction: () => _openAdmin(kind: 'wonder'),
            )
          else ...[
            card(merged.first, height: 215, big: true),
            if (merged.length > 1) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 152,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: merged.length - 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => card(merged[i + 1], width: 192),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ==========================================================================
  // FIGURES : home uniquement
  // ==========================================================================
  Widget _figuresSection(List<AfricaItem> figures) {
    return Column(
      children: [
        _hubHeader(
          title: af('figures'),
          onAdd: _isAdmin ? () => _openAdmin(kind: 'figure') : null,
        ),
        const SizedBox(height: 11),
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
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final f = figures[i];
                return InkWell(
                  onTap: () => _showDetail(f),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 94,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _Hub.line),
                      boxShadow: Ad.shadow(0.03),
                    ),
                    child: Column(
                      children: [
                        AdPortrait(
                          url: f.imageUrl,
                          name: f.title,
                          size: 50,
                          ringColor: _Hub.soft[i % _Hub.soft.length],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          f.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _Hub.ink,
                            height: 1.15,
                          ),
                        ),
                        if (f.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            f.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9,
                              color: _Hub.muted,
                            ),
                          ),
                        ],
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

  // ==========================================================================
  // SERVICES COMPACTS
  // ==========================================================================
  String _tileText(String label) {
    final lines = label.split('\n');
    final first = lines.first.replaceAll(RegExp(r'\s*&\s*$'), '').trim();
    if (lines.length > 1 && !lines[1].trimLeft().startsWith('&')) {
      return '$first ${lines[1].trim()}';
    }
    return first;
  }

  Widget _servicesSection() {
    return Column(
      children: [
        _hubHeader(
          title: af('svc'),
          actionText: af('see_more'),
          onAction: _openServices,
        ),
        const SizedBox(height: 11),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 13, 12, 2),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: _Hub.line),
            boxShadow: Ad.shadow(0.04),
          ),
          child: GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 8,
            childAspectRatio: 0.90,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (int i = 0; i < kAfricaTileKeys.length; i++)
                () {
                  final k = kAfricaTileKeys[i];
                  final s = serviceByKey(k);
                  return InkWell(
                    onTap: () => openService(context, s),
                    borderRadius: BorderRadius.circular(15),
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: _Hub.soft[i % _Hub.soft.length],
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            AdIcons.forLabel('$k ${s.tileLabel}'),
                            size: 19,
                            color: _Hub.deep[i % _Hub.deep.length],
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _tileText(s.tileLabel),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _Hub.ink,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  );
                }(),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // AFCON COMPACT
  // ==========================================================================
  Widget _afconBanner() {
    return InkWell(
      onTap: _openAfcon,
      borderRadius: BorderRadius.circular(22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 86,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF073B2A), _Hub.emerald, Color(0xFF8A5A12)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -24,
                top: -34,
                child: Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.16),
                      width: 15,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _Hub.goldLight.withOpacity(0.75),
                          width: 1.2,
                        ),
                      ),
                      child: const Icon(
                        Icons.emoji_events_outlined,
                        color: _Hub.goldLight,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AFCON 2027',
                            style: TextStyle(
                              fontFamily: Ad.serif,
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            af('afcon_sub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10.5,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        afIsAr()
                            ? Icons.arrow_back_rounded
                            : Icons.arrow_forward_rounded,
                        color: _Hub.emerald,
                        size: 16,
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

  // ==========================================================================
  // OUTILS VOYAGEUR COMPACTS
  // ==========================================================================
  Widget _travelTools() {
    final keys = ['itineraire', 'checklist', 'sos', 'traducteur', 'quiz'];
    final tools = keys.map(serviceByKey).toList();

    return Column(
      children: [
        _hubHeader(
          title: af('travel'),
          actionText: af('all_services'),
          onAction: _openServices,
        ),
        const SizedBox(height: 11),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final s = tools[i];
              final colors = _Hub.gradients[i % _Hub.gradients.length];
              return InkWell(
                onTap: () => openService(context, s),
                borderRadius: BorderRadius.circular(19),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Container(
                    width: 130,
                    padding: const EdgeInsets.all(11),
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
                          end: -20,
                          top: -20,
                          child: Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.12),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.28),
                                ),
                              ),
                              child: Icon(
                                AdIcons.forLabel('${keys[i]} ${s.title}'),
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              s.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // MÉDIAS : home uniquement
  // ==========================================================================
  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return Column(
      children: [
        _hubHeader(
          title: title,
          onAdd: _isAdmin ? () => _openAdmin(kind: kind) : null,
        ),
        const SizedBox(height: 11),
        if (items.isEmpty)
          AdEmpty(
            message: af('none_pub'),
            icon: AdIcons.forLabel(title),
            actionLabel: _isAdmin ? af('publish') : null,
            onAction: _isAdmin ? () => _openAdmin(kind: kind) : null,
          )
        else
          SizedBox(
            height: 160,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _mediaCard(items[i]),
            ),
          ),
      ],
    );
  }

  Widget _mediaCard(AfricaItem m) {
    return AdPhotoCard(
      width: 205,
      imageUrl: m.thumbnailUrl,
      title: m.title,
      subtitle: m.subtitle,
      tag: m.tag,
      flag: null,
      hasVideo: m.hasVideo,
      radius: 21,
      fallback: themeFor(m.countryCode, _profiles).gradient,
      fallbackIcon: AdIcons.forLabel(m.kind),
      onTap: () => _showDetail(m),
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
      center: Offset(r.left + r.width * 0.30, r.top + r.height * 0.32),
      width: r.width * 0.55,
      height: r.height * 0.20,
    ),
    paint,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(r.left + r.width * 0.72, r.top + r.height * 0.32),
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
    return oldDelegate.colorA != colorA || oldDelegate.colorB != colorB;
  }
}

class _KentePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      _Hub.emerald,
      _Hub.gold,
      _Hub.terracotta,
      _Hub.indigo,
      _Hub.ink,
      _Hub.ochre,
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
