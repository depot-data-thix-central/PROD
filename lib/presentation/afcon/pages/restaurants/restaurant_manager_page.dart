// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_manager_page.dart
// 🏢 Espace restaurateur : restaurants · MENU · réservations · MODÉRATION ADMIN
//    + RestaurantHeroSheet (photos du hero, admin) + RestaurantMyBookingsPage
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_repository.dart' show HotelRepo, hotelUid, isAdminProvider;
import '../hotels/hotel_ui.dart';
import 'restaurant_detail_page.dart';
import 'restaurant_forms.dart';
import 'restaurant_fx.dart';
import 'restaurant_models.dart';
import 'restaurant_repository.dart';
import 'restaurant_ui.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🏢 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class RestaurantManagerPage extends ConsumerWidget {
  const RestaurantManagerPage({super.key});

  PreferredSizeWidget _bar(RL l, TabBar? tabs) => AppBar(
        backgroundColor: Colors.white,
        foregroundColor: HC.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(l.t('manager_title'), style: hT(16, w: FontWeight.w900)),
        bottom: tabs,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = RL.of(context);
    if (hotelUid == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _bar(l, null),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.t('login_manager'), textAlign: TextAlign.center, style: hT(14, w: FontWeight.w600, c: HC.muted)))),
      );
    }

    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final tabs = <Tab>[
      Tab(icon: const Icon(Icons.storefront_rounded, size: 18), text: l.t('tab_rest')),
      Tab(icon: const Icon(Icons.restaurant_menu_rounded, size: 18), text: l.t('tab_menu')),
      Tab(icon: const Icon(Icons.event_seat_rounded, size: 18), text: l.t('tab_book')),
      if (isAdmin) Tab(icon: const Icon(Icons.admin_panel_settings_rounded, size: 18), text: l.t('tab_admin')),
    ];

    return DefaultTabController(
      key: ValueKey(isAdmin),
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _bar(
          l,
          TabBar(isScrollable: true, tabAlignment: TabAlignment.start, labelColor: HC.green, unselectedLabelColor: HC.muted, indicatorColor: HC.green, labelStyle: hT(11), tabs: tabs),
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: HBackground()),
            TabBarView(
              children: [
                const _MyRestaurantsTab(),
                const RestaurantDishesTab(),
                const _BookingsTab(),
                if (isAdmin) const _AdminTab(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏪 MES RESTAURANTS (avec compteurs animés)
// ═══════════════════════════════════════════════════════════════════════════

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final num value;
  final String label;
  const _Stat({required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: HGlass(
        radius: 18,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            RxFloat(amplitude: 3, child: Icon(icon, color: color, size: 22)),
            const SizedBox(height: 4),
            RxCountUp(value: value, style: hT(20, c: color, w: FontWeight.w900)),
            Text(label, style: hT(10, w: FontWeight.w600, c: HC.muted)),
          ],
        ),
      ),
    );
  }
}

class _MyRestaurantsTab extends ConsumerWidget {
  const _MyRestaurantsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = RL.of(context);
    final async = ref.watch(myRestaurantsProvider);
    final dishCount = ref.watch(ownerDishCountProvider).valueOrNull ?? 0;
    final pending = (ref.watch(ownerRBookingsProvider).valueOrNull ?? <RestaurantBooking>[]).where((b) => b.status == 'pending').length;

    return RefreshIndicator(
      color: HC.green,
      onRefresh: () async {
        ref.invalidate(myRestaurantsProvider);
        try {
          await ref.read(myRestaurantsProvider.future);
        } catch (_) {}
      },
      child: ListView(
        padding: const EdgeInsets.all(14),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              _Stat(icon: Icons.storefront_rounded, color: HC.green, value: async.valueOrNull?.length ?? 0, label: l.t('stat_rest')),
              const SizedBox(width: 10),
              _Stat(icon: Icons.restaurant_menu_rounded, color: HC.orange, value: dishCount, label: l.t('stat_dishes')),
              const SizedBox(width: 10),
              _Stat(icon: Icons.notifications_active_rounded, color: HC.red, value: pending, label: l.t('stat_pending')),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RestaurantFormPage())),
            style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            icon: const Icon(Icons.add_business_rounded, size: 19),
            label: Text(l.t('create_rest'), style: hT(13, c: Colors.white)),
          ),
          const SizedBox(height: 14),
          async.when(
            loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
            error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
            data: (list) => list.isEmpty
                ? HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_rest'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
                : Column(
                    children: [
                      for (var i = 0; i < list.length; i++)
                        RxReveal(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: HGlass(
                              padding: const EdgeInsets.all(11),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 68, height: 68, child: HImage(list[i].coverUrl, icon: Icons.restaurant_rounded))),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(list[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(14, w: FontWeight.w900)),
                                            const SizedBox(height: 2),
                                            Text('${list[i].city} · ${list[i].flag} · ${list[i].level}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                            const SizedBox(height: 4),
                                            if (list[i].priceFrom > 0) Text('${l.t('from')} ${hMoney(list[i].priceFrom, list[i].currency)}', style: hT(11.5, c: HC.green)),
                                          ],
                                        ),
                                      ),
                                      HStatusBadge(list[i].status),
                                    ],
                                  ),
                                  if (list[i].status == 'pending') ...[
                                    const SizedBox(height: 8),
                                    Text(l.t('pending_note'), style: hT(10.5, w: FontWeight.w600, c: HC.orange, h: 1.35)),
                                  ],
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 4,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailPage(restaurantId: list[i].id))),
                                        icon: const Icon(Icons.visibility_rounded, size: 16),
                                        label: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                                      ),
                                      TextButton.icon(
                                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantFormPage(restaurant: list[i]))),
                                        icon: const Icon(Icons.edit_rounded, size: 16, color: HC.green),
                                        label: Text(l.t('edit'), style: hT(11, c: HC.green)),
                                      ),
                                      TextButton.icon(
                                        onPressed: () async {
                                          if (!await rConfirm(context, l)) return;
                                          try {
                                            await RestaurantRepo.deleteRestaurant(list[i].id);
                                            refreshRestaurants(ref);
                                          } catch (e) {
                                            if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                          }
                                        },
                                        icon: const Icon(Icons.delete_rounded, size: 16, color: HC.red),
                                        label: Text(l.t('delete'), style: hT(11, c: HC.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 RÉSERVATIONS REÇUES
// ═══════════════════════════════════════════════════════════════════════════

class _BookingsTab extends ConsumerStatefulWidget {
  const _BookingsTab();
  @override
  ConsumerState<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends ConsumerState<_BookingsTab> {
  String _filter = 'all';

  Future<void> _set(RestaurantBooking b, String status) async {
    final l = RL.of(context);
    try {
      await RestaurantRepo.setBookingStatus(b.id, status);
      ref.invalidate(ownerRBookingsProvider);
    } catch (e) {
      if (mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final async = ref.watch(ownerRBookingsProvider);

    return RefreshIndicator(
      color: HC.green,
      onRefresh: () async {
        ref.invalidate(ownerRBookingsProvider);
        try {
          await ref.read(ownerRBookingsProvider.future);
        } catch (_) {}
      },
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
        error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(20), child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)))]),
        data: (all) {
          final list = _filter == 'all' ? all : all.where((b) => b.status == _filter).toList();
          final pending = all.where((b) => b.status == 'pending').length;
          return ListView(
            padding: const EdgeInsets.all(14),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (pending > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: HGlass(
                    radius: 16,
                    tint: const Color(0xCCFFF9DB),
                    border: HC.yellow.withOpacity(0.7),
                    padding: const EdgeInsets.all(11),
                    child: Row(children: [const RxWiggle(child: Icon(Icons.notifications_active_rounded, color: HC.orange, size: 18)), const SizedBox(width: 8), Text(l.t('summary_pending', a: {'n': '$pending'}), style: hT(12.5))]),
                  ),
                ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final s in ['all', 'pending', 'confirmed', 'cancelled'])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(label: Text(s == 'all' ? l.t('all') : l.t('st_$s'), style: hT(11)), selected: _filter == s, selectedColor: HC.green.withOpacity(0.18), onSelected: (_) => setState(() => _filter = s)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_bookings'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
              else
                for (var i = 0; i < list.length; i++)
                  RxReveal(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: HGlass(
                        padding: const EdgeInsets.all(13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [Expanded(child: Text(list[i].restaurantName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w700, c: HC.muted))), HStatusBadge(list[i].status)]),
                            const SizedBox(height: 4),
                            Text(list[i].guestName, style: hT(15, w: FontWeight.w900)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.event_rounded, size: 15, color: HC.green),
                                const SizedBox(width: 5),
                                Expanded(child: Text('${l.date(list[i].date, pattern: 'EEE d MMM yyyy')} · ${list[i].time}', style: hT(11.5, w: FontWeight.w700))),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(l.t('table_for', a: {'n': '${list[i].guests}'}), style: hT(11, w: FontWeight.w600, c: HC.muted)),
                            if ((list[i].notes ?? '').isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text('“${list[i].notes}”', style: hT(11, w: FontWeight.w500, c: HC.muted, st: FontStyle.italic)),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Spacer(),
                                IconButton(onPressed: () => rCall(list[i].guestPhone), icon: const Icon(Icons.call_rounded, color: HC.green), tooltip: list[i].guestPhone),
                                if (list[i].status == 'pending') ...[
                                  OutlinedButton(
                                    onPressed: () => _set(list[i], 'cancelled'),
                                    style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: const BorderSide(color: HC.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                    child: Text(l.t('decline'), style: hT(11, c: HC.red)),
                                  ),
                                  const SizedBox(width: 6),
                                  FilledButton(
                                    onPressed: () => _set(list[i], 'confirmed'),
                                    style: FilledButton.styleFrom(backgroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                    child: Text(l.t('confirm'), style: hT(11, c: Colors.white)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ MODÉRATION ADMIN : approuver · à la une · ★ À L'AFFICHE · ❤ POPULAIRES
// ═══════════════════════════════════════════════════════════════════════════

class _AdminTab extends ConsumerWidget {
  const _AdminTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = RL.of(context);
    final async = ref.watch(adminRestaurantsProvider);

    Future<void> run(Future<void> Function() f) async {
      try {
        await f();
        refreshRestaurants(ref);
      } catch (e) {
        if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        OutlinedButton.icon(
          onPressed: () => RestaurantHeroSheet.show(context),
          icon: const Icon(Icons.add_photo_alternate_rounded),
          style: OutlinedButton.styleFrom(foregroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          label: Text(l.t('hero_admin'), style: hT(12.5, c: HC.green)),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
          data: (list) {
            final sorted = [...list]..sort((a, b) => (a.status == 'pending' ? 0 : 1).compareTo(b.status == 'pending' ? 0 : 1));
            return Column(
              children: [
                for (var i = 0; i < sorted.length; i++)
                  RxReveal(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: HGlass(
                        padding: const EdgeInsets.all(11),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 56, height: 56, child: HImage(sorted[i].coverUrl, icon: Icons.restaurant_rounded))),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(sorted[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900)),
                                      Text('${sorted[i].city} · ${sorted[i].flag}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                    ],
                                  ),
                                ),
                                HStatusBadge(sorted[i].status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                RxFlags(isDish: false, id: sorted[i].id, spotlight: sorted[i].isSpotlight, popular: sorted[i].isPopular, size: 34),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailPage(restaurantId: sorted[i].id))),
                                  child: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                                ),
                              ],
                            ),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                if (sorted[i].status != 'approved')
                                  FilledButton(
                                    onPressed: () => run(() => RestaurantRepo.moderate(sorted[i].id, 'approved')),
                                    style: FilledButton.styleFrom(backgroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                    child: Text(l.t('approve'), style: hT(11, c: Colors.white)),
                                  ),
                                if (sorted[i].status != 'rejected')
                                  OutlinedButton(
                                    onPressed: () => run(() => RestaurantRepo.moderate(sorted[i].id, 'rejected')),
                                    style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: const BorderSide(color: HC.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                    child: Text(l.t('reject'), style: hT(11, c: HC.red)),
                                  ),
                                if (sorted[i].status == 'approved') ...[
                                  Text(l.t('feature'), style: hT(11, c: HC.muted)),
                                  Switch(value: sorted[i].isFeatured, activeColor: HC.orange, onChanged: (v) => run(() => RestaurantRepo.setFeatured(sorted[i].id, v))),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ PHOTOS DU HERO (ADMIN uniquement — RLS + Storage)
// ═══════════════════════════════════════════════════════════════════════════

class RestaurantHeroSheet extends ConsumerStatefulWidget {
  const RestaurantHeroSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const RestaurantHeroSheet(),
      );

  @override
  ConsumerState<RestaurantHeroSheet> createState() => _RestaurantHeroSheetState();
}

class _RestaurantHeroSheetState extends ConsumerState<RestaurantHeroSheet> {
  bool _busy = false;

  Future<void> _add() async {
    final imgs = await HotelRepo.pick(multiple: true);
    if (imgs.isEmpty) return;
    setState(() => _busy = true);
    try {
      await RestaurantRepo.addHero(imgs);
      ref.invalidate(restaurantHeroProvider);
    } catch (e) {
      if (mounted) hSnack(context, RL.of(context).t('err_generic', a: {'e': '$e'}));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(String id) async {
    setState(() => _busy = true);
    try {
      await RestaurantRepo.deleteHero(id);
      ref.invalidate(restaurantHeroProvider);
    } catch (e) {
      if (mounted) hSnack(context, RL.of(context).t('err_generic', a: {'e': '$e'}));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final heroes = ref.watch(restaurantHeroProvider);

    return HSheet(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [const Icon(Icons.add_photo_alternate_rounded, color: HC.green), const SizedBox(width: 8), Expanded(child: Text(l.t('hero_admin'), style: hT(16, w: FontWeight.w900)))]),
            const SizedBox(height: 2),
            Text(l.t('hero_admin_sub'), style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
            const SizedBox(height: 14),
            heroes.when(
              loading: () => const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: HC.green))),
              error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
              data: (list) => list.isEmpty
                  ? Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Center(child: Text(l.t('hero_empty'), style: hT(12, w: FontWeight.w600, c: HC.faint))))
                  : GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 16 / 9,
                      children: [
                        for (final h in list)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                HImage(h.url, icon: Icons.restaurant_rounded),
                                PositionedDirectional(
                                  top: 6,
                                  end: 6,
                                  child: GestureDetector(
                                    onTap: _busy ? null : () => _delete(h.id),
                                    child: Container(width: 28, height: 28, decoration: const BoxDecoration(color: HC.red, shape: BoxShape.circle), child: const Icon(Icons.delete_rounded, color: Colors.white, size: 16)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _add,
                style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.upload_rounded, size: 18),
                label: Text(l.t('hero_add'), style: hT(12.5, c: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧳 MES RÉSERVATIONS DE TABLE (visiteur)
// ═══════════════════════════════════════════════════════════════════════════

class RestaurantMyBookingsPage extends ConsumerWidget {
  const RestaurantMyBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = RL.of(context);
    final async = ref.watch(myRBookingsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, foregroundColor: HC.text, elevation: 0, scrolledUnderElevation: 0, title: Text(l.t('my_bookings_title'), style: hT(16, w: FontWeight.w900))),
      body: Stack(
        children: [
          const Positioned.fill(child: HBackground()),
          hotelUid == null
              ? Center(child: Text(l.t('login_required'), style: hT(13, w: FontWeight.w600, c: HC.muted)))
              : RefreshIndicator(
                  color: HC.green,
                  onRefresh: () async {
                    ref.invalidate(myRBookingsProvider);
                    try {
                      await ref.read(myRBookingsProvider.future);
                    } catch (_) {}
                  },
                  child: async.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
                    error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(20), child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)))]),
                    data: (list) => list.isEmpty
                        ? ListView(children: [const SizedBox(height: 120), Center(child: Text(l.t('no_bookings'), style: hT(12.5, w: FontWeight.w600, c: HC.faint)))])
                        : ListView(
                            padding: const EdgeInsets.all(14),
                            children: [
                              for (var i = 0; i < list.length; i++)
                                RxReveal(
                                  index: i,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: HGlass(
                                      padding: const EdgeInsets.all(13),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(children: [Expanded(child: Text(list[i].restaurantName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(14.5, w: FontWeight.w900))), HStatusBadge(list[i].status)]),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(Icons.event_rounded, size: 15, color: HC.green),
                                              const SizedBox(width: 5),
                                              Expanded(child: Text('${l.date(list[i].date, pattern: 'EEE d MMM yyyy')} · ${list[i].time}', style: hT(11.5, w: FontWeight.w700))),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(l.t('table_for', a: {'n': '${list[i].guests}'}), style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Spacer(),
                                              TextButton(
                                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailPage(restaurantId: list[i].restaurantId))),
                                                child: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                                              ),
                                              if (list[i].status != 'cancelled')
                                                TextButton(
                                                  onPressed: () async {
                                                    try {
                                                      await RestaurantRepo.setBookingStatus(list[i].id, 'cancelled');
                                                      ref.invalidate(myRBookingsProvider);
                                                    } catch (e) {
                                                      if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                                    }
                                                  },
                                                  child: Text(l.t('cancel_booking'), style: hT(11, c: HC.red)),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
        ],
      ),
    );
  }
}
