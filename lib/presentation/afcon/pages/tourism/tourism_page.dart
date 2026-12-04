// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_page.dart
// 🧭 Accueil Tourisme CAN 2027
//    Hero admin + pluie d'emojis · bandeau · stats · univers ronds ·
//    À l'affiche · Merveilles · Vidéos · Circuits · Guides locaux ·
//    Activités · Bons plans · Agences · recherche + villes + grille
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_repository.dart' show isAdminProvider;
import '../hotels/hotel_ui.dart';
import '../restaurants/restaurant_fx.dart';
import 'tourism_detail_page.dart';
import 'tourism_hero_sheet.dart';
import 'tourism_manager_page.dart';
import 'tourism_models.dart';
import 'tourism_repository.dart';
import 'tourism_ui.dart';

class AfconTourismPage extends ConsumerStatefulWidget {
  const AfconTourismPage({super.key});
  @override
  ConsumerState<AfconTourismPage> createState() => _AfconTourismPageState();
}

class _AfconTourismPageState extends ConsumerState<AfconTourismPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final Map<String, GlobalKey> _keys = {
    for (final k in ['spot', 'wonder', 'video', 'circuit', 'guide', 'activity', 'promo', 'agency']) k: GlobalKey()
  };
  Timer? _deb;
  bool _showTop = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _setFilter(const TFilter()));
    _scroll.addListener(() {
      final v = _scroll.hasClients && _scroll.offset > 700;
      if (v != _showTop) setState(() => _showTop = v);
    });
  }

  @override
  void dispose() {
    _deb?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _setFilter(TFilter f) => ref.read(tourismFilterProvider.notifier).state = f;

  void _onQuery(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 350), () => _setFilter(ref.read(tourismFilterProvider).copyWith(query: v.trim())));
  }

  void _push(Widget p) => Navigator.push(context, MaterialPageRoute(builder: (_) => p));

  void _open(TItem it) {
    if (it.kind == TKind.video) {
      tOpenUrl(context, tS(it.raw, 'url'));
      return;
    }
    _push(TourismDetailPage(kind: it.kind, id: it.id));
  }

  void _goTo(String key, TL l) {
    final c = _keys[key]?.currentContext;
    if (c == null) {
      hSnack(context, l.t('none_yet'));
      return;
    }
    Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic, alignment: 0.04);
  }

  Future<void> _refresh() async {
    tourismRefresh(ref);
    ref.invalidate(tourismHeroProvider);
    try {
      await ref.read(tourismCatalogProvider.future);
    } catch (_) {}
  }

  static const SliverGridDelegate _grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.74,
  );

  List<TItem> _list(TCatalog c, TFilter f) {
    var base = switch (f.kind) {
      null => [...c.sites, ...c.circuits, ...c.activities, ...c.guides, ...c.agencies],
      TKind.site => c.sites,
      TKind.circuit => c.circuits,
      TKind.guide => c.guides,
      TKind.activity => c.activities,
      TKind.agency => c.agencies,
      TKind.video => c.videos,
    };
    if (f.city != null) {
      final city = f.city!.toLowerCase();
      base = base.where((e) => e.cities.any((x) => x.toLowerCase() == city)).toList();
    }
    if (f.query.isNotEmpty) {
      final q = f.query.toLowerCase();
      base = base.where((e) => e.title.toLowerCase().contains(q) || e.subtitle.toLowerCase().contains(q)).toList();
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final f = ref.watch(tourismFilterProvider);
    final cat = ref.watch(tourismCatalogProvider);
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final browsing = !f.isActive;
    final count = cat.valueOrNull == null ? null : _list(cat.valueOrNull!, f).length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: AnimatedScale(
          scale: _showTop ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          child: FloatingActionButton.small(
            heroTag: 'tourism_top',
            backgroundColor: HC.green,
            tooltip: l.t('back_top'),
            onPressed: () => _scroll.animateTo(0, duration: const Duration(milliseconds: 650), curve: Curves.easeOutCubic),
            child: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white),
          ),
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: HBackground()),
            RefreshIndicator(
              color: HC.green,
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _appBar(l),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _THero(),
                          const SizedBox(height: 10),
                          _ticker(l),
                          const SizedBox(height: 12),
                          if (cat.valueOrNull != null) ...[_stats(cat.valueOrNull!, l), const SizedBox(height: 12)],
                          _searchRow(l),
                          const SizedBox(height: 12),
                          _cityChips(l, f),
                          const SizedBox(height: 14),
                          _universes(l),
                          const SizedBox(height: 16),
                          if (browsing)
                            cat.when(
                              loading: () => const _SectionsSkeleton(),
                              error: (e, _) => const SizedBox.shrink(),
                              data: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _sections(c, l, isAdmin)),
                            ),
                          _allHeader(l, count),
                          const SizedBox(height: 10),
                          _kindChips(l, f),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: cat.when(
                      loading: () => SliverGrid(gridDelegate: _grid, delegate: SliverChildBuilderDelegate((_, i) => const _SkeletonCard(), childCount: 4)),
                      error: (e, _) => SliverToBoxAdapter(
                        child: _StateBox(icon: Icons.wifi_off_rounded, title: l.t('err_load'), sub: '$e', actionLabel: l.t('retry'), onAction: _refresh),
                      ),
                      data: (c) {
                        final list = _list(c, f);
                        if (list.isEmpty) {
                          return SliverToBoxAdapter(
                            child: _StateBox(
                              icon: Icons.travel_explore_rounded,
                              title: l.t('no_results'),
                              sub: l.t('no_results_sub'),
                              actionLabel: l.t('reset'),
                              onAction: () {
                                _search.clear();
                                _setFilter(const TFilter());
                              },
                            ),
                          );
                        }
                        return SliverGrid(
                          gridDelegate: _grid,
                          delegate: SliverChildBuilderDelegate(
                            (_, i) => RxReveal(index: i % 6, child: _ItemCard(item: list[i], l: l, onTap: () => _open(list[i]))),
                            childCount: list.length,
                          ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 60),
                      child: _OwnerCta(l: l, onTap: () => _push(const TourismManagerPage())),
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

  // ─── Barre du haut ───
  SliverAppBar _appBar(TL l) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 60,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 4,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.78), border: const Border(bottom: BorderSide(color: HC.line)))),
        ),
      ),
      leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 20), onPressed: () => Navigator.maybePop(context)),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [HC.lime, HC.cyan]), borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.travel_explore_rounded, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('t_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(15, w: FontWeight.w900)),
                Text(l.t('t_sub'), style: hT(9, c: HC.green)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(tooltip: l.t('my_bookings'), icon: const Icon(Icons.receipt_long_rounded, color: HC.text, size: 22), onPressed: () => _push(const TourismMyBookingsPage())),
        IconButton(tooltip: l.t('manager'), icon: const Icon(Icons.storefront_rounded, color: HC.green, size: 22), onPressed: () => _push(const TourismManagerPage())),
        const SizedBox(width: 4),
      ],
    );
  }

  // ─── Bandeau défilant ───
  Widget _ticker(TL l) {
    Widget chip(String emoji, String text, Color c) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.withOpacity(0.12), c.withOpacity(0.24)]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.withOpacity(0.35)),
            ),
            child: Center(child: Text('$emoji  $text', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w800))),
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: RxMarquee(
        items: [
          chip('🦁', l.t('tk1'), HC.orange),
          chip('🧑‍🏫', l.t('tk2'), HC.cyan),
          chip('🧭', l.t('tk3'), HC.green),
          chip('🏝️', l.t('tk4'), HC.red),
          chip('⚡', l.t('tk5'), HC.greenDeep),
        ],
      ),
    );
  }

  // ─── Compteurs animés ───
  Widget _stats(TCatalog c, TL l) {
    Widget stat(int v, String label, Color color) => Expanded(
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: v.toDouble()),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (_, x, __) => Text('${x.round()}', style: hT(19, w: FontWeight.w900, c: color)),
              ),
              Text(label, style: hT(9.5, w: FontWeight.w700, c: HC.muted)),
            ],
          ),
        );
    return HGlass(
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        stat(c.sites.length, l.t('stat_sites'), HC.green),
        stat(c.circuits.length, l.t('stat_circuits'), HC.orange),
        stat(c.guides.length, l.t('stat_guides'), HC.cyan),
        stat(c.activities.length, l.t('stat_acts'), HC.red),
      ]),
    );
  }

  // ─── Recherche ───
  Widget _searchRow(TL l) {
    return HGlass(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: _search,
        onChanged: (v) {
          _onQuery(v);
          setState(() {});
        },
        textInputAction: TextInputAction.search,
        style: hT(13, w: FontWeight.w600),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: l.t('search_hint'),
          hintStyle: hT(13, w: FontWeight.w500, c: HC.faint),
          icon: const Icon(Icons.search_rounded, color: HC.green),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: HC.faint),
                  onPressed: () {
                    _search.clear();
                    _setFilter(ref.read(tourismFilterProvider).copyWith(query: ''));
                    setState(() {});
                  },
                ),
        ),
      ),
    );
  }

  Widget _cityChips(TL l, TFilter f) {
    Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: sel ? HC.green : Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? HC.green : HC.green.withOpacity(0.22)),
                boxShadow: sel ? [BoxShadow(color: HC.green.withOpacity(0.28), blurRadius: 10, offset: const Offset(0, 4))] : [],
              ),
              child: Text(label, style: hT(11.5, c: sel ? Colors.white : HC.text)),
            ),
          ),
        );
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip(l.t('all'), f.city == null, () => _setFilter(f.copyWith(clearCity: true))),
          for (final c in kTCities) chip('${c.flag} ${c.name}', f.city == c.name, () => _setFilter(f.copyWith(city: c.name))),
        ],
      ),
    );
  }

  Widget _kindChips(TL l, TFilter f) {
    Widget chip(String label, IconData icon, Color c, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: sel ? c : Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: sel ? c : c.withOpacity(0.30)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 14, color: sel ? Colors.white : c),
                const SizedBox(width: 5),
                Text(label, style: hT(11, c: sel ? Colors.white : HC.text)),
              ]),
            ),
          ),
        );
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip(l.t('all'), Icons.apps_rounded, HC.green, f.kind == null, () => _setFilter(f.copyWith(clearKind: true))),
          for (final k in [TKind.site, TKind.circuit, TKind.guide, TKind.activity, TKind.agency])
            chip(l.t('k_${k.name}'), tKindIcon(k), tKindColor(k), f.kind == k, () => _setFilter(f.kind == k ? f.copyWith(clearKind: true) : f.copyWith(kind: k))),
        ],
      ),
    );
  }

  Widget _allHeader(TL l, int? count) {
    return Row(
      children: [
        Container(width: 4, height: 30, decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [HC.green, HC.yellow, HC.red]), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 9),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.t('explore'), style: hT(15, w: FontWeight.w900)),
          if (count != null) Text(l.t('results', a: {'n': '$count'}), style: hT(10, w: FontWeight.w500, c: HC.faint)),
        ]),
      ],
    );
  }

  // ─── Univers ronds (raccourcis) ───
  Widget _universes(TL l) {
    Widget round(String emoji, String label, Color c, String key) => RxPress(
          onTap: () {
            HapticFeedback.selectionClick();
            _goTo(key, l);
          },
          child: SizedBox(
            width: 76,
            child: Column(children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.withOpacity(0.14), c.withOpacity(0.32)]),
                  border: Border.all(color: c.withOpacity(0.40)),
                  boxShadow: [BoxShadow(color: c.withOpacity(0.20), blurRadius: 12, offset: const Offset(0, 5))],
                ),
                child: Center(child: RxFloat(amplitude: 3, child: Text(emoji, style: const TextStyle(fontSize: 28)))),
              ),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(10.5, w: FontWeight.w800)),
            ]),
          ),
        );
    return SizedBox(
      height: 98,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          round('⭐', l.t('sh_spot'), HC.orange, 'spot'),
          round('🌍', l.t('sh_wonder'), HC.green, 'wonder'),
          round('🎬', l.t('sh_video'), HC.red, 'video'),
          round('🧭', l.t('sh_circuit'), HC.orange, 'circuit'),
          round('🧑‍🏫', l.t('sh_guide'), HC.cyan, 'guide'),
          round('🎯', l.t('sh_act'), HC.red, 'activity'),
          round('🏷️', l.t('sh_promo'), HC.red, 'promo'),
          round('🏢', l.t('sh_agency'), HC.greenDeep, 'agency'),
        ],
      ),
    );
  }

  // ─── Sections ───
  List<Widget> _sections(TCatalog c, TL l, bool isAdmin) {
    var n = 0;

    Widget sec(String key, IconData icon, Color col, String title, String sub, Widget body) {
      return KeyedSubtree(
        key: _keys[key],
        child: RxReveal(
          index: n++,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  RxFloat(
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(gradient: LinearGradient(colors: [col.withOpacity(0.18), col.withOpacity(0.36)]), borderRadius: BorderRadius.circular(13)),
                      child: Icon(icon, color: col, size: 21),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: hT(15.5, w: FontWeight.w900)),
                      Text(sub, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                body,
              ],
            ),
          ),
        ),
      );
    }

    Widget hscroll(double h, int count, Widget Function(int) b) => SizedBox(
          height: h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: count,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => RxReveal(index: i, from: const Offset(40, 0), child: b(i)),
          ),
        );

    Widget grid(List<TItem> items, {int max = 6}) => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.74,
          children: [for (var i = 0; i < items.length && i < max; i++) RxReveal(index: i, child: _ItemCard(item: items[i], l: l, onTap: () => _open(items[i])))],
        );

    Widget hlist(List<TItem> items, String Function(int, TItem)? tag) => hscroll(
          232,
          items.length,
          (i) => SizedBox(width: 170, child: _ItemCard(item: items[i], l: l, tag: tag?.call(i, items[i]), onTap: () => _open(items[i]))),
        );

    final out = <Widget>[];
    final spot = c.spotlight, wonders = c.wonders, pop = c.popular, promo = c.promo;

    if (isAdmin && (wonders.isEmpty || spot.isEmpty)) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: HGlass(
          radius: 18,
          tint: const Color(0xCCFFF9DB),
          border: HC.yellow.withOpacity(0.7),
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Icon(Icons.admin_panel_settings_rounded, color: HC.orange, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(l.t('admin_hint'), style: hT(10.5, w: FontWeight.w600, c: HC.muted, h: 1.4))),
          ]),
        ),
      ));
    }

    if (spot.isNotEmpty) {
      out.add(sec('spot', Icons.star_rounded, HC.orange, l.t('cat_spot'), l.t('cat_spot_sub'),
          hscroll(170, spot.length, (i) => _RoundItem(item: spot[i], onTap: () => _open(spot[i])))));
    }
    if (wonders.isNotEmpty) {
      out.add(sec('wonder', Icons.public_rounded, HC.green, l.t('cat_wonder'), l.t('cat_wonder_sub'),
          hscroll(278, wonders.length, (i) => _WonderCard(item: wonders[i], index: i, l: l, onTap: () => _open(wonders[i])))));
    }
    if (c.videos.isNotEmpty) {
      out.add(sec('video', Icons.play_circle_rounded, HC.red, l.t('cat_video'), l.t('cat_video_sub'),
          hscroll(190, c.videos.length, (i) => _VideoCard(item: c.videos[i], onTap: () => _open(c.videos[i])))));
    }
    if (c.circuits.isNotEmpty) {
      out.add(sec('circuit', Icons.route_rounded, HC.orange, l.t('cat_circuit'), l.t('cat_circuit_sub'),
          hlist(c.circuits, (_, it) => it.days > 0 ? l.t('days_short', a: {'n': '${it.days}'}) : '')));
    }
    if (c.guides.isNotEmpty) {
      out.add(sec('guide', Icons.badge_rounded, HC.cyan, l.t('cat_guide'), l.t('cat_guide_sub'),
          hscroll(222, c.guides.length, (i) => _GuideCard(item: c.guides[i], l: l, onTap: () => _open(c.guides[i])))));
    }
    if (c.activities.isNotEmpty) {
      out.add(sec('activity', Icons.hiking_rounded, HC.red, l.t('cat_act'), l.t('cat_act_sub'), grid(c.activities, max: 4)));
    }
    if (pop.isNotEmpty) {
      out.add(sec('pop', Icons.favorite_rounded, HC.red, l.t('cat_pop'), l.t('cat_pop_sub'), hlist(pop, null)));
    }
    if (promo.isNotEmpty) {
      out.add(sec('promo', Icons.local_offer_rounded, HC.red, l.t('cat_promo'), l.t('cat_promo_sub'), grid(promo)));
    }
    if (c.agencies.isNotEmpty) {
      out.add(sec('agency', Icons.business_rounded, HC.greenDeep, l.t('cat_agency'), l.t('cat_agency_sub'),
          hscroll(122, c.agencies.length, (i) => _AgencyChip(item: c.agencies[i], onTap: () => _open(c.agencies[i])))));
    }
    return out;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ HERO : photos admin · Ken Burns · pluie d'emojis · titre scintillant
