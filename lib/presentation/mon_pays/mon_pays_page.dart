// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE v5 — Accueil au design THIX HUB
// • Hero « AFRIQUE DÉCOUVERTE » avec la carte de l'Afrique
// • Choisissez un pays (drapeaux) → carte pays (population, capitale, langues)
// • Explorez le pays / l'Afrique (grille de modules)
// • Bannière AFCON 2027, outils voyageur, contenu publié par l'admin
// • RDC : providers, routes et admin existants conservés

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
import 'africa/africa_hero.dart';
import 'africa/africa_modules.dart';

export 'africa/africa_core.dart' show isAdminProvider, AfricaItem, africaContentProvider;

// ============================================================================
// WRAPPER (routeur inchangé)
// ============================================================================
class MonPaysPage extends StatelessWidget {
  const MonPaysPage({super.key});

  @override
  Widget build(BuildContext context) => const AfricaDecouvertePage();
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

  String? _country;

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};
  CountryTheme _t = kPanTheme;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  // ─── Actions ────────────────────────────────────────────────────────────
  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: Af.navyDeep,
    ));
  }

  void _go(String route) {
    HapticFeedback.lightImpact();
    context.push(route);
  }

  void _selectCountry(String? code) {
    HapticFeedback.selectionClick();
    setState(() => _country = code);
  }

  Future<void> _openPicker() async {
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

  void _showDetail(AfricaItem item) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(
        item: item,
        theme: themeFor(item.countryCode ?? _country, _profiles),
        onOpenCountry: _selectCountry,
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
      _toast('Hub CAN 2027 : bientôt branché ici');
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
  List<AfricaItem> _itemsBy(String kind) => _all
      .where((i) => i.kind == kind && (_country == null ? true : i.countryCode == _country))
      .toList();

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

  List<HeroSlide> _countrySlides() {
    final slides = <HeroSlide>[];
    final code = _country;
    for (final i in _all.where((i) => i.kind == 'hero' && i.countryCode == code)) {
      slides.add(HeroSlide(i.thumbnailUrl, onTap: () => _showDetail(i)));
    }
    if (code == kDrcCode) {
      final banners = ref.watch(heroBannersProvider).valueOrNull ?? const <HeroBanner>[];
      for (final b in banners) {
        slides.add(HeroSlide(b.imageUrl));
      }
    }
    return slides;
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _isAdmin = ref.watch(isAdminProvider).value ?? false;
    _all = ref.watch(africaContentProvider).valueOrNull ?? const <AfricaItem>[];
    _profiles = profilesOf(_all);
    final country = countryByCode(_country);
    _t = themeFor(_country, _profiles);
    final isDrc = _country == kDrcCode;

    final mapImages = _all
        .where((i) => i.kind == 'hero' && i.countryCode == null)
        .map((i) => i.thumbnailUrl)
        .whereType<String>()
        .where((u) => u.startsWith('http'))
        .toList();

    final moments = _itemsBy('moment');
    final videos = _itemsBy('video');
    final figures = _itemsBy('figure');
    final authorities = _entries('authority');
    final news = _entries('news');
    final provinces = _entries('province');
    final citizens = _entries('citizen');
    final historical = _entries('historical');

    final mq = MediaQuery.of(context);
    final heroHeight = 430 + mq.padding.top;

    final sheetChildren = <Widget>[
      _chooser(),
      const SizedBox(height: 16),
      _countryCard(country),
      const SizedBox(height: 22),
      KeyedSubtree(key: _exploreKey, child: _exploreSection(country)),
      const SizedBox(height: 18),
      _afconBanner(country),
      if (country == null) ...[
        const SizedBox(height: 22),
        _travelTools(),
      ],
      if (country != null) ...[
        if (isDrc) ...[
          const SizedBox(height: 22),
          _drcAuthorities(),
          const SizedBox(height: 18),
          _drcNews(),
          const SizedBox(height: 18),
          _drcProvinces(),
          const SizedBox(height: 18),
          _drcCitizens(),
        ] else ...[
          if (authorities.isNotEmpty) ...[const SizedBox(height: 22), _authoritiesCard(authorities)],
          if (news.isNotEmpty) ...[const SizedBox(height: 18), _newsCard(news)],
          if (provinces.isNotEmpty) ...[const SizedBox(height: 18), _provincesCard(provinces)],
          if (citizens.isNotEmpty) ...[const SizedBox(height: 18), _citizensCard(citizens)],
        ],
      ],
      if (moments.isNotEmpty || (_isAdmin && country == null)) ...[
        const SizedBox(height: 22),
        _mediaSection(
          kind: 'moment',
          title: country == null ? 'Ce qui marque le temps' : 'Temps forts',
          items: moments,
        ),
      ],
      if (videos.isNotEmpty) ...[
        const SizedBox(height: 18),
        _mediaSection(kind: 'video', title: 'Vidéos & Reportages', items: videos, video: true),
      ],
      if (figures.isNotEmpty || (_isAdmin && country == null)) ...[
        const SizedBox(height: 18),
        _figuresSection(figures),
      ],
      if (country != null) ...[
        if (isDrc) ...[const SizedBox(height: 18), _drcHistorical(), const SizedBox(height: 18), _alertsRow()]
        else if (historical.isNotEmpty) ...[const SizedBox(height: 18), _historicalCard(historical)],
      ],
    ];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      extendBodyBehindAppBar: true,
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openAdmin(kind: 'hero'),
              backgroundColor: Af.gold,
              foregroundColor: Af.navyDeep,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Publier', style: TextStyle(fontWeight: FontWeight.w900)),
            )
          : null,
      body: SingleChildScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: heroHeight + 40,
              child: const ColoredBox(color: Af.navyDeep),
            ),
            Column(
              children: [
                AfricaHeroHeader(
                  anim: _bgCtrl,
                  images: mapImages,
                  onSearch: _openPicker,
                  onCta: () {
                    _selectCountry(null);
                    _scrollToExplore();
                  },
                  onBack: Navigator.of(context).canPop() ? () => Navigator.of(context).maybePop() : null,
                  adminButton: _isAdmin ? _adminMenu() : null,
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
                  decoration: const BoxDecoration(
                    color: ThixPolicy.surfaceSoft,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Column(
                      key: ValueKey(_country ?? 'africa'),
                      children: sheetChildren,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
      child: const Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.admin_panel_settings_rounded, color: Af.gold, size: 26),
      ),
    );
  }

  // ─── CHOISISSEZ UN PAYS ────────────────────────────────────────────────
  Widget _chooser() {
    final list = orderedCountries();
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Af.gold.withOpacity(0.22),
                shape: BoxShape.circle,
              ),
              child: const Text('🌍', style: TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choisissez un pays',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Af.navy)),
                  Text('Découvrez un pays, sa culture et ses opportunités',
                      style: TextStyle(fontSize: 11.5, color: ThixPolicy.textSecondary)),
                ],
              ),
            ),
            InkWell(
              onTap: _openPicker,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Af.navy.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Voir tous',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Af.navy)),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Af.navy),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              if (i == 0) return _flagChip('🌍', 'Afrique', _country == null, () => _selectCountry(null));
              final c = list[i - 1];
              return _flagChip(c.flag, c.name, _country == c.code, () => _selectCountry(c.code));
            },
          ),
        ),
      ],
    );
  }

  Widget _flagChip(String flag, String name, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 72,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? Af.gold : Colors.transparent, width: 2.2),
                boxShadow: selected
                    ? [BoxShadow(color: Af.gold.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))]
                    : ThixPolicy.shadowCard(opacity: 0.06),
              ),
              child: Text(flag, style: const TextStyle(fontSize: 36)),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: Af.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CARTE PAYS / AFRIQUE ──────────────────────────────────────────────
  Widget _countryCard(Country? c) {
    final slides = _countrySlides();
    if (c == null) {
      return CountryHeroCard(
        theme: kPanTheme,
        slides: slides,
        anim: _bgCtrl,
        flag: '🌍',
        title: 'Afrique',
        motto: '54 nations, un seul continent',
        locationLabel: 'Afrique',
        ctaLabel: "Découvrir l'Afrique",
        stats: const [
          StatLine(Icons.groups_rounded, 'Population', '≈ 1,5 Md'),
          StatLine(Icons.public_rounded, 'Pays', '54'),
          StatLine(Icons.landscape_rounded, 'Superficie', '≈ 30,3 M km²'),
        ],
        onCta: _scrollToExplore,
      );
    }
    final f = factsFor(c, _profiles);
    final profile = _profiles[c.code];
    return CountryHeroCard(
      theme: _t,
      slides: slides,
      anim: _bgCtrl,
      flag: c.flag,
      title: (profile?.title.isNotEmpty == true) ? profile!.title : c.name,
      motto: (_t.motto ?? '').isNotEmpty ? _t.motto! : 'Capitale : ${c.capital}',
      locationLabel: c.name,
      ctaLabel: 'Découvrir ${withArt(c)}',
      stats: [
        StatLine(Icons.groups_rounded, 'Population', f.population),
        StatLine(Icons.account_balance_rounded, 'Capitale', f.capital),
        StatLine(Icons.translate_rounded, 'Langues', f.languages),
      ],
      onCta: _scrollToExplore,
    );
  }

  // ─── EXPLOREZ ──────────────────────────────────────────────────────────
  Widget _exploreSection(Country? c) {
    final title = c == null ? "Explorez l'Afrique" : 'Explorez ${withArt(c)}';
    return Column(
      children: [
        Row(
          children: [
            Container(width: 4, height: 22, color: _t.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Af.navy)),
            ),
            InkWell(
              onTap: () {
                if (c == null) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AllServicesPage()));
                } else {
                  openAllOfCountry(context, c);
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Row(
                  children: [
                    Text('Voir plus',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Af.royal)),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Af.royal),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.8,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: c == null
              ? [
                  for (final k in kAfricaTileKeys)
                    () {
                      final s = serviceByKey(k);
                      return _tile(s.tileLabel, s.emoji, () => openService(context, s));
                    }(),
                ]
              : [
                  for (final t in kCountryTiles) _tile(t.label, t.emoji, () => openCountryTile(context, t, c)),
                ],
        ),
      ],
    );
  }

  Widget _tile(String label, String emoji, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Af.cream,
            boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
          ),
          child: Column(
            children: [
              Expanded(
                flex: 11,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFD9E6FF), Color(0xFFEFF4FF)],
                    ),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 34)),
                ),
              ),
              Expanded(
                flex: 9,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 9.8, fontWeight: FontWeight.w800, color: Af.navy, height: 1.2),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 14, color: Af.navy),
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

  // ─── AFCON 2027 ────────────────────────────────────────────────────────
  Widget _afconBanner(Country? c) {
    final who = c == null ? "L'Afrique" : capitalizeFirst(withArt(c));
    return InkWell(
      onTap: _openAfcon,
      borderRadius: BorderRadius.circular(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 104,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Af.navyDeep, Af.navy, Color(0xFF123C97)]),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -6,
                bottom: -14,
                child: Opacity(opacity: 0.9, child: const Text('⚽', style: TextStyle(fontSize: 76))),
              ),
              Positioned(
                left: 12,
                top: 14,
                child: const Text('🏆', style: TextStyle(fontSize: 58)),
              ),
              Positioned(
                left: 84,
                right: 70,
                top: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('AFCON 2027',
                        style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                    Text('$who vibre au rythme du football africain !',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, height: 1.25)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Af.gold,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("Découvrir l'AFCON 2027",
                              style: TextStyle(color: Af.navyDeep, fontWeight: FontWeight.w900, fontSize: 11)),
                          Icon(Icons.chevron_right_rounded, size: 14, color: Af.navyDeep),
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

  // ─── OUTILS VOYAGEUR (Afrique) ─────────────────────────────────────────
  Widget _travelTools() {
    final tools = ['itineraire', 'checklist', 'sos', 'traducteur', 'quiz'].map(serviceByKey).toList();
    return Column(
      children: [
        _header('Préparez votre voyage', onAction: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AllServicesPage()));
        }, action: 'Tous les services'),
        const SizedBox(height: 12),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = tools[i];
              final g = Af.palettes[i % Af.palettes.length];
              return InkWell(
                onTap: () => openService(context, s),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 170,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: g,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.emoji, style: const TextStyle(fontSize: 30)),
                      const Spacer(),
                      Text(s.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, height: 1.15)),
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

  // ─── SECTIONS MULTIMÉDIA ───────────────────────────────────────────────
  Widget _header(String title, {String? action, VoidCallback? onAction, VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(width: 4, height: 22, color: _t.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Af.navy)),
        ),
        if (onAdd != null && _isAdmin)
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: Af.red.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, size: 16, color: Af.red),
            ),
          ),
        if (action != null && onAction != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Text(action,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Af.royal)),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: Af.royal),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _mediaSection({
    required String kind,
    required String title,
    required List<AfricaItem> items,
    bool video = false,
  }) {
    return Column(
      children: [
        _header(title, onAdd: () => _openAdmin(kind: kind)),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _empty('Aucun contenu. Utilisez + pour en ajouter.')
        else
          SizedBox(
            height: video ? 170 : 160,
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
    final g = m.countryCode != null ? themeFor(m.countryCode, _profiles).gradient : Af.palettes[index % Af.palettes.length];
    final th = themeFor(m.countryCode ?? _country, _profiles);
    final img = m.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    final c = countryByCode(m.countryCode);

    return InkWell(
      onTap: () => _showDetail(m),
      borderRadius: BorderRadius.circular(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 235,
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.55),
                      border: Border.all(color: th.accent, width: 1.5),
                    ),
                    child: Icon(Icons.play_arrow_rounded, color: th.accent, size: 28),
                  ),
                ),
              if (c != null && _country == null)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                    child: Text(c.flag, style: const TextStyle(fontSize: 14)),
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
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(6)),
                        child: Text(m.tag!.toUpperCase(),
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: th.onAccent)),
                      ),
                    const SizedBox(height: 6),
                    Text(m.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, height: 1.15)),
                    if (m.subtitle != null)
                      Text(m.subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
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
    return Column(
      children: [
        _header('Figures emblématiques', onAdd: () => _openAdmin(kind: 'figure')),
        const SizedBox(height: 12),
        if (figures.isEmpty)
          _empty('Aucune figure. Utilisez + pour en ajouter.')
        else
          SizedBox(
            height: 150,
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
                    width: 104,
                    child: Column(
                      children: [
                        ProfileAvatar(
                            imageUrl: f.imageUrl,
                            name: f.title,
                            radius: 36,
                            theme: themeFor(f.countryCode ?? _country, _profiles)),
                        const SizedBox(height: 8),
                        Text(f.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800, color: Af.navy, height: 1.2)),
                        Text('${c?.flag ?? '🌍'} ${f.subtitle ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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

  // ═══════════════════════════════════════════════════════════════════════
  // SECTIONS PAR PAYS (design commun, données RDC ou admin)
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

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ThixPolicy.card,
          borderRadius: BorderRadius.circular(22),
          boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
        ),
        child: child,
      );

  // ─── Autorités ─────────────────────────────────────────────────────────
  Widget _authoritiesCard(List<_Entry> list, {String? firstTag, VoidCallback? onAction, VoidCallback? onAdd}) {
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header('Les Hautes Autorités',
            action: 'Annuaire',
            onAction: onAction ?? () => _showAll('Les Hautes Autorités', list),
            onAdd: onAdd ?? () => _openAdmin(kind: 'authority')),
        const SizedBox(height: 12),
        if (list.isEmpty) _empty('Aucune autorité enregistrée') else _authoritiesBlock(list, firstTag),
      ],
    ));
  }

  Widget _authoritiesBlock(List<_Entry> list, String? firstTag) {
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
              color: ThixPolicy.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _t.accent.withOpacity(0.7), width: 1.5),
            ),
            child: Row(
              children: [
                ProfileAvatar(imageUrl: first.imageUrl, name: first.title, radius: 32, theme: _t),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _t.night, borderRadius: BorderRadius.circular(6)),
                        child: Text((firstTag ?? first.tag ?? 'HAUTE AUTORITÉ').toUpperCase(),
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.accent)),
                      ),
                      const SizedBox(height: 6),
                      Text(first.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Af.navy)),
                      if (first.subtitle != null)
                        Text(first.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ThixPolicy.microStyle),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Af.navy),
              ],
            ),
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: others
                .map((e) => Expanded(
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
                                  border: Border.all(color: _t.primary.withOpacity(0.5), width: 1.5),
                                ),
                                child: _avatar(e.imageUrl, e.title, 26),
                              ),
                              const SizedBox(height: 8),
                              Text(e.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Af.navy)),
                              Text(e.subtitle ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: ThixPolicy.microStyle.copyWith(height: 1.25)),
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
  Widget _newsCard(List<_Entry> list, {VoidCallback? onAction, VoidCallback? onAdd}) {
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header('À la Une',
            action: 'Tout lire',
            onAction: onAction ?? () => _showAll('À la Une', list),
            onAdd: onAdd ?? () => _openAdmin(kind: 'news')),
        const SizedBox(height: 12),
        if (list.isEmpty)
          _empty('Aucune actualité disponible')
        else
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final e = list[i];
                final has = (e.imageUrl ?? '').isNotEmpty;
                return InkWell(
                  onTap: e.onTap,
                  child: Container(
                    width: 150,
                    decoration: BoxDecoration(
                      color: ThixPolicy.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ThixPolicy.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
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
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((e.tag ?? '').isNotEmpty)
                                Text(e.tag!.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: _t.primary)),
                              const SizedBox(height: 4),
                              Text(e.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w800, color: Af.navy, height: 1.25)),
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
    ));
  }

  Widget _newsPh() => Container(
        height: 85,
        width: 150,
        color: ThixPolicy.surfaceSoft,
        child: const Icon(Icons.newspaper_rounded, color: ThixPolicy.textMuted, size: 28),
      );

  // ─── Provinces ─────────────────────────────────────────────────────────
  Widget _provincesCard(List<_Entry> list, {VoidCallback? onAction, VoidCallback? onAdd}) {
    return _card(Column(
      children: [
        _header('Découpage Territorial',
            action: 'Carte',
            onAction: onAction ?? () => _showAll('Découpage Territorial', list),
            onAdd: onAdd ?? () => _openAdmin(kind: 'province')),
        const SizedBox(height: 12),
        if (list.isEmpty)
          _empty('Aucune province disponible')
        else
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final e = list[i];
                final has = (e.imageUrl ?? '').isNotEmpty;
                final code = (e.tag ?? e.title).trim();
                return InkWell(
                  onTap: e.onTap,
                  child: Container(
                    width: 165,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ThixPolicy.card,
                      borderRadius: BorderRadius.circular(14),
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
                            image: has
                                ? DecorationImage(image: CachedNetworkImageProvider(e.imageUrl!), fit: BoxFit.contain)
                                : null,
                          ),
                          child: has
                              ? null
                              : Center(
                                  child: Text(
                                    code.isEmpty ? '?' : (code.length >= 2 ? code.substring(0, 2) : code).toUpperCase(),
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _t.primary),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(e.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Af.navy)),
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
    ));
  }

  // ─── Citoyens ──────────────────────────────────────────────────────────
  Widget _citizensCard(List<_Entry> list, {String? title, VoidCallback? onAction, VoidCallback? onAdd}) {
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(title ?? 'Fierté de la Nation',
            action: 'Tous les profils',
            onAction: onAction ?? () => _showAll(title ?? 'Fierté de la Nation', list),
            onAdd: onAdd ?? () => _openAdmin(kind: 'citizen')),
        const SizedBox(height: 4),
        Text('Ils bâtissent leur pays au quotidien par leur excellence.', style: ThixPolicy.microStyle),
        const SizedBox(height: 12),
        if (list.isEmpty)
          _empty('Aucun profil pour le moment')
        else
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final e = list[i];
                return InkWell(
                  onTap: e.onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 74,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _t.accent, width: 2)),
                          child: _avatar(e.imageUrl, e.title, 27),
                        ),
                        const SizedBox(height: 6),
                        Text(e.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Af.navy)),
                        Text(e.subtitle ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 8, color: _t.primary, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    ));
  }

  Widget _historicalCard(List<_Entry> list) {
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header('Figures historiques',
            action: 'Explorer',
            onAction: () => _showAll('Figures historiques', list),
            onAdd: () => _openAdmin(kind: 'historical')),
        const SizedBox(height: 12),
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
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 110,
                  child: Column(
                    children: [
                      ProfileAvatar(imageUrl: e.imageUrl, name: e.title, radius: 40, theme: _t),
                      const SizedBox(height: 8),
                      Text(e.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Af.navy)),
                      Text(e.subtitle ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.microStyle.copyWith(color: _t.primary, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════
  // RDC : providers existants
  // ═══════════════════════════════════════════════════════════════════════
  Widget _drcAuthorities() {
    final async = ref.watch(topAuthoritiesProvider);
    return async.when(
      loading: () => _card(_skeleton(190)),
      error: (_, __) => _card(_error('Erreur de chargement', () => ref.invalidate(topAuthoritiesProvider))),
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
      loading: () => _card(_skeleton(168)),
      error: (e, _) => _card(_error('Erreur de chargement des actualités', () => ref.invalidate(newsProvider))),
      data: (articles) {
        final entries = articles
            .map((a) => _Entry(
                  id: '${a.id}',
                  title: '${a.title}',
                  imageUrl: a.coverImageUrl,
                  tag: a.publishedAt != null ? DateFormat('dd MMM yyyy', 'fr_FR').format(a.publishedAt!) : null,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NewsDetailPage(article: a))),
                ))
            .toList();
        return _newsCard(entries, onAction: () => _go('/mon-pays/news'), onAdd: () => _go('/mon-pays/admin/articles'));
      },
    );
  }

  Widget _drcProvinces() {
    final async = ref.watch(provincesProvider(null));
    return async.when(
      loading: () => _card(_skeleton(74)),
      error: (e, st) => _card(_error(
        _isAdmin ? 'Provinces : ${e.runtimeType} — $e' : 'Erreur de chargement',
        () => ref.invalidate(provincesProvider),
      )),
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
      loading: () => _card(_skeleton(104)),
      error: (e, _) => _card(_error(l10n.t('mon_pays_citizens_error'), () => ref.invalidate(citizensProvider))),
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
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(l10n.t('mon_pays_figures_title'),
            action: l10n.t('mon_pays_figures_explore'),
            onAction: () => _go(MonPaysRoutes.historicalFigures),
            onAdd: () => _go('/mon-pays/admin')),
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
                decoration: BoxDecoration(color: ThixPolicy.surfaceStrong, borderRadius: BorderRadius.circular(16)),
              ),
            ),
            error: (_, __) => Center(
              child: TextButton.icon(
                onPressed: () => ref.invalidate(historicalFiguresProvider),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(l10n.t('common_retry')),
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
    ));
  }

  Widget _alertsRow() {
    Widget alert(Color color, String title, IconData icon) => Expanded(
          child: InkWell(
            onTap: () => _toast('Bientôt disponible'),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(20),
                boxShadow: ThixPolicy.shadowCard(opacity: 0.05),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title,
                        maxLines: 2,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color, height: 1.25)),
                  ),
                ],
              ),
            ),
          ),
        );

    return Row(
      children: [
        alert(Af.red, 'Personne\nRecherchée', Icons.warning_amber_rounded),
        const SizedBox(width: 12),
        alert(Af.navy, 'Recherche\nCitoyenne', Icons.person_search_rounded),
      ],
    );
  }

  // ─── Utilitaires ───────────────────────────────────────────────────────
  Widget _skeleton(double h) => Container(
        height: h,
        decoration: BoxDecoration(color: ThixPolicy.surfaceStrong, borderRadius: BorderRadius.circular(12)),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _t.primary)),
      );

  Widget _error(String msg, VoidCallback onRetry) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ThixPolicy.danger.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: ThixPolicy.danger, size: 32),
            const SizedBox(height: 8),
            Text(msg,
                textAlign: TextAlign.center,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger)),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 14),
              label: const Text('Réessayer', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );

  Widget _empty(String msg) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: ThixPolicy.card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            const Icon(Icons.inbox_rounded, color: ThixPolicy.textMuted, size: 30),
            const SizedBox(height: 8),
            Text(msg,
                textAlign: TextAlign.center,
                style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary)),
          ],
        ),
      );
}
