// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurants_page.dart
// 🍽️ Accueil Restaurants CAN 2027
//    Hero (photos admin) + pluie d'emojis · bandeau défilant · cuisines rondes ·
//    À l'affiche · Populaires · Saveurs locales · Spéciaux · Promos ·
//    Petits prix · Près des stades · grille 2 colonnes
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_repository.dart' show isAdminProvider;
import '../hotels/hotel_ui.dart';
import 'restaurant_detail_page.dart';
import 'restaurant_fx.dart';
import 'restaurant_manager_page.dart';
import 'restaurant_models.dart';
import 'restaurant_repository.dart';
import 'restaurant_ui.dart';

class AfconRestaurantsPage extends ConsumerStatefulWidget {
  const AfconRestaurantsPage({super.key});
  @override
  ConsumerState<AfconRestaurantsPage> createState() => _AfconRestaurantsPageState();
}

class _AfconRestaurantsPageState extends ConsumerState<AfconRestaurantsPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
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

  void _setFilter(RFilter f) => ref.read(restaurantFilterProvider.notifier).state = f;

  void _onQuery(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 350), () => _setFilter(ref.read(restaurantFilterProvider).copyWith(query: v.trim())));
  }

  void _push(Widget p) => Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  void _open(RHomeItem it) => _push(RestaurantDetailPage(restaurantId: it.restaurantId, focusDishId: it.dishId));

  Future<void> _refresh() async {
    refreshRestaurants(ref);
    ref.invalidate(restaurantHeroProvider);
    try {
      await ref.read(restaurantsProvider.future);
    } catch (_) {}
  }

  void _openFilters() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _FilterSheet(),
      );

  static const SliverGridDelegate _grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.74,
  );

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final f = ref.watch(restaurantFilterProvider);
    final rests = ref.watch(restaurantsProvider);
    final sections = ref.watch(restaurantHomeProvider);
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final browsing = !f.isActive;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: AnimatedScale(
          scale: _showTop ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          child: FloatingActionButton.small(
            heroTag: 'rest_top',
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
                          const _RHero(),
                          const SizedBox(height: 10),
                          _ticker(l),
                          const SizedBox(height: 12),
                          _searchRow(l, f),
                          const SizedBox(height: 12),
                          _cityChips(l, f),
                          const SizedBox(height: 14),
                          _cuisines(l, f),
                          const SizedBox(height: 16),
                          if (browsing)
                            sections.when(
                              loading: () => const _SectionsSkeleton(),
                              error: (e, _) => const SizedBox.shrink(),
                              data: (s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _sections(s, l, isAdmin)),
                            ),
                          HSectionTitle(
                            title: l.t('all_rest'),
                            subtitle: rests.valueOrNull == null ? null : l.t('results', a: {'n': '${rests.valueOrNull!.length}'}),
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
                    sliver: rests.when(
                      loading: () => SliverGrid(
                        gridDelegate: _grid,
                        delegate: SliverChildBuilderDelegate((_, i) => const _SkeletonCard(), childCount: 4),
                      ),
                      error: (e, _) => SliverToBoxAdapter(
                        child: _StateBox(icon: Icons.wifi_off_rounded, title: l.t('err_load'), sub: '$e', actionLabel: l.t('retry'), onAction: _refresh),
                      ),
                      data: (list) => list.isEmpty
                          ? SliverToBoxAdapter(
                              child: _StateBox(
                                icon: Icons.restaurant_rounded,
                                title: l.t('no_results'),
                                sub: l.t('no_results_sub'),
                                actionLabel: l.t('reset'),
                                onAction: () {
                                  _search.clear();
                                  _setFilter(const RFilter());
                                },
                              ),
                            )
                          : SliverGrid(
                              gridDelegate: _grid,
                              delegate: SliverChildBuilderDelegate(
                                (_, i) {
                                  final it = RHomeItem.fromRestaurant(list[i]);
                                  return RxReveal(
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
                      child: _OwnerCta(l: l, onTap: () => _push(const RestaurantManagerPage())),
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

  // ─── Sections ───
  List<Widget> _sections(RHomeSections s, RL l, bool isAdmin) {
    var n = 0;

    Widget sec(IconData icon, Color c, String title, String sub, Widget body) {
      return RxReveal(
        index: n++,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RxFloat(
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c.withOpacity(0.18), c.withOpacity(0.36)]),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: c, size: 21),
                    ),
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
      );
    }

    Widget rounds(List<RHomeItem> items) => SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => RxReveal(index: i, from: const Offset(40, 0), child: _RoundItem(item: items[i], onTap: () => _open(items[i]))),
          ),
        );

    Widget grid(List<RHomeItem> items, {int max = 6}) => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.74,
          children: [
            for (var i = 0; i < items.length && i < max; i++)
              RxReveal(index: i, child: _ItemCard(item: items[i], l: l, onTap: () => _open(items[i]))),
          ],
        );

    Widget hlist(List<RHomeItem> items, String Function(int i, RHomeItem it)? tag) => SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 170,
              child: RxReveal(
                index: i,
                from: const Offset(40, 0),
                child: _ItemCard(item: items[i], l: l, tag: tag?.call(i, items[i]), onTap: () => _open(items[i])),
              ),
            ),
          ),
        );

    final out = <Widget>[];

    if (isAdmin && (s.spotlight.isEmpty || s.popular.isEmpty)) {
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
              Expanded(child: Text(l.t('admin_hint'), style: hT(10.5, w: FontWeight.w600, c: HC.muted, h: 1.4))),
            ],
          ),
        ),
      ));
    }

    if (s.spotlight.isNotEmpty) out.add(sec(Icons.star_rounded, HC.orange, l.t('cat_spot'), l.t('cat_spot_sub'), rounds(s.spotlight)));
    if (s.popular.isNotEmpty) out.add(sec(Icons.favorite_rounded, HC.red, l.t('cat_pop'), l.t('cat_pop_sub'), grid(s.popular, max: 4)));
    if (s.local.isNotEmpty) out.add(sec(Icons.flag_rounded, HC.green, l.t('cat_local'), l.t('cat_local_sub'), hlist(s.local, null)));
    if (s.special.isNotEmpty) out.add(sec(Icons.local_fire_department_rounded, HC.orange, l.t('cat_special'), l.t('cat_special_sub'), hlist(s.special, null)));
    if (s.promo.isNotEmpty) out.add(sec(Icons.local_offer_rounded, HC.red, l.t('cat_promo'), l.t('cat_promo_sub'), grid(s.promo)));
    if (s.cheapest.isNotEmpty) out.add(sec(Icons.savings_rounded, HC.green, l.t('cat_cheap'), l.t('cat_cheap_sub'), hlist(s.cheapest, (i, _) => '#${i + 1}')));
    if (s.nearby.isNotEmpty) {
      out.add(sec(Icons.stadium_rounded, HC.cyan, l.t('cat_near'), l.t('cat_near_sub'),
          hlist(s.nearby, (_, it) => it.distanceKm == null ? '' : '${it.distanceKm!.toStringAsFixed(1)} km')));
    }
    return out;
  }

  // ─── Bandeau défilant ───
  Widget _ticker(RL l) {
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
          chip('🍲', l.t('tk1'), HC.green),
          chip('🔥', l.t('tk2'), HC.orange),
          chip('🏷️', l.t('tk3'), HC.red),
          chip('🏟️', l.t('tk4'), HC.cyan),
          chip('🪑', l.t('tk5'), HC.greenDeep),
        ],
      ),
    );
  }

  // ─── Cuisines rondes (filtre) ───
  Widget _cuisines(RL l, RFilter f) {
    return SizedBox(
      height: 106,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          _CuisineRound(emoji: '🍽️', label: l.t('all'), color: HC.green, selected: f.cuisine == null, onTap: () => _setFilter(f.copyWith(clearCuisine: true))),
          for (final c in kRCuisines)
            _CuisineRound(
              emoji: c.emoji,
              label: l.cuisine(c),
              color: c.color,
              selected: f.cuisine == c.key,
              onTap: () => _setFilter(f.cuisine == c.key ? f.copyWith(clearCuisine: true) : f.copyWith(cuisine: c.key)),
            ),
        ],
      ),
    );
  }

  SliverAppBar _appBar(RL l) {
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
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.78), border: const Border(bottom: BorderSide(color: HC.line))),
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
              gradient: const LinearGradient(colors: [HC.orange, HC.red]),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.t('r_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(15, w: FontWeight.w900)),
                Text(l.t('r_sub'), style: hT(9, c: HC.green)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: l.t('my_bookings'),
          icon: const Icon(Icons.event_seat_rounded, color: HC.text, size: 22),
          onPressed: () => _push(const RestaurantMyBookingsPage()),
        ),
        IconButton(
          tooltip: l.t('manager'),
          icon: const Icon(Icons.storefront_rounded, color: HC.green, size: 22),
          onPressed: () => _push(const RestaurantManagerPage()),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _searchRow(RL l, RFilter f) {
    final activeCount = (f.maxLevel < 4 ? 1 : 0) + f.features.length;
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
                          _setFilter(ref.read(restaurantFilterProvider).copyWith(query: ''));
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

  Widget _cityChips(RL l, RFilter f) {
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
          for (final c in kHCities) chip('${hFlag(c.country)} ${c.name}', f.city == c.name, () => _setFilter(f.copyWith(city: c.name))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ HERO : photos admin · Ken Burns · pluie d'emojis · titre scintillant
// ═══════════════════════════════════════════════════════════════════════════

class _RHero extends ConsumerStatefulWidget {
  const _RHero();
  @override
  ConsumerState<_RHero> createState() => _RHeroState();
}

class _RHeroState extends ConsumerState<_RHero> {
  static const double _h = 244;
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
    final n = ref.read(restaurantHeroProvider).valueOrNull?.length ?? 0;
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
    final l = RL.of(context);
    final images = ref.watch(restaurantHeroProvider).valueOrNull ?? <RestaurantHeroImage>[];
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final count = images.isEmpty ? 3 : images.length;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: HC.orange.withOpacity(0.26), blurRadius: 28, offset: const Offset(0, 12))],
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
                itemBuilder: (_, i) => _KenBurns(child: images.isEmpty ? _DefaultSlide(index: i) : HImage(images[i].url, icon: Icons.restaurant_rounded)),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.25, 1.0],
                      colors: [Color(0x000B4D33), Color(0xE00B4D33)],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: RxEmojiRain(emojis: ['🍲', '🍗', '🌶️', '🥘', '🍢', '🍋', '🥭', '🌽'], count: 14)),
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.restaurant_menu_rounded, color: HC.orange, size: 12),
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
                    onTap: () => RestaurantHeroSheet.show(context),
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
                    RxShimmer(
                      child: Text(l.t('hero_title'),
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(24, w: FontWeight.w900, c: Colors.white, st: FontStyle.italic, h: 1.05)),
                    ),
                    const SizedBox(height: 4),
                    Text(l.t('hero_sub'),
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w600, c: Colors.white.withOpacity(0.92), h: 1.3)),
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
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _page ? 22 : 6,
                        height: 6,
                        decoration: BoxDecoration(color: i == _page ? HC.yellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3)),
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
      tween: Tween(begin: 1.0, end: 1.1),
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
    const pairs = <List<Color>>[
      [Color(0xFFB8541A), HC.orange],
      [HC.greenDeep, HC.green],
      [Color(0xFF9B1C1C), HC.red],
    ];
    const emojis = ['🍲', '🍗', '🥘'];
    final p = pairs[index % 3];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p)),
      child: Stack(
        children: [
          PositionedDirectional(end: -20, top: 10, child: RxFloat(amplitude: 10, child: Text(emojis[index % 3], style: const TextStyle(fontSize: 150)))),
          PositionedDirectional(
            start: -40,
            bottom: 10,
            child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: HC.yellow.withOpacity(0.18))),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔘 CUISINES RONDES · « À l'affiche » rond
// ═══════════════════════════════════════════════════════════════════════════

class _CuisineRound extends StatelessWidget {
  final String emoji, label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _CuisineRound({required this.emoji, required this.label, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withOpacity(0.14), color.withOpacity(0.34)]),
      ),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
    );
    return RxPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 82,
        child: Column(
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: const Duration(milliseconds: 380),
              curve: Curves.elasticOut,
              child: selected
                  ? RxSpinRing(size: 68, child: inner)
                  : Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color.withOpacity(0.4)), boxShadow: [BoxShadow(color: color.withOpacity(0.18), blurRadius: 10, offset: const Offset(0, 4))]),
                      child: ClipOval(child: inner),
                    ),
            ),
            const SizedBox(height: 7),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(10, w: selected ? FontWeight.w900 : FontWeight.w700, c: selected ? HC.green : HC.text, h: 1.15)),
          ],
        ),
      ),
    );
  }
}