// ═══════════════════════════════════════════════════════════════════════════

class _THero extends ConsumerStatefulWidget {
  const _THero();
  @override
  ConsumerState<_THero> createState() => _THeroState();
}

class _THeroState extends ConsumerState<_THero> {
  static const double _h = 248;
  final _pc = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pc.hasClients) return;
      final n = _count();
      if (n < 2) return;
      _pc.animateToPage((_page + 1) % n, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);
    });
  }

  int _count() {
    final n = ref.read(tourismHeroProvider).valueOrNull?.length ?? 0;
    return n == 0 ? 3 : n;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final images = ref.watch(tourismHeroProvider).valueOrNull ?? <THero>[];
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final count = images.isEmpty ? 3 : images.length;

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.24), blurRadius: 28, offset: const Offset(0, 12))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: _h,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pc,
                itemCount: count,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _KenBurns(child: images.isEmpty ? _DefaultSlide(index: i) : HImage(images[i].url, icon: Icons.landscape_rounded)),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.25, 1.0], colors: [Color(0x000B4D33), Color(0xE00B4D33)]),
                  ),
                ),
              ),
              const Positioned.fill(child: RxEmojiRain(emojis: ['🦁', '🦒', '🐘', '🦓', '🌅', '🏔️', '🏝️', '🌍'], count: 12)),
              PositionedDirectional(
                top: 12,
                start: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.84), borderRadius: BorderRadius.circular(16)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.verified_rounded, color: HC.green, size: 12),
                        const SizedBox(width: 4),
                        Text(l.t('hero_badge'), style: hT(8.5)),
                      ]),
                    ),
                  ),
                ),
              ),
              if (isAdmin)
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: GestureDetector(
                    onTap: () => TourismHeroSheet.show(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), shape: BoxShape.circle),
                      child: const Icon(Icons.add_photo_alternate_rounded, color: HC.green, size: 20),
                    ),
                  ),
                ),
              PositionedDirectional(
                start: 16,
                end: 16,
                bottom: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RxShimmer(child: Text(l.t('hero_title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(23, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05))),
                    const SizedBox(height: 4),
                    Text(l.t('hero_sub'), maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w600, c: Colors.white.withOpacity(0.92), h: 1.3)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 9,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == _page ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(color: i == _page ? HC.yellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3)),
                    ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KenBurns extends StatelessWidget {
  final Widget child;
  const _KenBurns({required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.0, end: 1.1),
        duration: const Duration(seconds: 7),
        curve: Curves.easeOut,
        builder: (_, v, c) => Transform.scale(scale: v, child: c),
        child: child,
      );
}

class _DefaultSlide extends StatelessWidget {
  final int index;
  const _DefaultSlide({required this.index});
  @override
  Widget build(BuildContext context) {
    const pairs = <List<Color>>[
      [Color(0xFFB8541A), HC.orange],
      [HC.greenDeep, HC.green],
      [Color(0xFF00789E), HC.cyan],
    ];
    const emojis = ['🦁', '🏔️', '🏝️'];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: pairs[index % 3])),
      child: Stack(children: [
        PositionedDirectional(end: -20, top: 10, child: RxFloat(amplitude: 10, child: Text(emojis[index % 3], style: const TextStyle(fontSize: 150)))),
        PositionedDirectional(start: -40, bottom: 10, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.yellow.withOpacity(0.18)))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔘 CARTES
// ═══════════════════════════════════════════════════════════════════════════

class _RoundItem extends StatelessWidget {
  final TItem item;
  final VoidCallback onTap;
  const _RoundItem({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 100,
        child: Column(children: [
          SizedBox(
            width: 100,
            height: 104,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
              RxSpinRing(size: 94, child: HImage(it.image, icon: tKindIcon(it.kind))),
              if (it.discount > 0) PositionedDirectional(top: 0, end: 0, child: RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true))),
              Positioned(bottom: -4, left: 0, right: 0, child: Center(child: TAdminFlags(item: it, size: 26))),
            ]),
          ),
          const SizedBox(height: 7),
          Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(11.5, w: FontWeight.w900)),
          Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(9.5, w: FontWeight.w600, c: HC.muted)),
        ]),
      ),
    );
  }
}

