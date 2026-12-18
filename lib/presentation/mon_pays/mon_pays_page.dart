// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRIQUE DÉCOUVERTE v9 — HOME AFRIQUE (THIX HUB)
// fr · en · sw · ar selon la langue du système (arabe en lecture RTL)
// • Fond blanc, aucune couleur or
// • Pays en petits cercles
// • Figures emblématiques sous les catégories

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

export 'africa/africa_core.dart' show isAdminProvider, AfricaItem, africaContentProvider;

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
  _Cat('cat1', 'cat1s', Icons.museum_outlined, ['culture', 'wonder', 'people', 'language']),
  _Cat('cat2', 'cat2s', Icons.travel_explore_outlined, ['wonder', 'video', 'event']),
  _Cat('cat3', 'cat3s', Icons.trending_up_rounded, ['economy', 'opportunity']),
  _Cat('cat4', 'cat4s', Icons.account_balance_outlined, ['authority', 'institution']),
  _Cat('cat5', 'cat5s', Icons.newspaper_outlined, ['news', 'moment']),
  _Cat('cat6', 'cat6s', Icons.history_edu_outlined, ['historical', 'figure', 'moment']),
];

class AfricaDecouvertePage extends ConsumerStatefulWidget {
  const AfricaDecouvertePage({super.key});

  @override
  ConsumerState<AfricaDecouvertePage> createState() => _AfricaDecouvertePageState();
}

class _AfricaDecouvertePageState extends ConsumerState<AfricaDecouvertePage> with WidgetsBindingObserver {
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

