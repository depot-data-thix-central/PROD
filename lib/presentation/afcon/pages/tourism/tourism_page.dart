// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_page.dart
// 🧭 Accueil Tourisme CAN 2027 — v2 compacte
//    Hero compact · stats fines · recherche · barre de villes ÉPINGLÉE ·
//    navigation rapide en pastilles · carrousel des merveilles · vidéos ·
//    circuits · guides · activités · bons plans · agences
//    Tout ce qui est admin (hero, flags, aide) : visible UNIQUEMENT par les admins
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
  final _wonderPc = PageController(viewportFraction: 0.70);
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
    _wonderPc.dispose();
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
    Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic, alignment: 0.12);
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
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 0.78,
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
            child: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white, size: 20),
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
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _THero(),
                          const SizedBox(height: 8),
                          _ticker(l),
                          const SizedBox(height: 10),
                          if (cat.valueOrNull != null) ...[_stats(cat.valueOrNull!, l), const SizedBox(height: 10)],
                          _searchRow(l),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),
                  ),
                  // 📌 Barre de villes épinglée
                  SliverPersistentHeader(pinned: true, delegate: _PinnedBar(height: 46, child: _cityChips(l, f))),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _quickNav(l),
                          const SizedBox(height: 16),
                          if (browsing)
                            cat.when(
                              loading: () => const _SectionsSkeleton(),
                              error: (e, _) => const SizedBox.shrink(),
                              data: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _sections(c, l, isAdmin)),
                            ),
                          _allHeader(l, count),
                          const SizedBox(height: 8),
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
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 56),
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

  // ─── Barre du haut (compacte) ───
  SliverAppBar _appBar(TL l) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.82), border: const Border(bottom: BorderSide(color: HC.line)))),
        ),
      ),
      leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 18), onPressed: () => Navigator.maybePop(context)),
      title: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [HC.lime, HC.cyan]), borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.travel_explore_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('t_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900)),
                Text(l.t('t_sub'), style: hT(8.5, c: HC.green)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l.t('my_bookings'),
          icon: const Icon(Icons.receipt_long_rounded, color: HC.text, size: 20),
          onPressed: () => _push(const TourismMyBookingsPage()),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l.t('manager'),
          icon: const Icon(Icons.storefront_rounded, color: HC.green, size: 20),
          onPressed: () => _push(const TourismManagerPage()),
        ),
        const SizedBox(width: 2),
      ],
    );
  }

  // ─── Bandeau défilant (fin) ───
  Widget _ticker(TL l) {
    Widget chip(String emoji, String text, Color c) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.withOpacity(0.10), c.withOpacity(0.20)]),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.withOpacity(0.30)),
            ),
            child: Center(child: Text('$emoji  $text', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w800))),
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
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

  // ─── Compteurs animés (compacts) ───
  Widget _stats(TCatalog c, TL l) {
    Widget stat(IconData i, int v, String label, Color color) => Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(i, size: 12, color: color),
                const SizedBox(width: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: v.toDouble()),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (_, x, __) => Text('${x.round()}', style: hT(15, w: FontWeight.w900, c: color)),
                ),
              ]),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(9, w: FontWeight.w700, c: HC.muted)),
            ],
          ),
        );
    return HGlass(
      radius: 16,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        stat(Icons.landscape_rounded, c.sites.length, l.t('stat_sites'), HC.green),
        stat(Icons.route_rounded, c.circuits.length, l.t('stat_circuits'), HC.orange),
        stat(Icons.badge_rounded, c.guides.length, l.t('stat_guides'), HC.cyan),
        stat(Icons.hiking_rounded, c.activities.length, l.t('stat_acts'), HC.red),
      ]),
    );
  }

  // ─── Recherche ───
  Widget _searchRow(TL l) {
    return HGlass(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: _search,
        onChanged: (v) {
          _onQuery(v);
          setState(() {});
        },
        textInputAction: TextInputAction.search,
        style: hT(12.5, w: FontWeight.w600),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          hintText: l.t('search_hint'),
          hintStyle: hT(12.5, w: FontWeight.w500, c: HC.faint),
          icon: const Icon(Icons.search_rounded, color: HC.green, size: 19),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 16, color: HC.faint),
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

  // ─── Villes (barre épinglée) ───
  Widget _cityChips(TL l, TFilter f) {
    Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 7),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: sel ? HC.green : Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: sel ? HC.green : HC.green.withOpacity(0.22)),
              ),
              child: Text(label, style: hT(11, c: sel ? Colors.white : HC.text)),
            ),
          ),
        );
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      children: [
        chip(l.t('all'), f.city == null, () => _setFilter(f.copyWith(clearCity: true))),
        for (final c in kTCities) chip('${c.flag} ${c.name}', f.city == c.name, () => _setFilter(f.copyWith(city: c.name))),
      ],
    );
  }

  // ─── Navigation rapide (pastilles) ───
  Widget _quickNav(TL l) {
    Widget pill(IconData icon, String label, Color c, String key) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 7),
          child: RxPress(
            onTap: () {
              HapticFeedback.selectionClick();
              _goTo(key, l);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withOpacity(0.28))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 13, color: c),
                const SizedBox(width: 5),
                Text(label, style: hT(10.5, w: FontWeight.w800)),
              ]),
            ),
          ),
        );
    return SizedBox(
      height: 30,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          pill(Icons.star_rounded, l.t('sh_spot'), HC.orange, 'spot'),
          pill(Icons.public_rounded, l.t('sh_wonder'), HC.green, 'wonder'),
          pill(Icons.play_circle_rounded, l.t('sh_video'), HC.red, 'video'),
          pill(Icons.route_rounded, l.t('sh_circuit'), HC.orange, 'circuit'),
          pill(Icons.badge_rounded, l.t('sh_guide'), HC.cyan, 'guide'),
          pill(Icons.hiking_rounded, l.t('sh_act'), HC.red, 'activity'),
          pill(Icons.local_offer_rounded, l.t('sh_promo'), HC.red, 'promo'),
          pill(Icons.business_rounded, l.t('sh_agency'), HC.greenDeep, 'agency'),
        ],
      ),
    );
  }

  Widget _kindChips(TL l, TFilter f) {
    Widget chip(String label, IconData icon, Color c, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 7),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? c : Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sel ? c : c.withOpacity(0.30)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 12, color: sel ? Colors.white : c),
                const SizedBox(width: 4),
                Text(label, style: hT(10.5, c: sel ? Colors.white : HC.text)),
              ]),
            ),
          ),
        );
    return SizedBox(
      height: 32,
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
        Container(width: 3, height: 24, decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [HC.green, HC.yellow, HC.red]), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text(l.t('explore'), style: hT(14.5, w: FontWeight.w900)),
        const SizedBox(width: 8),
        if (count != null) Text(l.t('results', a: {'n': '$count'}), style: hT(10, w: FontWeight.w500, c: HC.faint)),
      ],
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
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(gradient: LinearGradient(colors: [col.withOpacity(0.16), col.withOpacity(0.32)]), borderRadius: BorderRadius.circular(9)),
                    child: Icon(icon, color: col, size: 15),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: hT(14, w: FontWeight.w900)),
                      Text(sub, style: hT(10, w: FontWeight.w500, c: HC.faint)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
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
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => RxReveal(index: i, from: const Offset(30, 0), child: b(i)),
          ),
        );

    Widget grid(List<TItem> items, {int max = 6}) => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
          children: [for (var i = 0; i < items.length && i < max; i++) RxReveal(index: i, child: _ItemCard(item: items[i], l: l, onTap: () => _open(items[i])))],
        );

    Widget hlist(List<TItem> items, String Function(int, TItem)? tag) => hscroll(
          206,
          items.length,
          (i) => SizedBox(width: 150, child: _ItemCard(item: items[i], l: l, tag: tag?.call(i, items[i]), onTap: () => _open(items[i]))),
        );

    // Carrousel des merveilles (zoom sur la carte centrale)
    Widget wonderCarousel(List<TItem> items) => SizedBox(
          height: 236,
          child: PageView.builder(
            controller: _wonderPc,
            padEnds: false,
            clipBehavior: Clip.none,
            itemCount: items.length,
            itemBuilder: (_, i) => AnimatedBuilder(
              animation: _wonderPc,
              builder: (_, child) {
                var s = 1.0;
                if (_wonderPc.hasClients && _wonderPc.position.haveDimensions) {
                  final p = _wonderPc.page ?? 0;
                  s = (1 - (p - i).abs() * 0.10).clamp(0.90, 1.0);
                }
                return Transform.scale(scale: s, alignment: Alignment.centerLeft, child: child);
              },
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _WonderCard(item: items[i], index: i, l: l, onTap: () => _open(items[i])),
              ),
            ),
          ),
        );

    final out = <Widget>[];
    final spot = c.spotlight, wonders = c.wonders, pop = c.popular, promo = c.promo;

    // 🔒 Aide admin : visible UNIQUEMENT pour les admins
    if (isAdmin && (wonders.isEmpty || spot.isEmpty)) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: HGlass(
          radius: 14,
          tint: const Color(0xCCFFF9DB),
          border: HC.yellow.withOpacity(0.7),
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            const Icon(Icons.admin_panel_settings_rounded, color: HC.orange, size: 17),
            const SizedBox(width: 8),
            Expanded(child: Text(l.t('admin_hint'), style: hT(10, w: FontWeight.w600, c: HC.muted, h: 1.4))),
          ]),
        ),
      ));
    }

    if (spot.isNotEmpty) {
      out.add(sec('spot', Icons.star_rounded, HC.orange, l.t('cat_spot'), l.t('cat_spot_sub'),
          hscroll(122, spot.length, (i) => _RoundItem(item: spot[i], onTap: () => _open(spot[i])))));
    }
    if (wonders.isNotEmpty) {
      out.add(sec('wonder', Icons.public_rounded, HC.green, l.t('cat_wonder'), l.t('cat_wonder_sub'), wonderCarousel(wonders)));
    }
    if (c.videos.isNotEmpty) {
      out.add(sec('video', Icons.play_circle_rounded, HC.red, l.t('cat_video'), l.t('cat_video_sub'),
          hscroll(166, c.videos.length, (i) => _VideoCard(item: c.videos[i], onTap: () => _open(c.videos[i])))));
    }
    if (c.circuits.isNotEmpty) {
      out.add(sec('circuit', Icons.route_rounded, HC.orange, l.t('cat_circuit'), l.t('cat_circuit_sub'),
          hlist(c.circuits, (_, it) => it.days > 0 ? l.t('days_short', a: {'n': '${it.days}'}) : '')));
    }
    if (c.guides.isNotEmpty) {
      out.add(sec('guide', Icons.badge_rounded, HC.cyan, l.t('cat_guide'), l.t('cat_guide_sub'),
          hscroll(176, c.guides.length, (i) => _GuideCard(item: c.guides[i], l: l, onTap: () => _open(c.guides[i])))));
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
          hscroll(96, c.agencies.length, (i) => _AgencyChip(item: c.agencies[i], onTap: () => _open(c.agencies[i])))));
    }
    return out;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📌 BARRE ÉPINGLÉE
