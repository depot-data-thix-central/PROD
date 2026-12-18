// lib/presentation/mon_pays/mon_pays_page.dart
//
// AFRICA DÉCOUVERTE v6 — HOME AFRIQUE (THIX HUB)
// • Hero « AFRIQUE DÉCOUVERTE » avec la carte de l'Afrique
// • Choisissez un pays → ouvre la PAGE DU PAYS (AfricaCountryPage)
// • Pays à la une (rotation), Explorez l'Afrique, AFCON 2027, outils voyageur
// • Ce qui marque le temps, figures, vidéos, merveilles, cultures, langues, peuples
// • Admin : bouton détecté par le rôle (publier bannières, contenus, pays…)

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'africa/africa_core.dart';
import 'africa/africa_widgets.dart';
import 'africa/africa_admin_sheet.dart';
import 'africa/africa_hero.dart';
import 'africa/africa_modules.dart';
import 'africa/africa_country_page.dart';

export 'africa/africa_core.dart' show isAdminProvider, AfricaItem, africaContentProvider;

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

  bool _isAdmin = false;
  List<AfricaItem> _all = const [];
  Map<String, AfricaItem> _profiles = {};

  @override
  void initState() {
    super.initState();
    _featTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) setState(() => _featIdx++);
    });
  }

  @override
  void dispose() {
    _featTimer?.cancel();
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
      _toast('Hub CAN 2027 : bientôt branché ici');
    }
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
    final heroHeight = 430 + mq.padding.top;

    final sheetChildren = <Widget>[
      _chooser(),
      const SizedBox(height: 14),
      _featuredCountry(),
      const SizedBox(height: 20),
      KeyedSubtree(key: _exploreKey, child: _exploreSection()),
      const SizedBox(height: 16),
      _afconBanner(),
      const SizedBox(height: 20),
      _travelTools(),
      const SizedBox(height: 20),
      _statsStrip(),
      if (_show(moments)) ...[
        const SizedBox(height: 20),
        _mediaSection('moment', 'Ce qui marque le temps', moments),
      ],
      if (_show(figures)) ...[
        const SizedBox(height: 18),
        _figuresSection(figures),
      ],
      if (_show(wonders)) ...[
        const SizedBox(height: 18),
        _mediaSection('wonder', 'Merveilles d’Afrique', wonders),
      ],
      if (_show(videos)) ...[
        const SizedBox(height: 18),
        _mediaSection('video', 'Vidéos & Reportages', videos),
      ],
      if (_show(cultures)) ...[
        const SizedBox(height: 18),
        _mediaSection('culture', 'Cultures & Traditions', cultures),
      ],
      if (_show(languages)) ...[
        const SizedBox(height: 18),
        _mediaSection('language', 'Langues d’Afrique', languages),
      ],
      if (_show(peoples)) ...[
        const SizedBox(height: 18),
        _mediaSection('people', 'Peuples & Communautés', peoples),
      ],
    ];

    return Scaffold(
      backgroundColor: ThixPolicy.surfaceSoft,
      extendBodyBehindAppBar: true,
      floatingActionButton: _isAdmin
          ? FloatingActionButton.small(
              onPressed: () => _openAdmin(kind: 'hero'),
              backgroundColor: Af.gold,
              foregroundColor: Af.navyDeep,
              tooltip: 'Publier',
              child: const Icon(Icons.add_rounded, size: 22),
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
                  onCta: _scrollToExplore,
                  onBack: Navigator.of(context).canPop() ? () => Navigator.of(context).maybePop() : null,
                  adminButton: _isAdmin ? _adminMenu() : null,
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  decoration: const BoxDecoration(
                    color: ThixPolicy.surfaceSoft,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(children: sheetChildren),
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
        child: Icon(Icons.admin_panel_settings_rounded, color: Af.gold, size: 22),
      ),
    );
  }

  // ─── CHOISISSEZ UN PAYS ────────────────────────────────────────────────
  Widget _chooser() {
    final list = orderedCountries();
    final featCode = list[_featIdx % list.length].code;
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Af.gold.withOpacity(0.22), shape: BoxShape.circle),
              child: const Text('🌍', style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choisissez un pays',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Af.navy)),
                  Text('Ouvrez la page d’un pays : culture, institutions, actualités',
                      maxLines: 2,
                      style: TextStyle(fontSize: 11, color: ThixPolicy.textSecondary, height: 1.2)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: _openPicker,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Af.navy.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Voir tous',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Af.navy)),
                    Icon(Icons.chevron_right_rounded, size: 16, color: Af.navy),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = list[i];
              return _flagChip(c, c.code == featCode);
            },
          ),
        ),
      ],
    );
  }

  Widget _flagChip(Country c, bool highlighted) {
    return InkWell(
      onTap: () => _openCountry(c.code),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 62,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 58,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ThixPolicy.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: highlighted ? Af.gold : Colors.transparent, width: 2),
                boxShadow: highlighted
                    ? [BoxShadow(color: Af.gold.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 3))]
                    : ThixPolicy.shadowCard(opacity: 0.06),
              ),
              child: Text(c.flag, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(height: 5),
            Text(
              c.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: highlighted ? FontWeight.w900 : FontWeight.w700,
                color: Af.navy,
              ),
            ),
          ],
        ),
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
    final slides = _all
        .where((i) => i.kind == 'hero' && i.countryCode == c.code)
        .map((i) => HeroSlide(i.thumbnailUrl))
        .toList();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: KeyedSubtree(
        key: ValueKey(c.code),
        child: CountryHeroCard(
          theme: th,
          slides: slides,
          anim: _bgCtrl,
          flag: c.flag,
          title: (profile?.title.isNotEmpty == true) ? profile!.title : c.name,
          motto: (th.motto ?? '').isNotEmpty ? th.motto! : 'Capitale : ${c.capital}',
          locationLabel: c.name,
          ctaLabel: 'Découvrir ${withArt(c)}',
          stats: [
            StatLine(Icons.groups_rounded, 'Population', f.population),
            StatLine(Icons.account_balance_rounded, 'Capitale', f.capital),
            StatLine(Icons.translate_rounded, 'Langues', f.languages),
          ],
          onCta: () => _openCountry(c.code),
        ),
      ),
    );
  }

  // ─── EXPLOREZ L'AFRIQUE ────────────────────────────────────────────────
  Widget _exploreSection() {
    return Column(
      children: [
        Row(
          children: [
            Container(width: 4, height: 20, color: Af.gold),
            const SizedBox(width: 10),
            const Expanded(
              child: Text("Explorez l'Afrique",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Af.navy)),
            ),
            InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AllServicesPage()),
              ),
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
            for (final k in kAfricaTileKeys)
              () {
                final s = serviceByKey(k);
                return _tile(s.tileLabel, s.emoji, () => openService(context, s));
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

  Widget _tile(String label, String emoji, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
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
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFD9E6FF), Color(0xFFEFF4FF)],
                    ),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 24)),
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
                            _tileText(label),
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

  // ─── AFCON 2027 ────────────────────────────────────────────────────────
  Widget _afconBanner() {
    return InkWell(
      onTap: _openAfcon,
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 88,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Af.navyDeep, Af.navy, Color(0xFF123C97)]),
          ),
          child: Stack(
            children: [
              const Positioned(
                right: 8,
                bottom: 4,
                child: Opacity(opacity: 0.85, child: Text('⚽', style: TextStyle(fontSize: 44))),
              ),
              const Positioned(
                left: 14,
                top: 0,
                bottom: 0,
                child: Center(child: Text('🏆', style: TextStyle(fontSize: 38))),
              ),
              Positioned(
                left: 64,
                right: 60,
                top: 8,
                bottom: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('AFCON 2027',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                    const Text("L'Afrique vibre au rythme du football africain !",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: 10.5, height: 1.2)),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Af.gold, borderRadius: BorderRadius.circular(14)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("Découvrir l'AFCON 2027",
                              style: TextStyle(color: Af.navyDeep, fontWeight: FontWeight.w900, fontSize: 10)),
                          Icon(Icons.chevron_right_rounded, size: 12, color: Af.navyDeep),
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

  // ─── OUTILS VOYAGEUR ───────────────────────────────────────────────────
  Widget _travelTools() {
    final tools = ['itineraire', 'checklist', 'sos', 'traducteur', 'quiz'].map(serviceByKey).toList();
    return Column(
      children: [
        _header(
          'Préparez votre voyage',
          action: 'Tous les services',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AllServicesPage()),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final s = tools[i];
              final g = Af.palettes[i % Af.palettes.length];
              return InkWell(
                onTap: () => openService(context, s),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 142,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.emoji, style: const TextStyle(fontSize: 22)),
                      const Spacer(),
                      Text(
                        s.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12.5, height: 1.15),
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

  // ─── STATS + BANDEAU ───────────────────────────────────────────────────
  Widget _statsStrip() {
    final moments = _itemsBy('moment').map((m) => m.title).toList();
    final texts = <String>[
      ...moments,
      "Journée de l'Afrique • 25 mai",
      '54 pays • 1 continent',
      'ZLECAf',
      'Agenda 2063',
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(ThixPolicy.rLg),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Af.navyDeep, Af.navy],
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
                child: Ticker(texts: texts),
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
    );
  }

  // ─── SECTIONS MULTIMÉDIA ───────────────────────────────────────────────
  Widget _header(String title, {String? action, VoidCallback? onAction, VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(width: 4, height: 20, color: Af.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Af.navy),
          ),
        ),
        if (onAdd != null && _isAdmin)
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(5),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: Af.red.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, size: 14, color: Af.red),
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
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Af.royal)),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: Af.royal),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _mediaSection(String kind, String title, List<AfricaItem> items) {
    return Column(
      children: [
        _header(title, onAdd: () => _openAdmin(kind: kind)),
        const SizedBox(height: 10),
        if (items.isEmpty)
          _empty('Aucun contenu. Utilisez + pour en ajouter.')
        else
          SizedBox(
            height: 150,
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
    final g = m.countryCode != null
        ? themeFor(m.countryCode, _profiles).gradient
        : Af.palettes[index % Af.palettes.length];
    final th = themeFor(m.countryCode, _profiles);
    final img = m.thumbnailUrl;
    final has = (img ?? '').startsWith('http');
    final c = countryByCode(m.countryCode);

    return InkWell(
      onTap: () => _showDetail(m),
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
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
                      border: Border.all(color: th.accent, width: 1.5),
                    ),
                    child: Icon(Icons.play_arrow_rounded, color: th.accent, size: 22),
                  ),
                ),
              if (c != null)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                    child: Text(c.flag, style: const TextStyle(fontSize: 12)),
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
                        decoration: BoxDecoration(color: th.accent, borderRadius: BorderRadius.circular(6)),
                        child: Text(m.tag!.toUpperCase(),
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: th.onAccent)),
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
    return Column(
      children: [
        _header('Figures emblématiques', onAdd: () => _openAdmin(kind: 'figure')),
        const SizedBox(height: 10),
        if (figures.isEmpty)
          _empty('Aucune figure. Utilisez + pour en ajouter.')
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
                final c = countryByCode(f.countryCode);
                return InkWell(
                  onTap: () => _showDetail(f),
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 92,
                    child: Column(
                      children: [
                        ProfileAvatar(
                          imageUrl: f.imageUrl,
                          name: f.title,
                          radius: 30,
                          theme: themeFor(f.countryCode, _profiles),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          f.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w800, color: Af.navy, height: 1.2),
                        ),
                        Text(
                          '${c?.flag ?? '🌍'} ${f.subtitle ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ThixPolicy.microStyle,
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

  Widget _empty(String msg) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: ThixPolicy.card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            const Icon(Icons.inbox_rounded, color: ThixPolicy.textMuted, size: 24),
            const SizedBox(height: 6),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary),
            ),
          ],
        ),
      );
}