class _WonderCard extends StatelessWidget {
  final TItem item;
  final int index;
  final TL l;
  final VoidCallback onTap;
  const _WonderCard({required this.item, required this.index, required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 232,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 10))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(fit: StackFit.expand, children: [
            HImage(it.image, icon: Icons.landscape_rounded),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.45, 1.0], colors: [Color(0x00000000), Color(0xD90B4D33)])),
              ),
            ),
            PositionedDirectional(
              top: 12,
              start: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: HC.yellow, borderRadius: BorderRadius.circular(14)),
                child: Text('#${index + 1}', style: hT(11, w: FontWeight.w900, c: HC.greenDeep)),
              ),
            ),
            if (it.video != null)
              PositionedDirectional(
                top: 12,
                end: 12,
                child: RxFloat(
                  amplitude: 3,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, color: HC.red, size: 22),
                  ),
                ),
              ),
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                HPill(icon: Icons.auto_awesome_rounded, text: l.t('wonder_tag'), color: HC.orange, filled: true),
                const SizedBox(height: 6),
                Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(18, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05)),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.place_rounded, color: Colors.white70, size: 13),
                  const SizedBox(width: 3),
                  Expanded(child: Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w600, c: Colors.white.withOpacity(0.92)))),
                ]),
              ]),
            ),
            PositionedDirectional(bottom: 8, end: 8, child: TAdminFlags(item: it, size: 28)),
          ]),
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  final TItem item;
  final VoidCallback onTap;
  const _VideoCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 250,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(fit: StackFit.expand, children: [
                HImage(it.image, icon: Icons.movie_rounded),
                const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: Color(0x33000000)))),
                Center(
                  child: RxFloat(
                    amplitude: 3,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: HC.red, shape: BoxShape.circle, boxShadow: [BoxShadow(color: HC.red.withOpacity(0.45), blurRadius: 16)]),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
                    ),
                  ),
                ),
                PositionedDirectional(bottom: 6, end: 6, child: TAdminFlags(item: it, size: 26)),
              ]),
            ),
          ),
          const SizedBox(height: 7),
          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(12, w: FontWeight.w900, h: 1.2)),
          if (it.subtitle.isNotEmpty) Text('📍 ${it.subtitle}', maxLines: 1, style: hT(10, w: FontWeight.w600, c: HC.muted)),
        ]),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final TItem item;
  final TL l;
  final VoidCallback onTap;
  const _GuideCard({required this.item, required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 156,
        child: HGlass(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [HC.cyan, HC.lime, HC.yellow])),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: ClipOval(child: HImage(it.image, icon: Icons.person_rounded)),
                ),
              ),
              if (it.verified)
                PositionedDirectional(bottom: 0, end: 0, child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.verified_rounded, color: HC.cyan, size: 18))),
            ]),
            const SizedBox(height: 8),
            Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w900)),
            Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(9.5, w: FontWeight.w600, c: HC.muted)),
            const SizedBox(height: 4),
            TStars(rating: it.rating, reviews: it.reviews),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: hMoney(it.price, 'USD'), style: hT(13.5, c: HC.green, w: FontWeight.w900)),
                TextSpan(text: l.t('per_day'), style: hT(9, w: FontWeight.w600, c: HC.faint)),
              ]),
              maxLines: 1,
            ),
            TAdminFlags(item: it, size: 22),
          ]),
        ),
      ),
    );
  }
}