class _RoundItem extends StatelessWidget {
  final RHomeItem item;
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
        child: Column(
          children: [
            SizedBox(
              width: 100,
              height: 104,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  RxSpinRing(size: 94, child: HImage(it.image, icon: it.isDish ? Icons.restaurant_rounded : Icons.storefront_rounded)),
                  if (it.discount > 0)
                    PositionedDirectional(top: 0, end: 0, child: RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true))),
                  if (it.isSpecial)
                    const PositionedDirectional(top: 0, start: 0, child: RxWiggle(child: Text('🔥', style: TextStyle(fontSize: 20)))),
                  Positioned(
                    bottom: -4,
                    left: 0,
                    right: 0,
                    child: Center(child: RxFlags(isDish: it.isDish, id: it.id, spotlight: it.isSpotlight, popular: it.isPopular, size: 26)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(11.5, w: FontWeight.w900)),
            if (it.price > 0) Text(hMoney(it.price, it.currency), maxLines: 1, style: hT(10.5, c: HC.green, w: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🍛 CARTE (restaurant ou plat)
// ═══════════════════════════════════════════════════════════════════════════

class _ItemCard extends StatelessWidget {
  final RHomeItem item;
  final RL l;
  final String? tag;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.l, required this.onTap, this.tag});

  @override
  Widget build(BuildContext context) {
    final it = item;
    final hasTag = tag != null && tag!.isNotEmpty;
    final badges = <Widget>[
      if (it.discount > 0) RxShimmer(child: HPill(text: '-${it.discount}%', color: HC.red, filled: true)),
      if (it.isLocal && it.isDish) HPill(icon: Icons.flag_rounded, text: l.t('tag_local'), color: HC.green, filled: true),
      if (it.isSpecial) RxWiggle(child: HPill(icon: Icons.local_fire_department_rounded, text: l.t('tag_special'), color: HC.orange, filled: true)),
    ];

    return RxPress(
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
                    child: HImage(it.image, icon: it.isDish ? Icons.restaurant_rounded : Icons.storefront_rounded),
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
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < badges.length; i++) ...[if (i > 0) const SizedBox(height: 4), badges[i]],
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (it.rating > 0)
                          Container(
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
                        if (it.isVeg) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.eco_rounded, color: HC.green, size: 13),
                          ),
                        ],
                        if (it.spicy > 0) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                            child: Text('🌶️' * it.spicy, style: const TextStyle(fontSize: 9)),
                          ),
                        ],
                      ],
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
                    )
                  else if (it.open != null)
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: it.open!
                          ? HPulse(fade: true, child: HPill(icon: Icons.circle, text: l.t('open_now'), color: HC.green, filled: true))
                          : HPill(icon: Icons.circle, text: l.t('closed'), color: HC.red, filled: true),
                    ),
                  PositionedDirectional(
                    bottom: 6,
                    end: 6,
                    child: RxFlags(isDish: it.isDish, id: it.id, spotlight: it.isSpotlight, popular: it.isPopular, size: 28),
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
                  Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900)),
                  const SizedBox(height: 1),
                  Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: HC.muted)),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 13,
                    child: it.oldPrice == null ? null : Text(hMoney(it.oldPrice!, it.currency), style: hT(10, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
                  ),
                  it.price > 0
                      ? Text.rich(
                          TextSpan(children: [
                            if (!it.isDish) TextSpan(text: '${l.t('from')} ', style: hT(9, w: FontWeight.w600, c: HC.faint)),
                            TextSpan(text: hMoney(it.price, it.currency), style: hT(14, c: HC.green, w: FontWeight.w900)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : const SizedBox(height: 18),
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
// 🦴 ÉTATS · CTA · FILTRES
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
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: HC.green.withOpacity(0.08), borderRadius: BorderRadius.circular(10)));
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
          ],
        ),
      ),
    );
  }
}