  // ─── Actions ────────────────────────────────────────────────────────────
  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white, fontSize: 13)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: Ad.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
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

  void _openCategory(_Cat cat) {
    HapticFeedback.lightImpact();
    final items = _all.where((i) => cat.kinds.contains(i.kind)).toList();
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                  child: Row(
                    children: [
                      Icon(cat.icon, color: Ad.goldDeep, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(af(cat.titleKey),
                            style: const TextStyle(
                                fontFamily: Ad.serif, fontSize: 21, fontWeight: FontWeight.w700, color: Ad.ink)),
                      ),
                      if (_isAdmin)
                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            _openAdmin(kind: cat.kinds.first);
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded, color: Ad.goldDeep),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: AdEmpty(message: af('cat_empty'), icon: cat.icon),
                          ),
                        )
                      : ListView.separated(
                          controller: ctrl,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Ad.line),
                          itemBuilder: (_, i) {
                            final it = items[i];
                            final c = countryByCode(it.countryCode);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(vertical: 4),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: AdPhoto(
                                    url: it.thumbnailUrl,
                                    fallback: AdGradientBox(icon: AdIcons.forLabel(it.kind)),
                                  ),
                                ),
                              ),
                              title: Text(it.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: Ad.ink, fontSize: 14)),
                              subtitle: Text(
                                [if (c != null) '${c.flag} ${c.name}', if (it.subtitle != null) it.subtitle!].join(' • '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Ad.muted, fontSize: 12),
                              ),
                              trailing: Icon(afIsAr() ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                                  color: Ad.muted),
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _showDetail(it);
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
      KeyedSubtree(key: _exploreKey, child: _countriesSection()),
      const SizedBox(height: 22),
      _featuredCountry(),
      const SizedBox(height: 26),
      _categoriesSection(),
      if (_show(figures)) ...[
        const SizedBox(height: 26),
        _figuresSection(figures),
      ],
      const SizedBox(height: 26),
      _editorial(),
      _servicesSection(),
      const SizedBox(height: 18),
      _afconBanner(),
      const SizedBox(height: 26),
      _travelTools(),
      const SizedBox(height: 22),
      _statsStrip(),
      if (_show(moments)) ...[
        const SizedBox(height: 26),
        _mediaSection('moment', af('moments_home'), moments),
      ],
      if (_show(wonders)) ...[
        const SizedBox(height: 26),
        _mediaSection('wonder', af('wonders_home'), wonders),
      ],
      if (_show(videos)) ...[
        const SizedBox(height: 26),
        _mediaSection('video', af('videos_title'), videos),
      ],
      if (_show(cultures)) ...[
        const SizedBox(height: 26),
        _mediaSection('culture', af('cultures'), cultures),
      ],
      if (_show(languages)) ...[
        const SizedBox(height: 26),
        _mediaSection('language', af('langs_home'), languages),
      ],
      if (_show(peoples)) ...[
        const SizedBox(height: 26),
        _mediaSection('people', af('peoples'), peoples),
      ],
    ];

    return afDirection(
      Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.small(
                onPressed: () => _openAdmin(kind: 'hero'),
                backgroundColor: Ad.ink,
                foregroundColor: Colors.white,
                tooltip: af('publish'),
                child: const Icon(Icons.add_rounded, size: 22),
              )
            : null,
        body: SingleChildScrollView(
          controller: _scrollCtrl,
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              _hero(mapImages),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 120),
                child: Column(children: sheetChildren),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HERO PHOTO ────────────────────────────────────────────────────────
  Widget _hero(List<String> images) {
    final mq = MediaQuery.of(context);
    final top = mq.padding.top;
    final n = images.length;

    Widget glassIcon(IconData icon, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AdGlass(
            radius: 22,
            blur: 12,
            tintOpacity: 0.2,
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        );

    return SizedBox(
      height: 470 + top,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: KeyedSubtree(
                key: ValueKey(n == 0 ? -1 : _heroIdx % n),
                child: n == 0
                    ? const AdGradientBox(colors: [Ad.inkSoft, Ad.ink])
                    : KenBurns(
                        child: AdPhoto(
                          url: images[_heroIdx % n],
                          fallback: const AdGradientBox(colors: [Ad.inkSoft, Ad.ink]),
                        ),
                      ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Ad.ink.withOpacity(0.6), Ad.ink.withOpacity(0.12), Ad.ink.withOpacity(0.92)],
                  stops: const [0, 0.4, 1],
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
                    glassIcon(afIsAr() ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                        () => Navigator.of(context).maybePop()),
                    const SizedBox(width: 10),
                  ],
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Ad.ink.withOpacity(0.7),
                      shape: BoxShape.circle,
                      border: Border.all(color: Ad.gold, width: 1.3),
                    ),
                    child: const Icon(Icons.public_rounded, color: Ad.gold, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('AFRIQUE DÉCOUVERTE',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6)),
                        ),
                        Text('THIX HUB',
                            style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.4)),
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
              bottom: 92,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(af('hero_kicker'),
                      style: const TextStyle(
                          color: Ad.gold, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 2.2)),
                  const SizedBox(height: 10),
                  Text(
                    af('hero_title'),
                    style: const TextStyle(
                        fontFamily: Ad.serif,
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        height: 1.1),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    af('hero_desc'),
                    style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 13.5, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _scrollToExplore,
                    icon: Icon(afIsAr() ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 18),
                    label: Text(af('hero_cta'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Ad.ink,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                  ),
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
                  radius: 18,
                  tintOpacity: 0.2,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(af('search_ph'),
                            style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13.5)),
                      ),
                      const Icon(Icons.tune_rounded, color: Colors.white70, size: 18),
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
        blur: 12,
        tintOpacity: 0.2,
        padding: EdgeInsets.all(9),
        child: Icon(Icons.admin_panel_settings_outlined, color: Colors.white, size: 19),
      ),
    );
  }

  // ─── EXPLORER LES PAYS (petits cercles) ────────────────────────────────
  Widget _countriesSection() {
    final regions = <String>[];
    for (final c in kCountries) {
      if (!regions.contains(c.region)) regions.add(c.region);
    }
    final filtered = orderedCountries().where((c) => _region == null || c.region == _region).toList();
    final canCollapse = _region == null && filtered.length > 12;
    final limit = (!canCollapse || _showAllCountries) ? filtered.length : math.min(12, filtered.length);
    final visible = filtered.take(limit).toList();

    return Column(
      children: [
        AdSectionHeader(
          title: af('countries_title', {'n': '${kCountries.length}'}),
          subtitle: af('countries_sub'),
          actionText: af('search'),
          onAction: _openPicker,
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              _regionChip(af('all'), _region == null, () => setState(() => _region = null)),
              for (final r in regions) _regionChip(afRegionShort(r), _region == r, () => setState(() => _region = r)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 14,
          crossAxisSpacing: 8,
          childAspectRatio: 0.78,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final c in visible) _countryCircle(c)],
        ),
        if (canCollapse) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showAllCountries = !_showAllCountries),
            icon: Icon(_showAllCountries ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 20),
            label: Text(_showAllCountries ? af('collapse') : af('show_all', {'n': '${filtered.length}'}),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ad.ink,
              side: const BorderSide(color: Ad.line),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
          ),
        ],
      ],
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
            color: selected ? Ad.ink : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? Ad.ink : Ad.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Ad.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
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
          colors: th.gradient.length >= 2 ? th.gradient : [Ad.inkSoft, Ad.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(c.flag, style: const TextStyle(fontSize: 28)),
    );

    return InkWell(
      onTap: () => _openCountry(c.code),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Ad.line, width: 1.5),
              boxShadow: Ad.shadow(0.05),
            ),
            child: ClipOval(
              child: AdPhoto(url: _countryImg[c.code], fallback: flagFill),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            c.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Ad.ink, fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.15),
          ),
        ],
      ),
    );
  }

  // ─── PAYS À LA UNE ─────────────────────────────────────────────────────
  Widget _featuredCountry() {
    final list = orderedCountries();
    final c = list[_featIdx % list.length];
    final th = themeFor(c.code, _profiles);
    final f = factsFor(c, _profiles);
    final profile = _profiles[c.code];
    final title = (profile?.title.isNotEmpty == true) ? profile!.title : c.name;
    final motto = (th.motto ?? '').isNotEmpty ? th.motto! : af('cap_of', {'c': c.capital});

    Widget stat(IconData icon, String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, size: 12, color: Ad.gold),
                const SizedBox(width: 4),
                Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
              ]),
              const SizedBox(height: 3),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: KeyedSubtree(
        key: ValueKey(c.code),
        child: SizedBox(
          height: 270,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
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
                      colors: [Colors.transparent, Ad.ink.withOpacity(0.9)],
                      stops: const [0.3, 1],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 14,
                  top: 14,
                  child: AdGlass(
                    radius: 18,
                    blur: 12,
                    tintOpacity: 0.2,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(c.flag, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 7),
                        Text(af('featured'),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 18,
                  end: 18,
                  bottom: 82,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: Ad.serif,
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(motto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 12.5, height: 1.3)),
                    ],
                  ),
                ),
                PositionedDirectional(
                  start: 12,
                  end: 12,
                  bottom: 12,
                  child: AdGlass(
                    radius: 16,
                    tintOpacity: 0.18,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        stat(Icons.groups_outlined, af('pop'), f.population),
                        const SizedBox(width: 10),
                        stat(Icons.location_city_rounded, af('cap'), f.capital),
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

  // ─── EXPLORER PAR CATÉGORIES ───────────────────────────────────────────
  Widget _categoriesSection() {
    return Column(
      children: [
        AdSectionHeader(
          title: af('cats_title'),
          subtitle: af('cats_sub'),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.95,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final cat in _kCats)
              InkWell(
                onTap: () => _openCategory(cat),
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
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Ad.ink,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(cat.icon, color: Colors.white, size: 21),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(af(cat.titleKey),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Ad.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.15)),
                            const SizedBox(height: 3),
                            Text(af(cat.subKey),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Ad.muted, fontSize: 10)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ─── DÉCOUVERTES À LA UNE (éditorial) ──────────────────────────────────
  Widget _editorial() {
    final merged = <AfricaItem>[
      ..._itemsBy('wonder'),
      ..._itemsBy('culture'),
      ..._itemsBy('video'),
      ..._itemsBy('moment'),
      ..._itemsBy('people'),
    ].take(7).toList();

    if (merged.isEmpty && !_isAdmin) return const SizedBox.shrink();

    AdPhotoCard card(AfricaItem m, {double? width, double? height, bool big = false}) {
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
        titleSize: big ? 22 : 14,
        titleLines: big ? 3 : 2,
        serif: big,
        radius: big ? 26 : 20,
        fallback: themeFor(m.countryCode, _profiles).gradient,
        fallbackIcon: AdIcons.forLabel(m.kind),
        onTap: () => _showDetail(m),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        children: [
          AdSectionHeader(
            title: af('disc'),
            subtitle: af('disc_sub'),
            onAdd: _isAdmin ? () => _openAdmin(kind: 'wonder') : null,
          ),
          const SizedBox(height: 14),
          if (merged.isEmpty)
            AdEmpty(
              message: af('disc_none'),
              icon: Icons.photo_library_outlined,
              actionLabel: af('publish'),
              onAction: () => _openAdmin(kind: 'wonder'),
            )
          else ...[
            card(merged.first, height: 250, big: true),
            if (merged.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 170,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: merged.length - 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => card(merged[i + 1], width: 210),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ─── SERVICES ──────────────────────────────────────────────────────────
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
        AdSectionHeader(
          title: af('svc'),
          actionText: af('see_more'),
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AllServicesPage()),
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 14,
          crossAxisSpacing: 10,
          childAspectRatio: 0.84,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final k in kAfricaTileKeys)
              () {
                final s = serviceByKey(k);
                return InkWell(
                  onTap: () => openService(context, s),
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
                        child: Icon(AdIcons.forLabel('$k ${s.tileLabel}'), size: 24, color: Ad.ink),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _tileText(s.tileLabel),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Ad.text, fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.2),
                      ),
                    ],
                  ),
                );
              }(),
          ],
        ),
      ],
    );
  }

  // ─── AFCON 2027 ────────────────────────────────────────────────────────
  Widget _afconBanner() {
    return InkWell(
      onTap: _openAfcon,
      borderRadius: BorderRadius.circular(22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 96,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Ad.ink, Ad.inkSoft],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Ad.gold, width: 1.3),
                ),
                child: const Icon(Icons.emoji_events_outlined, color: Ad.gold, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('AFCON 2027',
                        style: TextStyle(
                            fontFamily: Ad.serif,
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(af('afcon_sub'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.25)),
                  ],
                ),
              ),
              Icon(afIsAr() ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, color: Ad.gold, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ─── OUTILS VOYAGEUR ───────────────────────────────────────────────────
  Widget _travelTools() {
    final keys = ['itineraire', 'checklist', 'sos', 'traducteur', 'quiz'];
    final tools = keys.map(serviceByKey).toList();
    return Column(
      children: [
        AdSectionHeader(
          title: af('travel'),
          actionText: af('all_services'),
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AllServicesPage()),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = tools[i];
              return InkWell(
                onTap: () => openService(context, s),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 144,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Ad.line),
                    boxShadow: Ad.shadow(0.04),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Ad.goldSoft,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(AdIcons.forLabel('${keys[i]} ${s.title}'), size: 19, color: Ad.goldDeep),
                      ),
                      const Spacer(),
                      Text(
                        s.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Ad.ink, fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.15),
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

  // ─── CHIFFRES CLÉS + BANDEAU ───────────────────────────────────────────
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
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Ad.ink, Ad.inkSoft],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 34,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.12)),
                child: Ticker(texts: texts),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              child: Row(
                children: [
                  Expanded(child: AnimatedStat(value: 54, decimals: 0, suffix: '', label: af('st_countries'))),
                  Expanded(child: AnimatedStat(value: 5, decimals: 0, suffix: '', label: af('st_regions'))),
                  Expanded(child: AnimatedStat(value: 1.5, decimals: 1, suffix: ' Md', label: af('st_people'))),
                  Expanded(child: AnimatedStat(value: 30.3, decimals: 1, suffix: ' M km²', label: af('st_area'))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SECTIONS MULTIMÉDIA ───────────────────────────────────────────────
  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return Column(
      children: [
        AdSectionHeader(title: title, onAdd: _isAdmin ? () => _openAdmin(kind: kind) : null),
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
            height: 170,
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
      width: 216,
      imageUrl: m.thumbnailUrl,
      title: m.title,
      subtitle: m.subtitle,
      tag: m.tag,
      flag: c?.flag,
      hasVideo: m.hasVideo,
      fallback: m.countryCode != null ? th.gradient : null,
      fallbackIcon: AdIcons.forLabel(m.kind),
      onTap: () => _showDetail(m),
    );
  }

  Widget _figuresSection(List<AfricaItem> figures) {
    return Column(
      children: [
        AdSectionHeader(
          title: af('figures'),
          onAdd: _isAdmin ? () => _openAdmin(kind: 'figure') : null,
        ),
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
            height: 136,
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
                    width: 96,
                    child: Column(
                      children: [
                        AdPortrait(url: f.imageUrl, name: f.title, size: 68, ringColor: Ad.goldSoft),
                        const SizedBox(height: 7),
                        Text(
                          f.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w700, color: Ad.ink, height: 1.2),
                        ),
                        Text(
                          '${c?.flag ?? ''} ${f.subtitle ?? ''}'.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: Ad.muted),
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
