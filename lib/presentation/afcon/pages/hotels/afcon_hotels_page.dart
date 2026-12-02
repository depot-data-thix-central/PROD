// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/afcon_hotels_page.dart  (v2)
// 🏨 Accueil Hôtels CAN 2027
//    Raccourcis ronds · À l'affiche · Plus réservés · Promos · Meilleurs prix
//    · Près des stades · grille 2 colonnes · animations douces
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotel_detail_page.dart';
import 'hotel_extra.dart';
import 'hotel_hero_admin_sheet.dart';
import 'hotel_manager_page.dart';
import 'hotel_models.dart';
import 'hotel_repository.dart';
import 'hotel_ui.dart';

class AfconHotelsPage extends ConsumerStatefulWidget {
  const AfconHotelsPage({super.key});
  @override
  ConsumerState<AfconHotelsPage> createState() => _AfconHotelsPageState();
}

class _AfconHotelsPageState extends ConsumerState<AfconHotelsPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final Map<String, GlobalKey> _keys = {for (final k in ['spot', 'top', 'promo', 'cheap', 'near']) k: GlobalKey()};
  Timer? _deb;
  bool _showTop = false;

  @override
  void initState() {
    super.initState();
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

  void _setFilter(HotelFilter f) => ref.read(hotelFilterProvider.notifier).state = f;

  void _onQuery(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 350),
        () => _setFilter(ref.read(hotelFilterProvider).copyWith(query: v.trim())));
  }

  void _push(Widget p) => Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  void _open(HomeItem it) => _push(HotelDetailPage(hotelId: it.hotelId, focusRoomId: it.roomId));

  void _goTo(String key, HL l) {
    final c = _keys[key]?.currentContext;
    if (c == null) {
      hSnack(context, l.tx('none_yet'));
      return;
    }
    Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic, alignment: 0.04);
  }

  Future<void> _refresh() async {
    refreshHotels(ref);
    ref.invalidate(hotelHeroProvider);
    try {
      await ref.read(hotelsProvider.future);
    } catch (_) {}
  }

  void _openFilters() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _FilterSheet(),
      );

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final f = ref.watch(hotelFilterProvider);
    final hotels = ref.watch(hotelsProvider);
    final sections = ref.watch(homeSectionsProvider);
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final browsing = !f.isActive;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: AnimatedScale(
          scale: _showTop ? 1 : 0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          child: FloatingActionButton.small(
            heroTag: 'hotels_top',
            backgroundColor: HC.green,
            tooltip: l.tx('back_top'),
            onPressed: () => _scroll.animateTo(0, duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic),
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
                          const _HotelHero(),
                          const SizedBox(height: 12),
                          _searchRow(l, f),
                          const SizedBox(height: 12),
                          _cityChips(l, f),
                          const SizedBox(height: 14),
                          _shortcuts(l, f),
                          const SizedBox(height: 18),
                          if (browsing)
                            sections.when(
                              loading: () => const _SectionsSkeleton(),
                              error: (e, _) => const SizedBox.shrink(),
                              data: (s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _sections(s, l, isAdmin)),
                            ),
                          HSectionTitle(
                            title: l.t('all_hotels'),
                            subtitle: hotels.valueOrNull == null ? null : l.t('results', a: {'n': '${hotels.valueOrNull!.length}'}),
                            actionLabel: l.t('sort'),
                            onAction: _openFilters,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: hotels.when(
                      loading: () => SliverGrid(
                        gridDelegate: _grid,
                        delegate: SliverChildBuilderDelegate((_, i) => const _SkeletonCard(), childCount: 4),
                      ),
                      error: (e, _) => SliverToBoxAdapter(
                        child: _StateBox(
                          icon: Icons.wifi_off_rounded,
                          title: l.t('err_load'),
                          sub: '$e',
                          actionLabel: l.t('retry'),
                          onAction: _refresh,
                        ),
                      ),
                      data: (list) => list.isEmpty
                          ? SliverToBoxAdapter(
                              child: _StateBox(
                                icon: Icons.hotel_class_rounded,
                                title: l.t('no_results'),
                                sub: l.t('no_results_sub'),
                                actionLabel: l.t('reset'),
                                onAction: () {
                                  _search.clear();
                                  _setFilter(const HotelFilter());
                                },
                              ),
                            )
                          : SliverGrid(
                              gridDelegate: _grid,
                              delegate: SliverChildBuilderDelegate(
                                (_, i) {
                                  final it = HomeItem.fromHotel(list[i]);
                                  return HReveal(
                                    index: i % 6,
                                    child: _ItemCard(
                                      item: it,
                                      l: l,
                                      tag: it.distanceKm != null ? '${it.distanceKm!.toStringAsFixed(1)} km' : null,
                                      onTap: () => _open(it),
                                    ),
                                  );
                                },
                                childCount: list.length,
                              ),
                            ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 60),
                      child: _OwnerCta(l: l, onTap: () => _push(const HotelManagerPage())),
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

  static const SliverGridDelegate _grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.74,
  );

  // ─── Catégories ───
  List<Widget> _sections(HomeSections s, HL l, bool isAdmin) {
    var n = 0;

    Widget sec(String key, IconData icon, Color c, String title, String sub, Widget body) {
      return KeyedSubtree(
        key: _keys[key],
        child: HReveal(
          index: n++,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c.withOpacity(0.18), c.withOpacity(0.34)]),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: c, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: hT(15.5, w: FontWeight.w900)),
                          Text(sub, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                body,
              ],
            ),
          ),
        ),
      );
    }

    Widget rounds(List<HomeItem> items) => SizedBox(
          height: 162,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => HReveal(index: i, child: _RoundItem(item: items[i], onTap: () => _open(items[i]))),
          ),
        );

    Widget grid(List<HomeItem> items, {int max = 6}) => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.74,
          children: [
            for (var i = 0; i < items.length && i < max; i++)
              HReveal(index: i, child: _ItemCard(item: items[i], l: l, onTap: () => _open(items[i]))),
          ],
        );

    Widget hlist(List<HomeItem> items, String Function(int i, HomeItem it)? tag) => SizedBox(
          height: 228,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 168,
              child: HReveal(
                index: i,
                child: _ItemCard(item: items[i], l: l, tag: tag?.call(i, items[i]), onTap: () => _open(items[i])),
              ),
            ),
          ),
        );

    final out = <Widget>[];

    if (isAdmin && (s.spotlight.isEmpty || s.topBooked.isEmpty)) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: HGlass(
          radius: 18,
          tint: const Color(0xCCFFF9DB),
          border: HC.yellow.withOpacity(0.7),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.admin_panel_settings_rounded, color: HC.orange, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(l.tx('admin_hint'), style: hT(10.5, w: FontWeight.w600, c: HC.muted, h: 1.4))),
            ],
          ),
        ),
      ));
    }

    if (s.spotlight.isNotEmpty) {
      out.add(sec('spot', Icons.star_rounded, HC.orange, l.tx('cat_spot'), l.tx('cat_spot_sub'), rounds(s.spotlight)));
    }
    if (s.topBooked.isNotEmpty) {
      out.add(sec('top', Icons.local_fire_department_rounded, HC.red, l.tx('cat_top'), l.tx('cat_top_sub'), grid(s.topBooked, max: 4)));
    }
    if (s.promo.isNotEmpty) {
      out.add(sec('promo', Icons.local_offer_rounded, HC.red, l.tx('cat_promo'), l.tx('cat_promo_sub'), grid(s.promo)));
    }
    if (s.cheapest.isNotEmpty) {
      out.add(sec('cheap', Icons.savings_rounded, HC.green, l.tx('cat_cheap'), l.tx('cat_cheap_sub'), hlist(s.cheapest, (i, _) => '#${i + 1}')));
    }
    if (s.nearby.isNotEmpty) {
      out.add(sec('near', Icons.stadium_rounded, HC.cyan, l.tx('cat_near'), l.tx('cat_near_sub'),
          hlist(s.nearby, (_, it) => it.distanceKm == null ? '' : '${it.distanceKm!.toStringAsFixed(1)} km')));
    }
    return out;
  }

  // ─── Raccourcis ronds ───
  Widget _shortcuts(HL l, HotelFilter f) {
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          _RoundCat(icon: Icons.star_rounded, color: HC.orange, label: l.tx('sh_spot'), onTap: () => _goTo('spot', l)),
          _RoundCat(icon: Icons.local_fire_department_rounded, color: HC.red, label: l.tx('sh_top'), onTap: () => _goTo('top', l)),
          _RoundCat(icon: Icons.local_offer_rounded, color: HC.red, label: l.tx('sh_promo'), onTap: () => _goTo('promo', l)),
          _RoundCat(icon: Icons.savings_rounded, color: HC.green, label: l.tx('sh_cheap'), onTap: () => _goTo('cheap', l)),
          _RoundCat(icon: Icons.stadium_rounded, color: HC.cyan, label: l.tx('sh_near'), onTap: () => _goTo('near', l)),
          _RoundCat(
            icon: Icons.workspace_premium_rounded,
            color: HC.yellow,
            label: '5★',
            onTap: () => _setFilter(f.copyWith(minStars: 5)),
          ),
          _RoundCat(
            icon: Icons.family_restroom_rounded,
            color: HC.lime,
            label: HL.of(context).code == 'fr' ? 'Famille' : 'Family',
            onTap: () => _setFilter(f.copyWith(amenities: {...f.amenities, 'family'})),
          ),
        ],
      ),
    );
  }

  SliverAppBar _appBar(HL l) {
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
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.78),
              border: const Border(bottom: BorderSide(color: HC.line)),
            ),
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 20),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [HC.lime, HC.green]),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.hotel_rounded, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('hotels_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(15, w: FontWeight.w900)),
                Text(l.t('hotels_sub'), style: hT(9, c: HC.green)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: l.t('my_bookings'),
          icon: const Icon(Icons.receipt_long_rounded, color: HC.text, size: 22),
          onPressed: () => _push(const HotelMyBookingsPage()),
        ),
        IconButton(
          tooltip: l.t('hotelier_space'),
          icon: const Icon(Icons.storefront_rounded, color: HC.green, size: 22),
          onPressed: () => _push(const HotelManagerPage()),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _searchRow(HL l, HotelFilter f) {
    final activeCount = (f.minStars > 0 ? 1 : 0) + (f.maxPrice != null ? 1 : 0) + f.amenities.length;
    return Row(
      children: [
        Expanded(
          child: HGlass(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _search,
              onChanged: _onQuery,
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
                          _setFilter(ref.read(hotelFilterProvider).copyWith(query: ''));
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Badge(
          isLabelVisible: activeCount > 0,
          label: Text('$activeCount'),
          backgroundColor: HC.red,
          child: Material(
            color: HC.green,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _openFilters,
              child: const SizedBox(width: 50, height: 50, child: Icon(Icons.tune_rounded, color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cityChips(HL l, HotelFilter f) {
    Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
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
          for (final c in kHCities)
            chip('${hFlag(c.country)} ${c.name}', f.city == c.name, () => _setFilter(f.copyWith(city: c.name))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ HERO BANNER AUTO-SCROLL (photos : admins uniquement) + effet Ken Burns
// ═══════════════════════════════════════════════════════════════════════════

class _HotelHero extends ConsumerStatefulWidget {
  const _HotelHero();
  @override
  ConsumerState<_HotelHero> createState() => _HotelHeroState();
}

class _HotelHeroState extends ConsumerState<_HotelHero> {
  static const double _h = 232;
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
      _pc.animateToPage((_page + 1) % n, duration: const Duration(milliseconds: 750), curve: Curves.easeInOutCubic);
    });
  }

  int _count() {
    final n = ref.read(hotelHeroProvider).valueOrNull?.length ?? 0;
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
    final l = HL.of(context);
    final images = ref.watch(hotelHeroProvider).valueOrNull ?? <HotelHeroImage>[];
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final count = images.isEmpty ? 3 : images.length;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: HC.green.withOpacity(0.22), blurRadius: 26, offset: const Offset(0, 12))],
      ),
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
                itemBuilder: (_, i) => _KenBurns(child: images.isEmpty ? _DefaultSlide(index: i) : HImage(images[i].url)),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.30, 1.0],
                      colors: [Color(0x000B4D33), Color(0xDB0B4D33)],
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 12,
                start: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.82), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, color: HC.green, size: 12),
                          const SizedBox(width: 4),
                          Text(l.t('hero_badge'), style: hT(8.5)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isAdmin)
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: GestureDetector(
                    onTap: () => HotelHeroAdminSheet.show(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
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
                    Text(l.t('hero_title'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: hT(22, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05)),
                    const SizedBox(height: 4),
                    Text(l.t('hero_sub'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: hT(11, w: FontWeight.w600, c: Colors.white.withOpacity(0.92), h: 1.3)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 9,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < count; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _page ? 20 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _page ? HC.yellow : Colors.white.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(3),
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
}

class _KenBurns extends StatelessWidget {
  final Widget child;
  const _KenBurns({required this.child});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 1.09),
      duration: const Duration(seconds: 7),
      curve: Curves.easeOut,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}

class _DefaultSlide extends StatelessWidget {
  final int index;
  const _DefaultSlide({required this.index});

  @override
  Widget build(BuildContext context) {
    final pairs = <List<Color>>[
      [HC.greenDeep, HC.green],
      [const Color(0xFF00789E), HC.cyan],
      [const Color(0xFFB8541A), HC.orange],
    ];
    final p = pairs[index % 3];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p)),
      child: Stack(
        children: [
          PositionedDirectional(end: -30, top: -20, child: Icon(Icons.hotel_rounded, size: 190, color: Colors.white.withOpacity(0.12))),
          PositionedDirectional(
            start: -40,
            bottom: 20,
            child: Container(width: 140, height: 140, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.yellow.withOpacity(0.18))),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔘 CERCLES : raccourcis + « À l'affiche »
// ═══════════════════════════════════════════════════════════════════════════

class _RoundCat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _RoundCat({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return HPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withOpacity(0.14), color.withOpacity(0.32)]),
                border: Border.all(color: color.withOpacity(0.40)),
                boxShadow: [BoxShadow(color: color.withOpacity(0.20), blurRadius: 12, offset: const Offset(0, 5))],
              ),
              child: Icon(icon, color: color == HC.yellow ? HC.orange : color, size: 28),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(10.5, w: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _RoundItem extends StatelessWidget {
  final HomeItem item;
  final VoidCallback onTap;
  const _RoundItem({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final it = item;
    return HPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 98,
        child: Column(
          children: [
            SizedBox(
              width: 98,
              height: 100,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  HPulse(
                    child: Container(
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [HC.green, HC.yellow, HC.red]),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                        child: ClipOval(child: HImage(it.image, icon: it.isRoom ? Icons.bed_rounded : Icons.hotel_rounded)),
                      ),
                    ),
                  ),
                  if (it.discount > 0)
                    PositionedDirectional(top: 0, end: 0, child: HPill(text: '-${it.discount}%', color: HC.red, filled: true)),
                  Positioned(
                    bottom: -4,
                    left: 0,
                    right: 0,
                    child: Center(child: HAdminFlags(isRoom: it.isRoom, id: it.id, spotlight: it.isSpotlight, topBooked: it.isTopBooked, size: 26)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(11.5, w: FontWeight.w900)),
            Text(hMoney(it.price, it.currency), maxLines: 1, style: hT(10.5, c: HC.green, w: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏨 CARTE (hôtel ou chambre) : utilisée en grille 2 colonnes et en défilement
// ═══════════════════════════════════════════════════════════════════════════

class _ItemCard extends StatelessWidget {
  final HomeItem item;
  final HL l;
  final String? tag;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.l, required this.onTap, this.tag});

  @override
  Widget build(BuildContext context) {
    final it = item;
    final hasTag = tag != null && tag!.isNotEmpty;
    return HPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: HGlass(
        padding: EdgeInsets.zero,
        radius: 20,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                    child: HImage(it.image, icon: it.isRoom ? Icons.bed_rounded : Icons.hotel_rounded),
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.55, 1.0],
                          colors: [Color(0x00000000), Color(0x800B4D33)],
                        ),
                      ),
                    ),
                  ),
                  if (it.discount > 0)
                    PositionedDirectional(top: 8, start: 8, child: HPulse(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true))),
                  if (it.rating > 0)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: HC.green, borderRadius: BorderRadius.circular(11)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: HC.yellow, size: 12),
                            const SizedBox(width: 2),
                            Text(it.rating.toStringAsFixed(1), style: hT(10, c: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  if (hasTag)
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: HPill(
                        icon: tag!.startsWith('#') ? null : Icons.stadium_rounded,
                        text: tag!,
                        color: tag!.startsWith('#') ? HC.greenDeep : HC.orange,
                        filled: true,
                      ),
                    ),
                  PositionedDirectional(
                    bottom: 6,
                    end: 6,
                    child: HAdminFlags(isRoom: it.isRoom, id: it.id, spotlight: it.isSpotlight, topBooked: it.isTopBooked, size: 28),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (it.isRoom) ...[const Icon(Icons.bed_rounded, size: 12, color: HC.green), const SizedBox(width: 3)],
                      Expanded(child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900))),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: HC.muted)),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 13,
                    child: it.oldPrice == null
                        ? null
                        : Text(hMoney(it.oldPrice!, it.currency), style: hT(10, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
                  ),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: hMoney(it.price, it.currency), style: hT(14, c: HC.green, w: FontWeight.w900)),
                      TextSpan(text: l.t('per_night'), style: hT(9, w: FontWeight.w600, c: HC.faint)),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🦴 ÉTATS (chargement / vide / erreur) · CTA hôtelier
// ═══════════════════════════════════════════════════════════════════════════

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) => HPulse(
        fade: true,
        child: Container(decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(20))),
      );
}

class _SectionsSkeleton extends StatelessWidget {
  const _SectionsSkeleton();
  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
        );
    return HPulse(
      fade: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(150, 18),
            const SizedBox(height: 12),
            Row(children: [for (var i = 0; i < 3; i++) ...[Container(width: 92, height: 92, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.green.withOpacity(0.08))), const SizedBox(width: 12)]]),
            const SizedBox(height: 22),
            bar(180, 18),
            const SizedBox(height: 12),
            Row(children: [Expanded(child: bar(double.infinity, 190)), const SizedBox(width: 12), Expanded(child: bar(double.infinity, 190))]),
          ],
        ),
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
        child: Column(
          children: [
            Icon(icon, color: HC.green, size: 34),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: hT(13)),
            const SizedBox(height: 3),
            Text(sub, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: HC.green,
                side: BorderSide(color: HC.green.withOpacity(0.45)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Text(actionLabel, style: hT(11.5, c: HC.green)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerCta extends StatelessWidget {
  final HL l;
  final VoidCallback onTap;
  const _OwnerCta({required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return HPress(
      onTap: onTap,
      child: HGlass(
        radius: 24,
        border: HC.green.withOpacity(0.30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [HC.lime.withOpacity(0.20), Colors.white.withOpacity(0.85), HC.yellow.withOpacity(0.22)],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: HC.green.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.storefront_rounded, color: HC.green, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('owner_cta_title'), style: hT(14.5, w: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(l.t('owner_cta_sub'), style: hT(10.5, w: FontWeight.w500, c: HC.muted, h: 1.35)),
                  const SizedBox(height: 8),
                  HPill(icon: Icons.arrow_forward_rounded, text: l.t('owner_cta_btn'), color: HC.green, filled: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎚️ FILTRES
// ═══════════════════════════════════════════════════════════════════════════

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late HotelFilter _f = ref.read(hotelFilterProvider);

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final sorts = <String, String>{
      'recommended': l.t('sort_recommended'),
      'price_asc': l.t('sort_price_asc'),
      'price_desc': l.t('sort_price_desc'),
      'rating': l.t('sort_rating'),
      'distance': l.t('sort_distance'),
    };

    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(t, style: hT(12.5, w: FontWeight.w900)),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.t('filters'), style: hT(16, w: FontWeight.w900)),
              title('★'),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in [0, 3, 4, 5])
                    ChoiceChip(
                      label: Text(s == 0 ? l.t('stars_any') : '$s★+', style: hT(11.5)),
                      selected: _f.minStars == s,
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (_) => setState(() => _f = _f.copyWith(minStars: s)),
                    ),
                ],
              ),
              title(_f.maxPrice == null
                  ? l.t('price_max', a: {'p': l.t('unlimited')})
                  : l.t('price_max', a: {'p': 'USD ${_f.maxPrice!.round()}'})),
              Slider(
                value: (_f.maxPrice ?? 500).clamp(30, 500).toDouble(),
                min: 30,
                max: 500,
                divisions: 47,
                activeColor: HC.green,
                onChanged: (v) => setState(() => _f = v >= 500 ? _f.copyWith(clearPrice: true) : _f.copyWith(maxPrice: v)),
              ),
              title(l.t('amenities')),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final a in kHAmenities)
                    FilterChip(
                      avatar: Icon(a.icon, size: 15, color: HC.green),
                      label: Text(l.amenity(a), style: hT(11)),
                      selected: _f.amenities.contains(a.key),
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (v) {
                        final s = {..._f.amenities};
                        v ? s.add(a.key) : s.remove(a.key);
                        setState(() => _f = _f.copyWith(amenities: s));
                      },
                    ),
                ],
              ),
              title(l.t('sort')),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final e in sorts.entries)
                    ChoiceChip(
                      label: Text(e.value, style: hT(11.5)),
                      selected: _f.sort == e.key,
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (_) => setState(() => _f = _f.copyWith(sort: e.key)),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _f = HotelFilter(city: _f.city)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HC.green,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l.t('reset'), style: hT(12.5, c: HC.green)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(hotelFilterProvider.notifier).state = _f.copyWith(query: ref.read(hotelFilterProvider).query);
                        Navigator.pop(context);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: HC.green,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l.t('apply'), style: hT(12.5, c: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
