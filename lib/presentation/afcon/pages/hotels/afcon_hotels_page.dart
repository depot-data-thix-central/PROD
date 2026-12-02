// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/afcon_hotels_page.dart
// 🏨 Page principale Hôtels CAN 2027 · hero auto-scroll (photos admin)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotel_detail_page.dart';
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
  Timer? _deb;

  @override
  void dispose() {
    _deb?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _setFilter(HotelFilter f) => ref.read(hotelFilterProvider.notifier).state = f;

  void _onQuery(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 350),
        () => _setFilter(ref.read(hotelFilterProvider).copyWith(query: v.trim())));
  }

  void _push(Widget p) => Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  void _openHotel(String id) => _push(HotelDetailPage(hotelId: id));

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
    final deals = (ref.watch(hotelDealsProvider).valueOrNull ?? <HotelOffer>[]);
    final featured = (ref.watch(featuredHotelsProvider).valueOrNull ?? <AfconHotel>[]);
    final browsing = !f.isActive;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            const Positioned.fill(child: HBackground()),
            RefreshIndicator(
              color: HC.green,
              onRefresh: _refresh,
              child: CustomScrollView(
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
                          const SizedBox(height: 12),
                          _benefits(l),
                          const SizedBox(height: 18),
                          if (browsing && deals.isNotEmpty) ...[
                            HSectionTitle(title: l.t('deals_title'), subtitle: l.t('deals_sub')),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 214,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: deals.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (_, i) =>
                                    _DealCard(offer: deals[i], l: l, onTap: () => _openHotel(deals[i].hotelId)),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                          if (browsing && featured.isNotEmpty) ...[
                            HSectionTitle(title: l.t('featured_title'), subtitle: l.t('featured_sub')),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 252,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: featured.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (_, i) => SizedBox(
                                  width: 280,
                                  child: HotelCard(hotel: featured[i], compact: true, onTap: () => _openHotel(featured[i].id)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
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
                      loading: () => SliverList(
                        delegate: SliverChildBuilderDelegate((_, i) => const _SkeletonCard(), childCount: 3),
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
                          : SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: HotelCard(hotel: list[i], onTap: () => _openHotel(list[i].id)),
                                ),
                                childCount: list.length,
                              ),
                            ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 40),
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
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: sel ? HC.green : Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? HC.green : HC.green.withOpacity(0.22)),
              ),
              child: Text(label, style: hT(11.5, c: sel ? Colors.white : HC.text)),
            ),
          ),
        );

    return SizedBox(
      height: 38,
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

  Widget _benefits(HL l) {
    Widget item(IconData i, Color c, String t) => Expanded(
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.withOpacity(0.12), shape: BoxShape.circle),
                child: Icon(i, color: c, size: 19),
              ),
              const SizedBox(height: 5),
              Text(t, textAlign: TextAlign.center, maxLines: 2, style: hT(9.5, h: 1.15)),
            ],
          ),
        );
    return HGlass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          item(Icons.verified_rounded, HC.green, l.t('benefit_verified')),
          item(Icons.flash_on_rounded, HC.orange, l.t('benefit_direct')),
          item(Icons.support_agent_rounded, HC.cyan, l.t('benefit_contact')),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ HERO BANNER AUTO-SCROLL (photos chargées par les admins uniquement)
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
      _pc.animateToPage((_page + 1) % n, duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);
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
                itemBuilder: (_, i) => images.isEmpty ? _DefaultSlide(index: i) : HImage(images[i].url),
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
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.82),
                        borderRadius: BorderRadius.circular(16),
                      ),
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
                        duration: const Duration(milliseconds: 220),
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
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -30,
            top: -20,
            child: Icon(Icons.hotel_rounded, size: 190, color: Colors.white.withOpacity(0.12)),
          ),
          PositionedDirectional(
            start: -40,
            bottom: 20,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(shape: BoxShape.circle, color: HC.yellow.withOpacity(0.18)),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏨 CARTES
// ═══════════════════════════════════════════════════════════════════════════

class HotelCard extends StatelessWidget {
  final AfconHotel hotel;
  final VoidCallback onTap;
  final bool compact;
  const HotelCard({super.key, required this.hotel, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final h = hotel;
    final amen = h.amenities.map(hAmenity).whereType<HAmenity>().toList();

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(22),
      child: HGlass(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: compact ? 140 : 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                    child: HImage(h.coverUrl),
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.5, 1.0],
                          colors: [Color(0x00000000), Color(0x8C0B4D33)],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.45), borderRadius: BorderRadius.circular(12)),
                      child: HStars(h.stars, size: 12),
                    ),
                  ),
                  if (h.rating > 0)
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: HC.green, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: HC.yellow, size: 13),
                            const SizedBox(width: 3),
                            Text(h.rating.toStringAsFixed(1), style: hT(11, c: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  if (h.isFeatured)
                    PositionedDirectional(
                      bottom: 10,
                      start: 10,
                      child: HPill(icon: Icons.local_fire_department_rounded, text: l.t('featured_badge'), color: HC.red, filled: true),
                    ),
                  PositionedDirectional(
                    bottom: 10,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: HC.yellow, borderRadius: BorderRadius.circular(14)),
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: '${l.t('from')} ', style: hT(9, c: HC.greenDeep, w: FontWeight.w700)),
                          TextSpan(text: hMoney(h.priceFrom, h.currency), style: hT(12, c: HC.greenDeep, w: FontWeight.w900)),
                          TextSpan(text: l.t('per_night'), style: hT(9, c: HC.greenDeep, w: FontWeight.w700)),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(14.5, w: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: HC.green, size: 14),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text('${h.city} · ${h.flag} ${l.country(h.country)}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w600, c: HC.muted)),
                      ),
                    ],
                  ),
                  if (h.distanceKm != null || (h.nearStadium ?? '').isNotEmpty) ...[
                    const SizedBox(height: 7),
                    HPill(
                      icon: Icons.stadium_rounded,
                      color: HC.orange,
                      text: h.distanceKm != null
                          ? l.t('km_stadium', a: {'n': h.distanceKm!.toStringAsFixed(1)})
                          : h.nearStadium!,
                    ),
                  ],
                  if (!compact && amen.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final a in amen.take(6))
                          Container(
                            margin: const EdgeInsetsDirectional.only(end: 6),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(color: HC.green.withOpacity(0.09), shape: BoxShape.circle),
                            child: Icon(a.icon, size: 15, color: HC.green),
                          ),
                        if (amen.length > 6) Text('+${amen.length - 6}', style: hT(11, c: HC.muted)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DealCard extends StatelessWidget {
  final HotelOffer offer;
  final HL l;
  final VoidCallback onTap;
  const _DealCard({required this.offer, required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cur = offer.hotelCurrency ?? 'USD';
    return SizedBox(
      width: 250,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: HGlass(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 116,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                      child: HImage(offer.imageUrl ?? offer.hotelCover),
                    ),
                    if (offer.discountPercent > 0)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: HPill(text: '-${offer.discountPercent}%', color: HC.red, filled: true),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(offer.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text('${offer.hotelName ?? ''} · ${offer.hotelCity ?? ''}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w600, c: HC.muted)),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(hMoney(offer.finalPrice, cur), style: hT(14, c: HC.green, w: FontWeight.w900)),
                        Text(l.t('per_night'), style: hT(10, w: FontWeight.w600, c: HC.faint)),
                        const SizedBox(width: 6),
                        if (offer.discountPercent > 0)
                          Text(hMoney(offer.pricePerNight, cur),
                              style: hT(10.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
                      ],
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

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) => Container(
        height: 270,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: HC.green.withOpacity(0.06), borderRadius: BorderRadius.circular(22)),
      );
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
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
                  ? '${l.t('price_max', a: {'p': l.t('unlimited')})}'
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