// ═══════════════════════════════════════════════════════════════════════════

class _PinnedBar extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;
  _PinnedBar({required this.child, required this.height});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(overlapsContent ? 0.90 : 0.70),
            border: overlapsContent ? const Border(bottom: BorderSide(color: HC.line)) : null,
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedBar oldDelegate) => true;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ HERO (compact) : photos admin · Ken Burns · pluie d'emojis
// ═══════════════════════════════════════════════════════════════════════════

class _THero extends ConsumerStatefulWidget {
  const _THero();
  @override
  ConsumerState<_THero> createState() => _THeroState();
}

class _THeroState extends ConsumerState<_THero> {
  static const double _h = 204;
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.20), blurRadius: 22, offset: const Offset(0, 10))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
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
              const Positioned.fill(child: RxEmojiRain(emojis: ['🦁', '🦒', '🐘', '🌅', '🏝️', '🌍'], count: 8)),
              PositionedDirectional(
                top: 10,
                start: 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.84), borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.verified_rounded, color: HC.green, size: 11),
                        const SizedBox(width: 4),
                        Text(l.t('hero_badge'), style: hT(8)),
                      ]),
                    ),
                  ),
                ),
              ),
              // 🔒 Bouton photos du hero : ADMIN uniquement
              if (isAdmin)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: GestureDetector(
                    onTap: () => TourismHeroSheet.show(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), shape: BoxShape.circle),
                      child: const Icon(Icons.add_photo_alternate_rounded, color: HC.green, size: 17),
                    ),
                  ),
                ),
              PositionedDirectional(
                start: 14,
                end: 14,
                bottom: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RxShimmer(child: Text(l.t('hero_title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(19, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05))),
                    const SizedBox(height: 3),
                    Text(l.t('hero_sub'), maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w600, c: Colors.white.withOpacity(0.92), h: 1.3)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: i == _page ? 18 : 5,
                      height: 5,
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
        PositionedDirectional(end: -14, top: 6, child: RxFloat(amplitude: 8, child: Text(emojis[index % 3], style: const TextStyle(fontSize: 120)))),
        PositionedDirectional(start: -36, bottom: 6, child: Container(width: 120, height: 120, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.yellow.withOpacity(0.18)))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔘 CARTES (compactes)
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
        width: 84,
        child: Column(children: [
          SizedBox(
            width: 84,
            height: 82,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
              RxSpinRing(size: 76, child: HImage(it.image, icon: tKindIcon(it.kind))),
              if (it.discount > 0) PositionedDirectional(top: 0, end: 0, child: RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true))),
              Positioned(bottom: -4, left: 0, right: 0, child: Center(child: TAdminFlags(item: it, size: 22))),
            ]),
          ),
          const SizedBox(height: 5),
          Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(10.5, w: FontWeight.w900)),
          Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(9, w: FontWeight.w600, c: HC.muted)),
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
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.18), blurRadius: 16, offset: const Offset(0, 8))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(fit: StackFit.expand, children: [
            HImage(it.image, icon: Icons.landscape_rounded),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.45, 1.0], colors: [Color(0x00000000), Color(0xD90B4D33)])),
              ),
            ),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: HC.yellow, borderRadius: BorderRadius.circular(11)),
                child: Text('#${index + 1}', style: hT(10, w: FontWeight.w900, c: HC.greenDeep)),
              ),
            ),
            if (it.video != null)
              PositionedDirectional(
                top: 10,
                end: 10,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded, color: HC.red, size: 18),
                ),
              ),
            PositionedDirectional(
              start: 12,
              end: 12,
              bottom: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                HPill(icon: Icons.auto_awesome_rounded, text: l.t('wonder_tag'), color: HC.orange, filled: true),
                const SizedBox(height: 5),
                Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(16, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05)),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.place_rounded, color: Colors.white70, size: 12),
                  const SizedBox(width: 3),
                  Expanded(child: Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: Colors.white.withOpacity(0.92)))),
                ]),
              ]),
            ),
            PositionedDirectional(bottom: 6, end: 6, child: TAdminFlags(item: it, size: 24)),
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
        width: 200,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(fit: StackFit.expand, children: [
                HImage(it.image, icon: Icons.movie_rounded),
                const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: Color(0x33000000)))),
                Center(
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: HC.red, shape: BoxShape.circle, boxShadow: [BoxShadow(color: HC.red.withOpacity(0.40), blurRadius: 12)]),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                  ),
                ),
                PositionedDirectional(bottom: 4, end: 4, child: TAdminFlags(item: it, size: 22)),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(11.5, w: FontWeight.w900, h: 1.2)),
          if (it.subtitle.isNotEmpty) Text('📍 ${it.subtitle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(9.5, w: FontWeight.w600, c: HC.muted)),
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
        width: 130,
        child: HGlass(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [HC.cyan, HC.lime, HC.yellow])),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: ClipOval(child: HImage(it.image, icon: Icons.person_rounded)),
                ),
              ),
              if (it.verified)
                PositionedDirectional(bottom: 0, end: 0, child: Container(padding: const EdgeInsets.all(1.5), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.verified_rounded, color: HC.cyan, size: 14))),
            ]),
            const SizedBox(height: 6),
            Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(11.5, w: FontWeight.w900)),
            Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(9, w: FontWeight.w600, c: HC.muted)),
            const SizedBox(height: 3),
            TStars(rating: it.rating, reviews: it.reviews),
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: hMoney(it.price, 'USD'), style: hT(12.5, c: HC.green, w: FontWeight.w900)),
                TextSpan(text: l.t('per_day'), style: hT(8.5, w: FontWeight.w600, c: HC.faint)),
              ]),
              maxLines: 1,
            ),
            TAdminFlags(item: it, size: 20),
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
        width: 76,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: HC.greenDeep.withOpacity(0.3), width: 1.4), boxShadow: [BoxShadow(color: HC.green.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 3))]),
              child: ClipOval(child: HImage(it.image, icon: Icons.business_rounded)),
            ),
            if (it.verified) PositionedDirectional(bottom: 0, end: 0, child: Container(padding: const EdgeInsets.all(1), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.verified_rounded, color: HC.green, size: 14))),
          ]),
          const SizedBox(height: 5),
          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(9.5, w: FontWeight.w800, h: 1.15)),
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
        radius: 18,
        child: Column(children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(17)), child: HImage(it.image, icon: tKindIcon(it.kind))),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.55, 1.0], colors: [Color(0x00000000), Color(0x800B4D33)]),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 7,
                start: 7,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  if (it.discount > 0) RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true)),
                  if (it.wonder) ...[const SizedBox(height: 3), HPill(icon: Icons.auto_awesome_rounded, text: l.t('wonder_tag'), color: HC.orange, filled: true)],
                ]),
              ),
              if (it.rating > 0)
                PositionedDirectional(
                  top: 7,
                  end: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: HC.green, borderRadius: BorderRadius.circular(9)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.star_rounded, color: HC.yellow, size: 11),
                      const SizedBox(width: 2),
                      Text(it.rating.toStringAsFixed(1), style: hT(9.5, c: Colors.white)),
                    ]),
                  ),
                ),
              PositionedDirectional(
                bottom: 7,
                start: 7,
                child: hasTag
                    ? HPill(icon: tKindIcon(it.kind), text: tag!, color: col, filled: true)
                    : HPill(icon: tKindIcon(it.kind), text: l.t('k_${it.kind.name}'), color: col, filled: true),
              ),
              PositionedDirectional(bottom: 5, end: 5, child: TAdminFlags(item: it, size: 24)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11.5, w: FontWeight.w900))),
                if (it.verified) const Icon(Icons.verified_rounded, color: HC.cyan, size: 13),
              ]),
              Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(9.5, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 3),
              SizedBox(
                height: 12,
                child: it.oldPrice == null ? null : Text(hMoney(it.oldPrice!, 'USD'), style: hT(9.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
              ),
              it.price > 0
                  ? Text.rich(
                      TextSpan(children: [
                        TextSpan(text: hMoney(it.price, 'USD'), style: hT(13, c: HC.green, w: FontWeight.w900)),
                        TextSpan(text: l.t(it.kind == TKind.guide ? 'per_day' : 'per_pers'), style: hT(8.5, w: FontWeight.w600, c: HC.faint)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : const SizedBox(height: 16),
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
  Widget build(BuildContext context) => HPulse(fade: true, child: Container(decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(18))));
}

class _SectionsSkeleton extends StatelessWidget {
  const _SectionsSkeleton();
  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(10)));
    return HPulse(
      fade: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          bar(150, 16),
          const SizedBox(height: 10),
          Row(children: [Expanded(child: bar(double.infinity, 190)), const SizedBox(width: 10), Expanded(child: bar(double.infinity, 190))]),
          const SizedBox(height: 18),
          bar(170, 16),
          const SizedBox(height: 10),
          Row(children: [for (var i = 0; i < 4; i++) ...[Container(width: 70, height: 70, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.green.withOpacity(0.08))), const SizedBox(width: 10)]]),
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
          Icon(icon, color: HC.green, size: 30),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: hT(12.5)),
          const SizedBox(height: 3),
          Text(sub, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(foregroundColor: HC.green, side: BorderSide(color: HC.green.withOpacity(0.45)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
            child: Text(actionLabel, style: hT(11, c: HC.green)),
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
        radius: 20,
        border: HC.cyan.withOpacity(0.40),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [HC.cyan.withOpacity(0.18), Colors.white.withOpacity(0.85), HC.yellow.withOpacity(0.20)]),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: HC.cyan.withOpacity(0.16), shape: BoxShape.circle),
            child: const Center(child: Text('🧑‍🏫', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('owner_cta_title'), style: hT(13, w: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(l.t('owner_cta_sub'), style: hT(10, w: FontWeight.w500, c: HC.muted, h: 1.35)),
              const SizedBox(height: 7),
              HPill(icon: Icons.arrow_forward_rounded, text: l.t('owner_cta_btn'), color: HC.green, filled: true),
            ]),
          ),
        ]),
      ),
    );
  }
}
