// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_detail_page.dart
// 🍽️ Détail restaurant · MENU filtrable (local / spécial / promo / catégories) ·
//    fiche plat · réservation de table
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../hotels/hotel_repository.dart' show hotelUid, hotelUserEmail;
import '../hotels/hotel_ui.dart';
import 'restaurant_fx.dart';
import 'restaurant_models.dart';
import 'restaurant_repository.dart';
import 'restaurant_ui.dart';

class RestaurantDetailPage extends ConsumerStatefulWidget {
  final String restaurantId;
  final String? focusDishId;
  const RestaurantDetailPage({super.key, required this.restaurantId, this.focusDishId});
  @override
  ConsumerState<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends ConsumerState<RestaurantDetailPage> {
  final _pc = PageController();
  int _img = 0;
  String _filter = 'all';
  bool _opened = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _launch(String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) hSnack(context, RL.of(context).t('err_open'));
    } catch (_) {
      if (mounted) hSnack(context, RL.of(context).t('err_open'));
    }
  }

  String _digits(String s) => s.replaceAll(RegExp(r'[^0-9+]'), '');

  void _reserve(AfconRestaurant r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(restaurant: r),
    );
  }

  void _showDish(AfconRestaurant r, RestaurantDish d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DishSheet(dish: d, currency: r.currency, onReserve: () {
        Navigator.pop(context);
        _reserve(r);
      }),
    );
  }

  List<RestaurantDish> _filtered(List<RestaurantDish> all) => switch (_filter) {
        'all' => all,
        'local' => all.where((d) => d.isLocal).toList(),
        'special' => all.where((d) => d.isSpecial).toList(),
        'promo' => all.where((d) => d.isPromo).toList(),
        _ => all.where((d) => d.category == _filter).toList(),
      };

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final async = ref.watch(restaurantProvider(widget.restaurantId));
    final dishes = (ref.watch(restaurantDishesProvider(widget.restaurantId)).valueOrNull ?? <RestaurantDish>[]).where((d) => d.isAvailable).toList();

    Widget bare(Widget child) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(backgroundColor: Colors.white, foregroundColor: HC.text, elevation: 0),
          body: child,
        );

    return async.when(
      loading: () => bare(const Center(child: CircularProgressIndicator(color: HC.green))),
      error: (e, _) => bare(Center(child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(12, c: HC.red)))),
      data: (r) => r == null ? bare(Center(child: Text(l.t('not_found'), style: hT(14)))) : _content(context, l, r, dishes),
    );
  }

  Widget _content(BuildContext context, RL l, AfconRestaurant r, List<RestaurantDish> dishes) {
    final images = r.allImages;
    final feats = r.features.map(rFeature).whereType<HAmenity>().toList();
    final mapUrl = (r.lat != null && r.lng != null)
        ? 'https://www.google.com/maps/search/?api=1&query=${r.lat},${r.lng}'
        : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${r.name} ${r.city}')}';

    // Ouvre automatiquement la fiche du plat depuis l'accueil
    if (!_opened && widget.focusDishId != null) {
      final d = dishes.where((x) => x.id == widget.focusDishId).firstOrNull;
      if (d != null) {
        _opened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showDish(r, d);
        });
      }
    }

    final shown = _filtered(dishes);
    final cats = kRDishCats.where((c) => dishes.any((d) => d.category == c.key)).toList();

    Widget chip(String key, String label) {
      final sel = _filter == key;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _filter = key);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: sel ? HC.green : Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sel ? HC.green : HC.green.withOpacity(0.22)),
              boxShadow: sel ? [BoxShadow(color: HC.green.withOpacity(0.28), blurRadius: 10, offset: const Offset(0, 4))] : [],
            ),
            child: Text(label, style: hT(11.5, c: sel ? Colors.white : HC.text)),
          ),
        ),
      );
    }

    Widget action(IconData i, String label, Color c, String? url) => Expanded(
          child: Opacity(
            opacity: url == null ? 0.4 : 1,
            child: RxPress(
              onTap: url == null ? null : () => _launch(url),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: c.withOpacity(0.10), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withOpacity(0.25))),
                child: Column(children: [Icon(i, color: c, size: 21), const SizedBox(height: 4), Text(label, style: hT(10, c: c))]),
              ),
            ),
          ),
        );

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: HC.line)),
          boxShadow: [BoxShadow(color: HC.green.withOpacity(0.10), blurRadius: 18, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              if (r.priceFrom > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.t('from'), style: hT(10, w: FontWeight.w600, c: HC.faint)),
                    Text(hMoney(r.priceFrom, r.currency), style: hT(18, c: HC.green, w: FontWeight.w900)),
                  ],
                ),
              if (r.priceFrom > 0) const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _reserve(r),
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  icon: const Icon(Icons.event_seat_rounded, size: 18),
                  label: Text(l.t('reserve'), style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: HBackground()),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 290,
                backgroundColor: HC.greenDeep,
                automaticallyImplyLeading: false,
                leading: Padding(
                  padding: const EdgeInsets.all(7),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withOpacity(0.92),
                    child: IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 18), onPressed: () => Navigator.maybePop(context)),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Center(child: RxFlags(isDish: false, id: r.id, spotlight: r.isSpotlight, popular: r.isPopular)),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      images.isEmpty
                          ? const HImage(null, icon: Icons.restaurant_rounded)
                          : PageView.builder(
                              controller: _pc,
                              itemCount: images.length,
                              onPageChanged: (i) => setState(() => _img = i),
                              itemBuilder: (_, i) => HImage(images[i], icon: Icons.restaurant_rounded),
                            ),
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.6, 1.0], colors: [Color(0x00000000), Color(0x990B4D33)]),
                          ),
                        ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < images.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutBack,
                                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                  width: i == _img ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(color: i == _img ? HC.yellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3)),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RxReveal(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(r.level, style: hT(15, c: HC.green, w: FontWeight.w900)),
                                const Spacer(),
                                if (r.isPopular) ...[HPill(icon: Icons.favorite_rounded, text: l.t('cat_pop'), color: HC.red, filled: true), const SizedBox(width: 6)],
                                if (r.isSpotlight) HPill(icon: Icons.star_rounded, text: l.t('cat_spot'), color: HC.orange, filled: true),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(r.name, style: hT(22, w: FontWeight.w900, h: 1.15)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded, color: HC.green, size: 16),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text('${r.address == null || r.address!.isEmpty ? '' : '${r.address}, '}${r.city} · ${r.flag} ${l.country(r.country)}', style: hT(12, w: FontWeight.w600, c: HC.muted)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                r.isOpenNow
                                    ? HPulse(fade: true, child: HPill(icon: Icons.circle, text: '${l.t('open_now')} · ${r.openTime}–${r.closeTime}', color: HC.green, filled: true))
                                    : HPill(icon: Icons.circle, text: '${l.t('closed')} · ${r.openTime}–${r.closeTime}', color: HC.red, filled: true),
                                if (r.rating > 0) HPill(icon: Icons.star_rounded, color: HC.green, text: '${r.rating.toStringAsFixed(1)} · ${l.t('reviews', a: {'n': '${r.reviewsCount}'})}'),
                                if (r.distanceKm != null) HPill(icon: Icons.stadium_rounded, color: HC.orange, text: l.t('km_stadium', a: {'n': r.distanceKm!.toStringAsFixed(1)})),
                                for (final k in r.cuisines)
                                  if (rCuisine(k) != null) HPill(text: '${rCuisine(k)!.emoji} ${l.cuisine(rCuisine(k)!)}', color: rCuisine(k)!.color),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          action(Icons.call_rounded, l.t('call'), HC.green, (r.phone ?? '').isEmpty ? null : 'tel:${_digits(r.phone!)}'),
                          const SizedBox(width: 8),
                          action(Icons.chat_rounded, l.t('whatsapp'), const Color(0xFF1FA855), (r.whatsapp ?? '').isEmpty ? null : 'https://wa.me/${_digits(r.whatsapp!).replaceAll('+', '')}'),
                          const SizedBox(width: 8),
                          action(Icons.mail_rounded, l.t('email'), HC.cyan, (r.email ?? '').isEmpty ? null : 'mailto:${r.email}'),
                          const SizedBox(width: 8),
                          action(Icons.map_rounded, l.t('map'), HC.orange, mapUrl),
                        ],
                      ),
                      if ((r.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 20),
                        HSectionTitle(title: l.t('about')),
                        const SizedBox(height: 8),
                        Text(r.description!, style: hT(12.5, w: FontWeight.w500, c: HC.muted, h: 1.55)),
                      ],
                      const SizedBox(height: 22),
                      HSectionTitle(title: l.t('menu')),
                      const SizedBox(height: 10),
                      if (dishes.isEmpty)
                        HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('menu_empty'), style: hT(12, w: FontWeight.w600, c: HC.faint))))
                      else ...[
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              chip('all', l.t('d_all')),
                              if (dishes.any((d) => d.isLocal)) chip('local', '🇰🇪 ${l.t('d_local_f')}'),
                              if (dishes.any((d) => d.isSpecial)) chip('special', '🔥 ${l.t('d_special_f')}'),
                              if (dishes.any((d) => d.isPromo)) chip('promo', '🏷️ ${l.t('d_promo_f')}'),
                              for (final c in cats) chip(c.key, '${c.emoji} ${l.cat(c)}'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(a), child: c)),
                          child: Column(
                            key: ValueKey(_filter),
                            children: [
                              for (var i = 0; i < shown.length; i++)
                                RxReveal(
                                  index: i,
                                  from: const Offset(0, 22),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _DishTile(dish: shown[i], currency: r.currency, l: l, onTap: () => _showDish(r, shown[i])),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(l.t('order_hint'), style: hT(10, w: FontWeight.w500, c: HC.faint)),
                      ],
                      if (feats.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        HSectionTitle(title: l.t('features_title')),
                        const SizedBox(height: 10),
                        HGlass(
                          radius: 20,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final a in feats)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(color: HC.green.withOpacity(0.07), borderRadius: BorderRadius.circular(14)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(a.icon, color: HC.green, size: 15), const SizedBox(width: 6), Text(l.feat(a), style: hT(11, c: HC.text))]),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      HSectionTitle(title: l.t('practical')),
                      const SizedBox(height: 10),
                      HGlass(
                        radius: 20,
                        child: Column(
                          children: [
                            _InfoRow(Icons.schedule_rounded, l.t('hours'), '${r.openTime} – ${r.closeTime}'),
                            if ((r.address ?? '').isNotEmpty) _InfoRow(Icons.place_rounded, l.t('address'), r.address!),
                            if (r.distanceKm != null) _InfoRow(Icons.stadium_rounded, l.t('near_stadium'), '${r.nearStadium ?? ''} · ${l.t('km_stadium', a: {'n': r.distanceKm!.toStringAsFixed(1)})}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      HSectionTitle(title: l.t('tips_title')),
                      const SizedBox(height: 10),
                      HGlass(
                        radius: 20,
                        tint: const Color(0xCCFFF9DB),
                        border: HC.yellow.withOpacity(0.7),
                        child: Column(
                          children: [
                            for (final k in ['tip1', 'tip2', 'tip3'])
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [const Icon(Icons.lightbulb_rounded, color: HC.orange, size: 16), const SizedBox(width: 8), Expanded(child: Text(l.t(k), style: hT(11.5, w: FontWeight.w600, c: HC.muted, h: 1.4)))],
                                ),
                              ),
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
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: HC.green, size: 18),
          const SizedBox(width: 10),
          SizedBox(width: 82, child: Text(label, style: hT(11.5, c: HC.muted))),
          Expanded(child: Text(value, style: hT(12, w: FontWeight.w700))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🍛 LIGNE DE MENU
// ═══════════════════════════════════════════════════════════════════════════

class _DishTile extends StatelessWidget {
  final RestaurantDish dish;
  final String currency;
  final RL l;
  final VoidCallback onTap;
  const _DishTile({required this.dish, required this.currency, required this.l, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = dish;
    return RxPress(
      onTap: onTap,
      child: HGlass(
        radius: 18,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(14), child: HImage(d.imageUrl, icon: Icons.restaurant_rounded)),
                  if (d.isPromo) PositionedDirectional(top: 5, start: 5, child: RxShimmer(child: HPill(text: '-${d.discountPercent}%', color: HC.red, filled: true))),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900, h: 1.15)),
                  if ((d.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(d.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w500, c: HC.muted, h: 1.3)),
                  ],
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      if (d.isLocal) HPill(icon: Icons.flag_rounded, text: l.t('tag_local'), color: HC.green),
                      if (d.isSpecial) RxWiggle(child: HPill(icon: Icons.local_fire_department_rounded, text: l.t('tag_special'), color: HC.orange)),
                      if (d.isVeg) HPill(icon: Icons.eco_rounded, text: l.t('tag_veg'), color: HC.lime),
                      if (d.spicy > 0) Text('🌶️' * d.spicy, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(hMoney(d.finalPrice, currency), style: hT(15, c: HC.green, w: FontWeight.w900)),
                      if (d.isPromo) ...[const SizedBox(width: 6), Text(hMoney(d.price, currency), style: hT(10.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough))],
                    ],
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
// 🍲 FICHE PLAT
// ═══════════════════════════════════════════════════════════════════════════

class _DishSheet extends StatelessWidget {
  final RestaurantDish dish;
  final String currency;
  final VoidCallback onReserve;
  const _DishSheet({required this.dish, required this.currency, required this.onReserve});

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final d = dish;
    final left = d.promoDaysLeft;
    final cat = rDishCat(d.category);
    return HSheet(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RxReveal(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      HImage(d.imageUrl, icon: Icons.restaurant_rounded),
                      if (d.isPromo) PositionedDirectional(top: 12, start: 12, child: RxShimmer(child: HPill(text: '-${d.discountPercent}%', color: HC.red, filled: true))),
                      PositionedDirectional(
                        top: 12,
                        end: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (d.isLocal) HPill(icon: Icons.flag_rounded, text: l.t('tag_local'), color: HC.green, filled: true),
                            if (d.isSpecial) ...[const SizedBox(height: 4), RxWiggle(child: HPill(icon: Icons.local_fire_department_rounded, text: l.t('tag_special'), color: HC.orange, filled: true))],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (cat != null) Text('${cat.emoji}  ${l.cat(cat)}', style: hT(11, w: FontWeight.w700, c: HC.muted)),
            const SizedBox(height: 2),
            Text(d.name, style: hT(21, w: FontWeight.w900, h: 1.15)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (d.isVeg) HPill(icon: Icons.eco_rounded, text: l.t('tag_veg'), color: HC.lime),
                if (d.spicy > 0) HPill(text: '🌶️' * d.spicy, color: HC.red),
                if (d.prepMinutes != null) HPill(icon: Icons.timer_rounded, text: l.t('prep', a: {'n': '${d.prepMinutes}'}), color: HC.cyan),
                if ((d.origin ?? '').isNotEmpty) HPill(icon: Icons.public_rounded, text: l.t('origin', a: {'o': d.origin!}), color: HC.green),
              ],
            ),
            if ((d.description ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(d.description!, style: hT(12.5, w: FontWeight.w500, c: HC.muted, h: 1.55)),
            ],
            if (left != null) ...[
              const SizedBox(height: 10),
              Text(left <= 0 ? l.t('promo_last') : l.t('promo_left', a: {'n': '$left'}), style: hT(11, w: FontWeight.w800, c: HC.red)),
            ],
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(hMoney(d.finalPrice, currency), style: hT(24, c: HC.green, w: FontWeight.w900)),
                if (d.isPromo) ...[const SizedBox(width: 8), Text(hMoney(d.price, currency), style: hT(13, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough))],
                const Spacer(),
                FilledButton.icon(
                  onPressed: onReserve,
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  icon: const Icon(Icons.event_seat_rounded, size: 17),
                  label: Text(l.t('reserve'), style: hT(12, c: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🪑 RÉSERVATION DE TABLE
// ═══════════════════════════════════════════════════════════════════════════

class _BookingSheet extends ConsumerStatefulWidget {
  final AfconRestaurant restaurant;
  const _BookingSheet({required this.restaurant});
  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController(text: hotelUserEmail ?? '');
  final _notes = TextEditingController();
  DateTime? _date;
  String? _time;
  int _guests = 2;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  List<String> _slots() {
    final r = widget.restaurant;
    var o = rMins(r.openTime), c = rMins(r.closeTime);
    if (c <= o) c += 24 * 60;
    final out = <String>[];
    for (var m = o; m <= c - 60; m += 30) {
      final mm = m % (24 * 60);
      out.add('${(mm ~/ 60).toString().padLeft(2, '0')}:${(mm % 60).toString().padLeft(2, '0')}');
    }
    return out.isEmpty ? ['12:00', '19:00'] : out;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today,
      lastDate: DateTime(2027, 12, 31),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: HC.green, onPrimary: Colors.white, onSurface: HC.text)),
        child: child!,
      ),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    final l = RL.of(context);
    if (hotelUid == null) {
      hSnack(context, l.t('login_required'));
      return;
    }
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || _date == null || _time == null) {
      hSnack(context, l.t('fill_required'));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _sending = true);
    try {
      await RestaurantRepo.createBooking({
        'restaurant_id': widget.restaurant.id,
        'guest_name': _name.text.trim(),
        'guest_phone': _phone.text.trim(),
        'guest_email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'booking_date': DateFormat('yyyy-MM-dd').format(_date!),
        'booking_time': _time,
        'guests': _guests,
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      });
      ref.invalidate(myRBookingsProvider);
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.t('book_sent'))));
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final r = widget.restaurant;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.t('book_title'), style: hT(17, w: FontWeight.w900)),
              Text(r.name, style: hT(12, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(color: HC.green.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_rounded, color: HC.green, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_date == null ? l.t('pick_date') : l.date(_date!, pattern: 'EEEE d MMM yyyy'), style: hT(12.5, w: FontWeight.w700, c: _date == null ? HC.muted : HC.text))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(l.t('time'), style: hT(12.5)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in _slots())
                    ChoiceChip(
                      label: Text(s, style: hT(11)),
                      selected: _time == s,
                      selectedColor: HC.green.withOpacity(0.2),
                      onSelected: (_) => setState(() => _time = s),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              HCounter(label: l.t('guests'), value: _guests, max: 30, onChanged: (v) => setState(() => _guests = v)),
              const SizedBox(height: 6),
              TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: rDec(l.t('full_name'), icon: Icons.person_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: rDec(l.t('phone'), icon: Icons.phone_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: rDec(l.t('email_opt'), icon: Icons.mail_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _notes, maxLines: 2, decoration: rDec(l.t('notes_opt'), icon: Icons.edit_note_rounded)),
              const SizedBox(height: 12),
              if (_date != null && _time != null)
                HGlass(
                  radius: 18,
                  tint: HC.green.withOpacity(0.07),
                  border: HC.green.withOpacity(0.2),
                  child: Row(
                    children: [
                      const Icon(Icons.event_available_rounded, color: HC.green),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${l.t('table_for', a: {'n': '$_guests'})} · ${l.date(_date!, pattern: 'd MMM')} · $_time', style: hT(12.5, w: FontWeight.w800))),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(l.t('pay_note'), style: hT(10, w: FontWeight.w500, c: HC.faint, h: 1.4)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _sending
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          _submit();
                        },
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: _sending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(l.t('confirm_booking'), style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