class _AgencyChip extends StatelessWidget {
  final TItem item;
  final VoidCallback onTap;
  const _AgencyChip({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 92,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: HC.greenDeep.withOpacity(0.3), width: 1.5), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.14), blurRadius: 10, offset: const Offset(0, 4))]),
              child: ClipOval(child: HImage(it.image, icon: Icons.business_rounded)),
            ),
            if (it.verified) PositionedDirectional(bottom: 0, end: 0, child: Container(padding: const EdgeInsets.all(1.5), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.verified_rounded, color: HC.green, size: 17))),
          ]),
          const SizedBox(height: 6),
          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(10.5, w: FontWeight.w800, h: 1.15)),
        ]),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final TItem item;
  final TL l;
  final String? tag;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.l, required this.onTap, this.tag});

  @override
  Widget build(BuildContext context) {
    final it = item;
    final hasTag = tag != null && tag!.isNotEmpty;
    final col = tKindColor(it.kind);
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: HGlass(
        padding: EdgeInsets.zero,
        radius: 20,
        child: Column(children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(19)), child: HImage(it.image, icon: tKindIcon(it.kind))),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.55, 1.0], colors: [Color(0x00000000), Color(0x800B4D33)]),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 8,
                start: 8,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  if (it.discount > 0) RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true)),
                  if (it.wonder) ...[const SizedBox(height: 4), HPill(icon: Icons.auto_awesome_rounded, text: l.t('wonder_tag'), color: HC.orange, filled: true)],
                ]),
              ),
              if (it.rating > 0)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: HC.green, borderRadius: BorderRadius.circular(11)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.star_rounded, color: HC.yellow, size: 12),
                      const SizedBox(width: 2),
                      Text(it.rating.toStringAsFixed(1), style: hT(10, c: Colors.white)),
                    ]),
                  ),
                ),
              PositionedDirectional(
                bottom: 8,
                start: 8,
                child: hasTag
                    ? HPill(icon: tKindIcon(it.kind), text: tag!, color: col, filled: true)
                    : HPill(icon: tKindIcon(it.kind), text: l.t('k_${it.kind.name}'), color: col, filled: true),
              ),
              PositionedDirectional(bottom: 6, end: 6, child: TAdminFlags(item: it, size: 28)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900))),
                if (it.verified) const Icon(Icons.verified_rounded, color: HC.cyan, size: 14),
              ]),
              const SizedBox(height: 1),
              Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 4),
              SizedBox(
                height: 13,
                child: it.oldPrice == null ? null : Text(hMoney(it.oldPrice!, 'USD'), style: hT(10, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
              ),
              it.price > 0
                  ? Text.rich(
                      TextSpan(children: [
                        TextSpan(text: hMoney(it.price, 'USD'), style: hT(14, c: HC.green, w: FontWeight.w900)),
                        TextSpan(text: l.t(it.kind == TKind.guide ? 'per_day' : 'per_pers'), style: hT(9, w: FontWeight.w600, c: HC.faint)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : const SizedBox(height: 18),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🦴 ÉTATS · CTA
// ═══════════════════════════════════════════════════════════════════════════

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) => HPulse(fade: true, child: Container(decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(20))));
}

class _SectionsSkeleton extends StatelessWidget {
  const _SectionsSkeleton();
  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(10)));
    return HPulse(
      fade: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          bar(160, 18),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: bar(double.infinity, 230)), const SizedBox(width: 12), Expanded(child: bar(double.infinity, 230))]),
          const SizedBox(height: 22),
          bar(180, 18),
          const SizedBox(height: 12),
          Row(children: [for (var i = 0; i < 3; i++) ...[Container(width: 92, height: 92, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.green.withOpacity(0.08))), const SizedBox(width: 12)]]),
        ]),
      ),
    );
  }
}