class _OwnerCta extends StatelessWidget {
  final RL l;
  final VoidCallback onTap;
  const _OwnerCta({required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return RxPress(
      onTap: onTap,
      child: HGlass(
        radius: 24,
        border: HC.orange.withOpacity(0.35),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [HC.orange.withOpacity(0.20), Colors.white.withOpacity(0.85), HC.yellow.withOpacity(0.22)]),
        child: Row(
          children: [
            RxFloat(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: HC.orange.withOpacity(0.14), shape: BoxShape.circle),
                child: const Center(child: Text('👨‍🍳', style: TextStyle(fontSize: 26))),
              ),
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

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late RFilter _f = ref.read(restaurantFilterProvider);

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final sorts = <String, String>{
      'recommended': l.t('sort_recommended'),
      'price_asc': l.t('sort_price_asc'),
      'rating': l.t('sort_rating'),
      'distance': l.t('sort_distance'),
    };

    Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: Text(t, style: hT(12.5, w: FontWeight.w900)));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.t('filters'), style: hT(16, w: FontWeight.w900)),
              title(l.t('price_level_max', a: {'p': _f.maxLevel >= 4 ? l.t('any') : rLevel(_f.maxLevel)})),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 1; i <= 4; i++)
                    ChoiceChip(
                      label: Text(i == 4 ? l.t('any') : rLevel(i), style: hT(11.5)),
                      selected: _f.maxLevel == i,
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (_) => setState(() => _f = _f.copyWith(maxLevel: i)),
                    ),
                ],
              ),
              title(l.t('features')),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final a in kRFeatures)
                    FilterChip(
                      avatar: Icon(a.icon, size: 15, color: HC.green),
                      label: Text(l.feat(a), style: hT(11)),
                      selected: _f.features.contains(a.key),
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (v) {
                        final s = {..._f.features};
                        v ? s.add(a.key) : s.remove(a.key);
                        setState(() => _f = _f.copyWith(features: s));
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
                      onPressed: () => setState(() => _f = RFilter(city: _f.city, cuisine: _f.cuisine)),
                      style: OutlinedButton.styleFrom(foregroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: Text(l.t('reset'), style: hT(12.5, c: HC.green)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(restaurantFilterProvider.notifier).state = _f.copyWith(query: ref.read(restaurantFilterProvider).query);
                        Navigator.pop(context);
                      },
                      style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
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
