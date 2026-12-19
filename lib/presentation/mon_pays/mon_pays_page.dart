// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRIQUE DÉCOUVERTE v10 : HOME AFRIQUE (THIX HUB INSTITUTIONNEL)
// fr · en · sw · ar selon la langue du système (arabe en lecture RTL)
// • Fond sable, palette vert profond / ocre / terracotta / indigo
// • Hero photo + glassmorphism renforcé
// • Accès rapides hub, pays en cercles à anneau dégradé
// • Catégories colorées, services colorés, figures emblématiques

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
// PALETTE INSTITUTIONNELLE LOCALE
// ============================================================================
class _Hub {
  const _Hub._();

  static const Color bg = Color(0xFFF6F0E4);
  static const Color bgSoft = Color(0xFFFBF7EE);
  static const Color ink = Color(0xFF0B211B);
  static const Color inkSoft = Color(0xFF14342A);
  static const Color emerald = Color(0xFF0E5B3F);
  static const Color emeraldLight = Color(0xFF15946B);
  static const Color gold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFE8C766);
  static const Color terracotta = Color(0xFFC75B39);
  static const Color ochre = Color(0xFFD98E32);
  static const Color indigo = Color(0xFF1E3A5F);
  static const Color plum = Color(0xFF5B2A4A);
  static const Color line = Color(0xFFE7DCC8);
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