class _StateBox extends StatelessWidget {
  final IconData icon;
  final String title, sub, actionLabel;
  final VoidCallback onAction;
  const _StateBox({required this.icon, required this.title, required this.sub, required this.actionLabel, required this.onAction});

  @override
  Widget build(BuildContext context) {
    return HGlass(
      child: SizedBox(
        width: double.infinity,
        child: Column(children: [
          RxFloat(child: Icon(icon, color: HC.green, size: 36)),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: hT(13)),
          const SizedBox(height: 3),
          Text(sub, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(foregroundColor: HC.green, side: BorderSide(color: HC.green.withOpacity(0.45)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            child: Text(actionLabel, style: hT(11.5, c: HC.green)),
          ),
        ]),
      ),
    );
  }
}

class _OwnerCta extends StatelessWidget {
  final TL l;
  final VoidCallback onTap;
  const _OwnerCta({required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return RxPress(
      onTap: onTap,
      child: HGlass(
        radius: 24,
        border: HC.cyan.withOpacity(0.40),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [HC.cyan.withOpacity(0.20), Colors.white.withOpacity(0.85), HC.yellow.withOpacity(0.22)]),
        child: Row(children: [
          RxFloat(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: HC.cyan.withOpacity(0.16), shape: BoxShape.circle),
              child: const Center(child: Text('🧑‍🏫', style: TextStyle(fontSize: 26))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('owner_cta_title'), style: hT(14.5, w: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(l.t('owner_cta_sub'), style: hT(10.5, w: FontWeight.w500, c: HC.muted, h: 1.35)),
              const SizedBox(height: 8),
              HPill(icon: Icons.arrow_forward_rounded, text: l.t('owner_cta_btn'), color: HC.green, filled: true),
            ]),
          ),
        ]),
      ),
    );
  }
}