/// Catégorie : clés de traduction (titre / sous-titre) + types de contenu.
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

  Timer? _featTimer;
  Timer? _heroTimer;
  int _featIdx = 0;
  int _heroIdx = 0;

  String? _region;
  bool _showAllCountries = false;

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};
  Map<String, String> _countryImg = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _featTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) setState(() => _featIdx++);
    });
    _heroTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) setState(() => _heroIdx++);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _featTimer?.cancel();
    _heroTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) setState(() {});
  }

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
    final items = _all.where((i) => cat.kinds.contains(i.kind)).toList();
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _Hub.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: colors),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(cat.icon, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              af(cat.titleKey),
                              style: const TextStyle(
                                fontFamily: Ad.serif,
                                fontSize: 22,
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
                                fontSize: 12,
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
                          ),
                        ),
                    ],
                  ),
                ),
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
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 26),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final it = items[i];
                            final c = countryByCode(it.countryCode);
                            return InkWell(
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _showDetail(it);
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: _Hub.line),
                                  boxShadow: Ad.shadow(0.03),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: SizedBox(
                                        width: 58,
                                        height: 58,
                                        child: AdPhoto(
                                          url: it.thumbnailUrl,
                                          fallback: AdGradientBox(
                                            icon: AdIcons.forLabel(it.kind),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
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
                                              fontSize: 14,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            [
                                              if (c != null)
                                                '${c.flag} ${c.name}',
                                              if (it.subtitle != null)
                                                it.subtitle!,
                                            ].join(' • '),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: _Hub.muted,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      afIsAr()
                                          ? Icons.chevron_left_rounded
                                          : Icons.chevron_right_rounded,
                                      color: _Hub.muted,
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

  List<AfricaItem> _itemsBy(String kind) =>
      _all.where((i) => i.kind == kind).toList();

  bool _show(List l) => l.isNotEmpty || _isAdmin;

  // ==========================================================================
  // EN-TÊTE DE SECTION INSTITUTIONNEL
  // ==========================================================================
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
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_Hub.emerald, _Hub.gold, _Hub.terracotta],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'THIX HUB',
                style: TextStyle(
                  color: _Hub.terracotta,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: Ad.serif,
                  color: _Hub.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _Hub.muted,
                    fontSize: 12,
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
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: _Hub.emerald,
            ),
          ),
        if (actionText != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: _Hub.soft[0],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: const TextStyle(
                      color: _Hub.emerald,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    afIsAr()
                        ? Icons.arrow_back_rounded
                        : Icons.arrow_forward_rounded,
                    color: _Hub.emerald,
                    size: 14,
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

    final mapImages = _all
        .where((i) => i.kind == 'hero' && i.countryCode == null)
        .map((i) => i.thumbnailUrl)
        .whereType<String>()
        .where((u) => u.startsWith('http'))
        .toList();

    _countryImg = {};
    for (final i in _all) {
      final code = i.countryCode;
      final img = i.thumbnailUrl;
      if (i.kind == 'hero' && code != null && (img ?? '').startsWith('http')) {
        _countryImg.putIfAbsent(code, () => img!);
      }
    }

    final moments = _itemsBy('moment');
    final figures = _itemsBy('figure');
    final videos = _itemsBy('video');
    final wonders = _itemsBy('wonder');
    final cultures = _itemsBy('culture');
    final languages = _itemsBy('language');
    final peoples = _itemsBy('people');

    final sheetChildren = <Widget>[
      _quickHub(),
      const SizedBox(height: 24),
      KeyedSubtree(key: _exploreKey, child: _countriesSection()),
      const SizedBox(height: 24),
      _featuredCountry(),
      const SizedBox(height: 28),
      _categoriesSection(),
      if (_show(figures)) ...[
        const SizedBox(height: 28),
        _figuresSection(figures),
      ],
      const SizedBox(height: 28),
      _servicesSection(),
      const SizedBox(height: 18),
      _afconBanner(),
      const SizedBox(height: 28),
      _editorial(),
      _travelTools(),
      const SizedBox(height: 24),
      _statsStrip(),
      if (_show(moments)) ...[
        const SizedBox(height: 28),
        _mediaSection('moment', af('moments_home'), moments),
      ],
      if (_show(wonders)) ...[
        const SizedBox(height: 28),
        _mediaSection('wonder', af('wonders_home'), wonders),
      ],
      if (_show(videos)) ...[
        const SizedBox(height: 28),
        _mediaSection('video', af('videos_title'), videos),
      ],
      if (_show(cultures)) ...[
        const SizedBox(height: 28),
        _mediaSection('culture', af('cultures'), cultures),
      ],
      if (_show(languages)) ...[
        const SizedBox(height: 28),
        _mediaSection('language', af('langs_home'), languages),
      ],
      if (_show(peoples)) ...[
        const SizedBox(height: 28),
        _mediaSection('people', af('peoples'), peoples),
      ],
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
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.add_rounded, size: 22),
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
            PositionedDirectional(
              end: -90,
              top: 560,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _Hub.gold.withOpacity(0.13),
                ),
              ),
            ),
            PositionedDirectional(
              start: -110,
              top: 1150,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _Hub.emerald.withOpacity(0.08),
                ),
              ),
            ),
            SingleChildScrollView(
              controller: _scrollCtrl,
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _hero(mapImages),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 120),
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
  // HERO PHOTO + GLASSMORPHISM
  // ==========================================================================
  Widget _hero(List<String> images) {
    final mq = MediaQuery.of(context);
    final top = mq.padding.top;
    final n = images.length;

    Widget glassIcon(IconData icon, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AdGlass(
            radius: 22,
            blur: 16,
            tintOpacity: 0.22,
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        );

    return SizedBox(
      height: 540 + top,
      child: ClipRRect(
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(36)),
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
                    _Hub.ink.withOpacity(0.68),
                    _Hub.ink.withOpacity(0.08),
                    _Hub.ink.withOpacity(0.55),
                    _Hub.ink.withOpacity(0.96),
                  ],
                  stops: const [0, 0.38, 0.72, 1],
                ),
              ),
            ),
            PositionedDirectional(
              end: -55,
              top: 105,
              child: Container(
                width: 195,
                height: 195,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.16),
                    width: 26,
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 28,
              top: 165,
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _Hub.goldLight.withOpacity(0.35),
                    width: 1.4,
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: 16,
              end: 12,
              top: top + 10,
              child: Row(
                children: [
                  if (Navigator.of(context).canPop()) ...[
                    glassIcon(
                      afIsAr()
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_new_rounded,
                      () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_Hub.emerald, _Hub.ink],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: _Hub.goldLight, width: 1.4),
                    ),
                    child: const Icon(
                      Icons.public_rounded,
                      color: _Hub.goldLight,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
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
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.7,
                            ),
                          ),
                        ),
                        Text(
                          'THIX HUB',
                          style: TextStyle(
                            color: _Hub.goldLight,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isAdmin) ...[_adminMenu(), const SizedBox(width: 8)],
                  glassIcon(Icons.search_rounded, _openPicker),
                ],
              ),
            ),
            PositionedDirectional(
              start: 22,
              end: 22,
              bottom: 104,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AdGlass(
                    radius: 20,
                    blur: 14,
                    tintOpacity: 0.2,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _Hub.goldLight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          af('hero_kicker'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    af('hero_title'),
                    style: const TextStyle(
                      fontFamily: Ad.serif,
                      color: Colors.white,
                      fontSize: 39,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Text(
                    af('hero_desc'),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _scrollToExplore,
                        icon: Icon(
                          afIsAr()
                              ? Icons.arrow_back_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                        label: Text(
                          af('hero_cta'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _Hub.ink,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: _openAfcon,
                        child: AdGlass(
                          radius: 30,
                          blur: 14,
                          tintOpacity: 0.2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.emoji_events_outlined,
                                color: _Hub.goldLight,
                                size: 17,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'AFCON 2027',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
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
                    const SizedBox(height: 16),
                    Row(
                      children: List.generate(
                        math.min(n, 5),
                        (i) => Container(
                          width: i == (_heroIdx % math.min(n, 5)) ? 24 : 7,
                          height: 4,
                          margin: const EdgeInsetsDirectional.only(end: 6),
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
            PositionedDirectional(
              start: 16,
              end: 16,
              bottom: 22,
              child: GestureDetector(
                onTap: _openPicker,
                child: AdGlass(
                  radius: 22,
                  blur: 18,
                  tintOpacity: 0.22,
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_Hub.goldLight, _Hub.ochre],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: _Hub.ink,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          af('search_ph'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.tune_rounded,
                        color: Colors.white70,
                        size: 19,
                      ),
                      const SizedBox(width: 6),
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
        radius: 22,
        blur: 16,
        tintOpacity: 0.22,
        padding: EdgeInsets.all(10),
        child: Icon(
          Icons.admin_panel_settings_outlined,
          color: Colors.white,
          size: 19,
        ),
      ),
    );
  }

  // ==========================================================================
  // ACCÈS RAPIDES HUB
  // ==========================================================================
  Widget _quickHub() {
    Widget item(
      IconData icon,
      String label,
      int index,
      VoidCallback onTap,
    ) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _Hub.soft[index % _Hub.soft.length],
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(
                    icon,
                    color: _Hub.deep[index % _Hub.deep.length],
                    size: 24,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _Hub.ink,
                    fontSize: 10.5,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _Hub.line),
        boxShadow: Ad.shadow(0.05),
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
  // EXPLORER LES PAYS
  // ==========================================================================
  Widget _countriesSection() {
    final regions = <String>[];
    for (final c in kCountries) {
      if (!regions.contains(c.region)) regions.add(c.region);
    }

    final filtered = orderedCountries()
        .where((c) => _region == null || c.region == _region)
        .toList();
    final canCollapse = _region == null && filtered.length > 12;
    final limit = (!canCollapse || _showAllCountries)
        ? filtered.length
        : math.min(12, filtered.length);
    final visible = filtered.take(limit).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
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
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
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
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 16,
            crossAxisSpacing: 8,
            childAspectRatio: 0.74,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final c in visible) _countryCircle(c)],
          ),
          if (canCollapse) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _showAllCountries = !_showAllCountries),
              icon: Icon(
                _showAllCountries
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 20,
              ),
              label: Text(
                _showAllCountries
                    ? af('collapse')
                    : af('show_all', {'n': '${filtered.length}'}),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _Hub.emerald,
                side: const BorderSide(color: _Hub.line),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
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
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? null : _Hub.bg,
            gradient: selected
                ? const LinearGradient(colors: [_Hub.emerald, _Hub.ink])
                : null,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? _Hub.emerald : _Hub.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _Hub.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _countryCircle(Country c) {
    final th = themeFor(c.code, _profiles);
    final flagFill = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: th.gradient.length >= 2
              ? th.gradient
              : const [_Hub.emerald, _Hub.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(c.flag, style: const TextStyle(fontSize: 27)),
    );

    return InkWell(
      onTap: () => _openCountry(c.code),
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 66,
                height: 66,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_Hub.emerald, _Hub.gold, _Hub.terracotta],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: AdPhoto(url: _countryImg[c.code], fallback: flagFill),
                  ),
                ),
              ),
              PositionedDirectional(
                end: -2,
                bottom: -2,
                child: Container(
                  width: 25,
                  height: 25,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Hub.line),
                    boxShadow: Ad.shadow(0.06),
                  ),
                  child: Text(c.flag, style: const TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            c.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _Hub.ink,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // PAYS À LA UNE
  // ==========================================================================
  Widget _featuredCountry() {
    final list = orderedCountries();
    final c = list[_featIdx % list.length];
    final th = themeFor(c.code, _profiles);
    final f = factsFor(c, _profiles);
    final profile = _profiles[c.code];
    final title =
        (profile?.title.isNotEmpty == true) ? profile!.title : c.name;
    final motto =
        (th.motto ?? '').isNotEmpty ? th.motto! : af('cap_of', {'c': c.capital});

    Widget stat(IconData icon, String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 12, color: _Hub.goldLight),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: KeyedSubtree(
        key: ValueKey(c.code),
        child: Container(
          height: 322,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: Ad.shadow(0.10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AdPhoto(
                  url: _countryImg[c.code],
                  fallback: AdGradientBox(colors: th.gradient),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _Hub.ink.withOpacity(0.18),
                        Colors.transparent,
                        _Hub.ink.withOpacity(0.94),
                      ],
                      stops: const [0, 0.34, 1],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 14,
                  end: 14,
                  top: 14,
                  child: Row(
                    children: [
                      AdGlass(
                        radius: 18,
                        blur: 14,
                        tintOpacity: 0.2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(c.flag, style: const TextStyle(fontSize: 15)),
                            const SizedBox(width: 7),
                            Text(
                              af('featured'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      AdGlass(
                        radius: 16,
                        blur: 14,
                        tintOpacity: 0.18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            5,
                            (i) => Container(
                              width: i == (_featIdx % 5) ? 18 : 6,
                              height: 4,
                              margin:
                                  const EdgeInsetsDirectional.only(end: 4),
                              decoration: BoxDecoration(
                                color: i == (_featIdx % 5)
                                    ? _Hub.goldLight
                                    : Colors.white38,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 20,
                  end: 20,
                  bottom: 96,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: Ad.serif,
                          color: Colors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        motto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.88),
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 12,
                  end: 12,
                  bottom: 12,
                  child: AdGlass(
                    radius: 18,
                    blur: 16,
                    tintOpacity: 0.18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        stat(Icons.groups_outlined, af('pop'), f.population),
                        const SizedBox(width: 10),
                        stat(
                          Icons.location_city_rounded,
                          af('cap'),
                          f.capital,
                        ),
                        const SizedBox(width: 10),
                        stat(Icons.translate_rounded, af('langs'), f.languages),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(onTap: () => _openCountry(c.code)),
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
  // CATÉGORIES COLORÉES
  // ==========================================================================
  Widget _categoriesSection() {
    return Column(
      children: [
        _hubHeader(title: af('cats_title'), subtitle: af('cats_sub')),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.58,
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
      borderRadius: BorderRadius.circular(22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: Ad.shadow(0.06),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -22,
                top: -22,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.13),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.28),
                        ),
                      ),
                      child: Icon(cat.icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 10),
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
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            af(cat.subKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.76),
                              fontSize: 10,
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
  // DÉCOUVERTES À LA UNE
  // ==========================================================================
  Widget _editorial() {
    final merged = <AfricaItem>[
      ..._itemsBy('wonder'),
      ..._itemsBy('culture'),
      ..._itemsBy('video'),
      ..._itemsBy('moment'),
      ..._itemsBy('people'),
    ].take(7).toList();

    if (merged.isEmpty && !_isAdmin) return const SizedBox.shrink();

    AdPhotoCard card(
      AfricaItem m, {
      double? width,
      double? height,
      bool big = false,
    }) {
      final c = countryByCode(m.countryCode);
      return AdPhotoCard(
        width: width,
        height: height,
        imageUrl: m.thumbnailUrl,
        title: m.title,
        subtitle: m.subtitle,
        tag: m.tag,
        flag: c?.flag,
        hasVideo: m.hasVideo,
        titleSize: big ? 23 : 14,
        titleLines: big ? 3 : 2,
        serif: big,
        radius: big ? 28 : 22,
        fallback: themeFor(m.countryCode, _profiles).gradient,
        fallbackIcon: AdIcons.forLabel(m.kind),
        onTap: () => _showDetail(m),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        children: [
          _hubHeader(
            title: af('disc'),
            subtitle: af('disc_sub'),
            onAdd: _isAdmin ? () => _openAdmin(kind: 'wonder') : null,
          ),
          const SizedBox(height: 16),
          if (merged.isEmpty)
            AdEmpty(
              message: af('disc_none'),
              icon: Icons.photo_library_outlined,
              actionLabel: af('publish'),
              onAction: () => _openAdmin(kind: 'wonder'),
            )
          else ...[
            card(merged.first, height: 268, big: true),
            if (merged.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 178,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: merged.length - 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => card(merged[i + 1], width: 218),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ==========================================================================
  // SERVICES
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
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _Hub.line),
            boxShadow: Ad.shadow(0.04),
          ),
          child: GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 16,
            crossAxisSpacing: 10,
            childAspectRatio: 0.80,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (int i = 0; i < kAfricaTileKeys.length; i++)
                () {
                  final k = kAfricaTileKeys[i];
                  final s = serviceByKey(k);
                  return InkWell(
                    onTap: () => openService(context, s),
                    borderRadius: BorderRadius.circular(18),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: _Hub.soft[i % _Hub.soft.length],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            AdIcons.forLabel('$k ${s.tileLabel}'),
                            size: 25,
                            color: _Hub.deep[i % _Hub.deep.length],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _tileText(s.tileLabel),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _Hub.ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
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
  // AFCON 2027
  // ==========================================================================
  Widget _afconBanner() {
    return InkWell(
      onTap: _openAfcon,
      borderRadius: BorderRadius.circular(26),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          height: 108,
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
                end: -28,
                top: -38,
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.16),
                      width: 18,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _Hub.goldLight.withOpacity(0.75),
                          width: 1.3,
                        ),
                      ),
                      child: const Icon(
                        Icons.emoji_events_outlined,
                        color: _Hub.goldLight,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 14),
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
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            af('afcon_sub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        afIsAr()
                            ? Icons.arrow_back_rounded
                            : Icons.arrow_forward_rounded,
                        color: _Hub.emerald,
                        size: 19,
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
  // OUTILS VOYAGEUR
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
        const SizedBox(height: 16),
        SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = tools[i];
              final colors = _Hub.gradients[i % _Hub.gradients.length];
              return InkWell(
                onTap: () => openService(context, s),
                borderRadius: BorderRadius.circular(22),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 152,
                    padding: const EdgeInsets.all(14),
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
                          end: -24,
                          top: -24,
                          child: Container(
                            width: 76,
                            height: 76,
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
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.28),
                                ),
                              ),
                              child: Icon(
                                AdIcons.forLabel('${keys[i]} ${s.title}'),
                                size: 20,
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
                                fontSize: 12.5,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Icon(
                              afIsAr()
                                  ? Icons.arrow_back_rounded
                                  : Icons.arrow_forward_rounded,
                              color: Colors.white70,
                              size: 16,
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
  // CHIFFRES CLÉS + BANDEAU
  // ==========================================================================
  Widget _statsStrip() {
    final moments = _itemsBy('moment').map((m) => m.title).toList();
    final texts = <String>[
      ...moments,
      af('africa_day'),
      af('n_countries'),
      'ZLECAf',
      'Agenda 2063',
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_Hub.ink, _Hub.emerald, _Hub.indigo],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.11),
                ),
                child: Ticker(texts: texts),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedStat(
                      value: 54,
                      decimals: 0,
                      suffix: '',
                      label: af('st_countries'),
                    ),
                  ),
                  Expanded(
                    child: AnimatedStat(
                      value: 5,
                      decimals: 0,
                      suffix: '',
                      label: af('st_regions'),
                    ),
                  ),
                  Expanded(
                    child: AnimatedStat(
                      value: 1.5,
                      decimals: 1,
                      suffix: ' Md',
                      label: af('st_people'),
                    ),
                  ),
                  Expanded(
                    child: AnimatedStat(
                      value: 30.3,
                      decimals: 1,
                      suffix: ' M km²',
                      label: af('st_area'),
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

  // ==========================================================================
  // SECTIONS MULTIMÉDIA
  // ==========================================================================
  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return Column(
      children: [
        _hubHeader(
          title: title,
          onAdd: _isAdmin ? () => _openAdmin(kind: kind) : null,
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          AdEmpty(
            message: af('none_pub'),
            icon: AdIcons.forLabel(title),
            actionLabel: _isAdmin ? af('publish') : null,
            onAction: _isAdmin ? () => _openAdmin(kind: kind) : null,
          )
        else
          SizedBox(
            height: 188,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _mediaCard(items[i], i),
            ),
          ),
      ],
    );
  }

  Widget _mediaCard(AfricaItem m, int index) {
    final th = themeFor(m.countryCode, _profiles);
    final c = countryByCode(m.countryCode);
    return AdPhotoCard(
      width: 230,
      imageUrl: m.thumbnailUrl,
      title: m.title,
      subtitle: m.subtitle,
      tag: m.tag,
      flag: c?.flag,
      hasVideo: m.hasVideo,
      radius: 24,
      fallback: m.countryCode != null ? th.gradient : null,
      fallbackIcon: AdIcons.forLabel(m.kind),
      onTap: () => _showDetail(m),
    );
  }

  // ==========================================================================
  // FIGURES EMBLÉMATIQUES
  // ==========================================================================
  Widget _figuresSection(List<AfricaItem> figures) {
    return Column(
      children: [
        _hubHeader(
          title: af('figures'),
          onAdd: _isAdmin ? () => _openAdmin(kind: 'figure') : null,
        ),
        const SizedBox(height: 16),
        if (figures.isEmpty)
          AdEmpty(
            message: af('fig_none'),
            icon: Icons.history_edu_outlined,
            actionLabel: _isAdmin ? af('publish') : null,
            onAction: _isAdmin ? () => _openAdmin(kind: 'figure') : null,
          )
        else
          SizedBox(
            height: 160,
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
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 110,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _Hub.line),
                      boxShadow: Ad.shadow(0.03),
                    ),
                    child: Column(
                      children: [
                        AdPortrait(
                          url: f.imageUrl,
                          name: f.title,
                          size: 66,
                          ringColor: _Hub.soft[i % _Hub.soft.length],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          f.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: _Hub.ink,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${c?.flag ?? ''} ${f.subtitle ?? ''}'.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: _Hub.muted,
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
    );
  }
}
