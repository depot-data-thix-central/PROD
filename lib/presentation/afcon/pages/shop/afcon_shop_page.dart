// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/shop/afcon_shop_page.dart
// 🛍️ AFCON SHOP — Boutique officielle CAN 2027 (charte home, UX market)
// ─ Recherche · catégories · vedettes · grille · panier · checkout
// ─ Bouton admin au coin du hero (visible UNIQUEMENT rôle admin)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/afcon_shop_models.dart';
import '../../providers/afcon_shop_provider.dart';
import '../../widgets/afcon_shop_kit.dart';
import 'shop_admin_page.dart';

class AfconShopPage extends ConsumerStatefulWidget {
  const AfconShopPage({super.key});
  @override
  ConsumerState<AfconShopPage> createState() => _AfconShopPageState();
}

class _AfconShopPageState extends ConsumerState<AfconShopPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconShopProvider.notifier).ensureLoaded());
  }

  void _push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _snack(String msg, {bool ok = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), behavior: SnackBarBehavior.floating,
      backgroundColor: ok ? kShopGreenDeep : kShopRed,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  void _openCart() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const _CartSheet());
  }

  void _openProduct(AfconShopProduct p) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _ProductSheet(product: p));
  }

  void _quickAdd(AfconShopProduct p, ShopL l) {
    if (p.outOfStock) return;
    if (p.sizes.isNotEmpty) { _openProduct(p); return; }
    HapticFeedback.selectionClick();
    ref.read(afconShopProvider.notifier).add(ShopCartLine(product: p));
    _snack(l.t('added'));
  }

  @override
  Widget build(BuildContext context) {
    final l = ShopL.of(context);
    final state = ref.watch(afconShopProvider);
    final notifier = ref.read(afconShopProvider.notifier);
    final visible = state.visible;
    final showFeatured = state.featured.isNotEmpty && state.category == 'all' && state.query.trim().isEmpty;

    return Directionality(
      textDirection: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.white),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Stack(children: [
            const Positioned.fill(child: ShopPageBackground()),
            RefreshIndicator(
              color: kShopGreen, backgroundColor: Colors.white,
              onRefresh: () => notifier.refresh(),
              child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
                _appBar(l, state),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (state.error != null) ...[
                        ShopGlass(blur: 0, radius: 16, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), tint: const Color(0xFFFFEDEC), border: kShopRed.withOpacity(0.35),
                          child: Row(children: [
                            const Icon(Icons.wifi_off_rounded, color: kShopRed, size: 16), const SizedBox(width: 8),
                            Expanded(child: Text(l.t('empty_shop_sub'), style: const TextStyle(color: kShopMuted, fontSize: 10.5))),
                            TextButton(onPressed: notifier.refresh, child: Text(l.t('retry'), style: const TextStyle(color: kShopRed, fontWeight: FontWeight.w800, fontSize: 11.5))),
                          ])),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        onChanged: notifier.setQuery,
                        style: const TextStyle(color: kShopText, fontSize: 12.5, fontWeight: FontWeight.w600),
                        decoration: shopInput(l.t('search_hint'), icon: Icons.search_rounded),
                      ),
                      const SizedBox(height: 12),
                      _ShopHero(l: l, isAdmin: state.isAdmin, onAdmin: () => _push(const ShopAdminPage()), onJerseys: () => notifier.setCategory('jerseys')),
                      const SizedBox(height: 14),
                      _CategoryChips(l: l, selected: state.category, onTap: notifier.setCategory),
                      if (showFeatured) ...[
                        const SizedBox(height: 16),
                        ShopSectionHeader(title: l.t('featured'), subtitle: l.t('featured_sub')),
                        const SizedBox(height: 8),
                        SizedBox(height: 178, child: ListView.separated(
                          scrollDirection: Axis.horizontal, itemCount: state.featured.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) { final p = state.featured[i]; return _FeaturedCard(product: p, l: l, onTap: () => _openProduct(p), onAdd: () => _quickAdd(p, l)); },
                        )),
                      ],
                      const SizedBox(height: 16),
                      ShopSectionHeader(title: l.t('catalog'), subtitle: l.t('catalog_sub', args: {'n': '${visible.length}'})),
                      const SizedBox(height: 8),
                      if (state.loading && state.products.isEmpty)
                        const SizedBox(height: 220, child: Center(child: CircularProgressIndicator(color: kShopGreen)))
                      else if (visible.isEmpty)
                        ShopGlass(child: ShopEmpty(icon: Icons.shopping_bag_outlined, title: state.products.isEmpty ? l.t('empty_shop') : l.t('no_results'), subtitle: l.t('empty_shop_sub')))
                      else
                        GridView.count(
                          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.62,
                          children: [for (final p in visible) _ProductCard(product: p, l: l, onTap: () => _openProduct(p), onAdd: () => _quickAdd(p, l))],
                        ),
                      const SizedBox(height: 120),
                    ]),
                  ),
                ),
              ]),
            ),
            if (state.cartCount > 0)
              Positioned(left: 0, right: 0, bottom: 0,
                child: SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 10),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: _CartBar(l: l, count: state.cartCount, subtotal: state.cartSubtotal, onTap: _openCart)))),
          ]),
        ),
      ),
    );
  }

  SliverAppBar _appBar(ShopL l, AfconShopState state) {
    return SliverAppBar(
      pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 60,
      backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false, titleSpacing: 6,
      flexibleSpace: ClipRect(child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.74), border: const Border(bottom: BorderSide(color: kShopLine)))),
      )),
      leading: IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), icon: const Icon(Icons.arrow_back_rounded, color: kShopText, size: 22), onPressed: () => Navigator.of(context).maybePop()),
      title: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [kShopGreen, kShopGreenDeep])), child: const Icon(Icons.shopping_bag_rounded, color: kShopYellow, size: 19)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const Text('AFCON SHOP', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kShopText, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.3)),
          Text(l.t('shop_sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopGreen, fontWeight: FontWeight.w700, fontSize: 9, letterSpacing: 0.4)),
        ])),
      ]),
      actions: [
        Badge(
          isLabelVisible: state.cartCount > 0, label: Text('${state.cartCount > 99 ? '99+' : state.cartCount}'), backgroundColor: kShopRed,
          child: IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), padding: EdgeInsets.zero, icon: const Icon(Icons.shopping_cart_outlined, color: kShopText, size: 22), onPressed: _openCart),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO PROMO + 🔑 BOUTON ADMIN AU COIN (même pattern que le hero de la home)
// ═══════════════════════════════════════════════════════════════════════════

class _ShopHero extends StatelessWidget {
  final ShopL l; final bool isAdmin; final VoidCallback onAdmin, onJerseys;
  const _ShopHero({required this.l, required this.isAdmin, required this.onAdmin, required this.onJerseys});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: kShopGreen.withOpacity(0.22), blurRadius: 26, offset: const Offset(0, 12))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 158,
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [kShopGreenDeep, kShopGreen, Color(0xFF0E8A52)])),
          child: Stack(children: [
            PositionedDirectional(end: -22, bottom: -28, child: Icon(Icons.sports_soccer_rounded, size: 150, color: Colors.white.withOpacity(0.10))),
            PositionedDirectional(start: -30, top: -34, child: Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, color: kShopYellow.withOpacity(0.14)))),
            PositionedDirectional(top: 12, start: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(16), border: Border.all(color: kShopGlassBorder)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.verified_rounded, color: kShopGreen, size: 12), const SizedBox(width: 4),
                  Text(l.t('official_caf'), style: const TextStyle(color: kShopText, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                ]),
              )),
            // 🔑 Visible UNIQUEMENT pour les admins — coin haut/droit, comme le hero
            if (isAdmin)
              PositionedDirectional(top: 10, end: 10,
                child: Semantics(button: true, label: l.t('admin_space'),
                  child: GestureDetector(onTap: onAdmin,
                    child: Container(width: 38, height: 38,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.90), shape: BoxShape.circle, border: Border.all(color: kShopGlassBorder), boxShadow: [BoxShadow(color: kShopGreenDeep.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4))]),
                      child: const Icon(Icons.admin_panel_settings_rounded, color: kShopGreen, size: 20))))),
            PositionedDirectional(start: 16, end: 96, bottom: 14,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('hero_title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, letterSpacing: -0.3, height: 1.05)),
                const SizedBox(height: 3),
                Text(l.t('hero_sub'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.90), fontSize: 10, fontWeight: FontWeight.w600)),
                const SizedBox(height: 9),
                GestureDetector(onTap: onJerseys,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: kShopYellow, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(l.t('hero_cta'), style: const TextStyle(color: kShopGreenDeep, fontSize: 10.5, fontWeight: FontWeight.w900)),
                      Icon(l.isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: kShopGreenDeep, size: 15),
                    ]),
                  )),
              ])),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ CATÉGORIES
// ═══════════════════════════════════════════════════════════════════════════

class _CategoryChips extends StatelessWidget {
  final ShopL l; final String selected; final ValueChanged<String> onTap;
  const _CategoryChips({required this.l, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cats = ['all', ...kShopCategories];
    return SizedBox(height: 36, child: ListView.separated(
      scrollDirection: Axis.horizontal, itemCount: cats.length,
      separatorBuilder: (_, __) => const SizedBox(width: 7),
      itemBuilder: (_, i) {
        final c = cats[i]; final sel = c == selected;
        return InkWell(
          borderRadius: BorderRadius.circular(18), onTap: () { HapticFeedback.selectionClick(); onTap(c); },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: sel ? kShopGreen : Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? kShopGreen : kShopGreen.withOpacity(0.22))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(shopCategoryIcon(c), size: 13, color: sel ? Colors.white : kShopGreen), const SizedBox(width: 5),
              Text(l.cat(c), style: TextStyle(color: sel ? Colors.white : kShopText, fontSize: 10.5, fontWeight: FontWeight.w800)),
            ]),
          ),
        );
      },
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🃏 CARTES PRODUIT
// ═══════════════════════════════════════════════════════════════════════════

class _ProductImage extends StatelessWidget {
  final AfconShopProduct p; final int memWidth;
  const _ProductImage({required this.p, this.memWidth = 400});
  @override
  Widget build(BuildContext context) {
    if (p.image.isEmpty) {
      return Container(color: kShopGreen.withOpacity(0.06), child: Icon(shopCategoryIcon(p.category), color: kShopGreen.withOpacity(0.35), size: 40));
    }
    return CachedNetworkImage(imageUrl: p.image, fit: BoxFit.cover, memCacheWidth: memWidth,
      placeholder: (_, __) => Container(color: kShopGreen.withOpacity(0.08)),
      errorWidget: (_, __, ___) => Container(color: kShopGreen.withOpacity(0.06), child: const Icon(Icons.broken_image_rounded, color: kShopFaint)));
  }
}

class _AddMini extends StatelessWidget {
  final bool enabled; final VoidCallback onTap;
  const _AddMini({required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: enabled ? kShopGreen : kShopFaint.withOpacity(0.4), borderRadius: BorderRadius.circular(15),
        child: InkWell(borderRadius: BorderRadius.circular(15), onTap: enabled ? onTap : null,
          child: const SizedBox(width: 30, height: 30, child: Icon(Icons.add_rounded, color: Colors.white, size: 18))),
      );
}

class _ProductCard extends StatelessWidget {
  final AfconShopProduct product; final ShopL l; final VoidCallback onTap, onAdd;
  const _ProductCard({required this.product, required this.l, required this.onTap, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(20),
      child: ShopGlass(radius: 20, padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Stack(fit: StackFit.expand, children: [
            _ProductImage(p: p),
            PositionedDirectional(top: 8, start: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (p.hasPromo) ...[ShopBadge('-${p.promoPercent}%', bg: kShopRed, fg: Colors.white), const SizedBox(height: 4)],
                if (p.isNew) ...[ShopBadge(l.t('badge_new')), const SizedBox(height: 4)],
                if (p.isOfficial) ShopBadge(l.t('official'), bg: Colors.white.withOpacity(0.9), fg: kShopGreen),
              ])),
            if (p.outOfStock)
              Positioned.fill(child: Container(color: Colors.white.withOpacity(0.72), child: Center(child: ShopBadge(l.t('out_of_stock'), bg: kShopRed, fg: Colors.white)))),
          ])),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopText, fontSize: 11.5, fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: 3),
              Text(l.cat(p.category), style: const TextStyle(color: kShopFaint, fontSize: 9, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(shopPrice(p.price), style: const TextStyle(color: kShopGreen, fontSize: 14, fontWeight: FontWeight.w900)),
                  if (p.hasPromo) Text(shopPrice(p.compareAtPrice!), style: const TextStyle(color: kShopFaint, fontSize: 9.5, decoration: TextDecoration.lineThrough)),
                ])),
                _AddMini(enabled: !p.outOfStock, onTap: onAdd),
              ]),
              if (p.lowStock) ...[const SizedBox(height: 3), Text(l.t('low_stock', args: {'n': '${p.stock}'}), style: const TextStyle(color: kShopOrange, fontSize: 8.5, fontWeight: FontWeight.w800))],
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final AfconShopProduct product; final ShopL l; final VoidCallback onTap, onAdd;
  const _FeaturedCard({required this.product, required this.l, required this.onTap, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return SizedBox(width: 225, child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(20),
      child: ShopGlass(radius: 20, padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 104, child: Stack(fit: StackFit.expand, children: [
            _ProductImage(p: p),
            if (p.hasPromo) PositionedDirectional(top: 8, start: 8, child: ShopBadge('-${p.promoPercent}%', bg: kShopRed, fg: Colors.white)),
            PositionedDirectional(top: 8, end: 8, child: ShopBadge(l.t('featured'), bg: kShopYellow)),
          ])),
          Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopText, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text(shopPrice(p.price), style: const TextStyle(color: kShopGreen, fontSize: 14, fontWeight: FontWeight.w900))),
                _AddMini(enabled: !p.outOfStock, onTap: onAdd),
              ]),
            ])),
        ]),
      ),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔍 FICHE PRODUIT (sheet)
// ═══════════════════════════════════════════════════════════════════════════

class _ProductSheet extends ConsumerStatefulWidget {
  final AfconShopProduct product;
  const _ProductSheet({required this.product});
  @override
  ConsumerState<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends ConsumerState<_ProductSheet> {
  int _qty = 1; String? _size; bool _sizeError = false; int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l = ShopL.of(context);
    final p = widget.product;
    final images = p.images.isEmpty ? const [''] : p.images;

    return ShopSheetShell(heightFactor: 0.88,
      child: Column(children: [
        const ShopSheetHandle(),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(20),
              child: SizedBox(height: 240, child: Stack(children: [
                PageView.builder(itemCount: images.length, onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => images[i].isEmpty
                      ? Container(color: kShopGreen.withOpacity(0.06), child: Icon(shopCategoryIcon(p.category), color: kShopGreen.withOpacity(0.35), size: 64))
                      : CachedNetworkImage(imageUrl: images[i], fit: BoxFit.cover, memCacheWidth: 800, placeholder: (_, __) => Container(color: kShopGreen.withOpacity(0.08)))),
                if (images.length > 1)
                  Positioned(left: 0, right: 0, bottom: 9, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < images.length; i++)
                      AnimatedContainer(duration: const Duration(milliseconds: 220), margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _page ? 20 : 6, height: 6,
                        decoration: BoxDecoration(color: i == _page ? kShopYellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3))),
                  ])),
                if (p.hasPromo) PositionedDirectional(top: 10, start: 10, child: ShopBadge('-${p.promoPercent}%', bg: kShopRed, fg: Colors.white)),
              ]))),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text(p.name, style: const TextStyle(color: kShopText, fontSize: 16, fontWeight: FontWeight.w900))),
              if (p.isOfficial) ShopBadge(l.t('official'), bg: kShopGreen.withOpacity(0.10), fg: kShopGreen),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              Text(l.cat(p.category), style: const TextStyle(color: kShopFaint, fontSize: 10.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text(p.outOfStock ? l.t('out_of_stock') : (p.lowStock ? l.t('low_stock', args: {'n': '${p.stock}'}) : l.t('in_stock')),
                style: TextStyle(color: p.outOfStock ? kShopRed : (p.lowStock ? kShopOrange : kShopGreen), fontSize: 10.5, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Text(shopPrice(p.price), style: const TextStyle(color: kShopGreen, fontSize: 22, fontWeight: FontWeight.w900)),
              if (p.hasPromo) ...[const SizedBox(width: 8), Text(shopPrice(p.compareAtPrice!), style: const TextStyle(color: kShopFaint, fontSize: 13, decoration: TextDecoration.lineThrough))],
            ]),
            if (p.sizes.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(l.t('size'), style: const TextStyle(color: kShopText, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final s in p.sizes)
                  InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() { _size = s; _sizeError = false; }),
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: _size == s ? kShopGreen : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _size == s ? kShopGreen : kShopGreen.withOpacity(0.25))),
                      child: Text(s, style: TextStyle(color: _size == s ? Colors.white : kShopText, fontSize: 11.5, fontWeight: FontWeight.w800)))),
              ]),
              if (_sizeError) ...[const SizedBox(height: 6), Text(l.t('select_size'), style: const TextStyle(color: kShopRed, fontSize: 10.5, fontWeight: FontWeight.w700))],
            ],
            const SizedBox(height: 14),
            Row(children: [
              Text(l.t('qty'), style: const TextStyle(color: kShopText, fontSize: 12, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove_circle_outline_rounded, size: 24), color: kShopGreen),
              Text('$_qty', style: const TextStyle(color: kShopText, fontSize: 20, fontWeight: FontWeight.w900)),
              IconButton(onPressed: _qty < p.stock ? () => setState(() => _qty++) : null, icon: const Icon(Icons.add_circle_outline_rounded, size: 24), color: kShopGreen),
            ]),
            if (p.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(l.t('description'), style: const TextStyle(color: kShopGreen, fontSize: 12.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(p.description, style: const TextStyle(color: kShopMuted, fontSize: 11.5, height: 1.5)),
            ],
          ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: SizedBox(width: double.infinity, height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kShopGreen, foregroundColor: Colors.white, disabledBackgroundColor: kShopFaint.withOpacity(0.4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: p.outOfStock ? null : () {
                if (p.sizes.isNotEmpty && _size == null) { setState(() => _sizeError = true); return; }
                final messenger = ScaffoldMessenger.of(context);
                final nav = Navigator.of(context);
                HapticFeedback.mediumImpact();
                ref.read(afconShopProvider.notifier).add(ShopCartLine(product: p, qty: _qty, size: _size));
                nav.pop();
                messenger.showSnackBar(SnackBar(content: Text(l.t('added')), behavior: SnackBarBehavior.floating, backgroundColor: kShopGreenDeep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
              },
              child: Text('${l.t('add_to_cart')} · ${shopPrice(p.price * _qty)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            )),
        )),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛒 PANIER + CHECKOUT + SUCCÈS (sheet)
// ═══════════════════════════════════════════════════════════════════════════

class _CartBar extends StatelessWidget {
  final ShopL l; final int count; final double subtotal; final VoidCallback onTap;
  const _CartBar({required this.l, required this.count, required this.subtotal, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: kShopGreen, borderRadius: BorderRadius.circular(24),
        child: InkWell(borderRadius: BorderRadius.circular(24), onTap: onTap,
          child: Container(
            height: 54, padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: kShopGreen.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 8))]),
            child: Row(children: [
              const Icon(Icons.shopping_cart_rounded, color: kShopYellow, size: 20), const SizedBox(width: 8),
              Text(l.t('items_count', args: {'n': '$count'}), style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${l.t('see_cart')} · ${shopPrice(subtotal)}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
              Icon(l.isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: kShopYellow, size: 18),
            ]),
          )),
      );
}

class _CartSheet extends ConsumerStatefulWidget {
  const _CartSheet();
  @override
  ConsumerState<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends ConsumerState<_CartSheet> {
  final _name = TextEditingController(); final _phone = TextEditingController();
  final _address = TextEditingController(); final _note = TextEditingController(); final _otherCity = TextEditingController();
  String _city = 'Nairobi'; String _mode = 'pickup';
  bool _sending = false; String? _error; Map<String, dynamic>? _done;

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _address.dispose(); _note.dispose(); _otherCity.dispose(); super.dispose(); }

  Future<void> _submit(ShopL l) async {
    final city = _city == 'other' ? _otherCity.text.trim() : _city;
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || city.isEmpty) { setState(() => _error = l.t('field_required')); return; }
    setState(() { _sending = true; _error = null; });
    try {
      final res = await ref.read(afconShopProvider.notifier).placeOrder(
        name: _name.text.trim(), phone: _phone.text.trim(), city: city, mode: _mode,
        address: _mode == 'delivery' ? _address.text.trim() : null,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      HapticFeedback.mediumImpact();
      if (mounted) setState(() { _done = res; _sending = false; });
    } catch (e) {
      final msg = '$e';
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = msg.contains('AUTH_REQUIRED') ? l.t('login_required')
            : msg.contains('OUT_OF_STOCK') ? l.t('stock_error') : msg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ShopL.of(context);
    final state = ref.watch(afconShopProvider);
    final fee = _mode == 'delivery' ? kShopDeliveryFee : 0.0;
    final total = state.cartSubtotal + fee;

    // ✅ Succès
    if (_done != null) {
      return ShopSheetShell(heightFactor: 0.55,
        child: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
          child: Column(children: [
            const ShopSheetHandle(), const SizedBox(height: 14),
            Container(width: 72, height: 72, decoration: BoxDecoration(color: kShopGreen.withOpacity(0.12), shape: BoxShape.circle, border: Border.all(color: kShopGreen.withOpacity(0.3), width: 2)), child: const Icon(Icons.check_rounded, color: kShopGreen, size: 40)),
            const SizedBox(height: 14),
            Text(l.t('order_success'), style: const TextStyle(color: kShopText, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(l.t('order_success_sub', args: {'mode': l.t(_mode == 'delivery' ? 'delivery' : 'pickup')}), textAlign: TextAlign.center, style: const TextStyle(color: kShopMuted, fontSize: 11, height: 1.45)),
            const SizedBox(height: 14),
            Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9), decoration: BoxDecoration(color: kShopYellow, borderRadius: BorderRadius.circular(16)),
              child: Text('${l.t('order_ref')} : ${_done!['reference']}', style: const TextStyle(color: kShopGreenDeep, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.5))),
            const Spacer(),
            SizedBox(width: double.infinity, height: 50, child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kShopGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.t('continue_shopping'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)))),
          ]),
        )));
    }

    if (state.cart.isEmpty && !_sending) {
      return ShopSheetShell(heightFactor: 0.45, child: Column(children: [const ShopSheetHandle(), ShopEmpty(icon: Icons.shopping_cart_outlined, title: l.t('empty_cart'), subtitle: l.t('empty_cart_sub'))]));
    }
    if (state.cart.isEmpty && _sending) {
      return const ShopSheetShell(heightFactor: 0.45, child: Center(child: CircularProgressIndicator(color: kShopGreen)));
    }

    return ShopSheetShell(heightFactor: 0.9,
      child: Column(children: [
        const ShopSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(18, 2, 12, 8),
          child: Row(children: [
            const Icon(Icons.shopping_cart_rounded, color: kShopGreen, size: 20), const SizedBox(width: 8),
            Text(l.t('my_cart'), style: const TextStyle(color: kShopText, fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(width: 8),
            ShopBadge(l.t('items_count', args: {'n': '${state.cartCount}'}), bg: kShopGreen.withOpacity(0.10), fg: kShopGreen),
            const Spacer(),
            TextButton(onPressed: () => ref.read(afconShopProvider.notifier).clearCart(), child: Text(l.t('clear_cart'), style: const TextStyle(color: kShopRed, fontSize: 11, fontWeight: FontWeight.w800))),
          ])),
        const Divider(height: 1, color: kShopLine),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 12), children: [
          for (final line in state.cart)
            Padding(padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 54, height: 54, child: _ProductImage(p: line.product, memWidth: 160))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(line.product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopText, fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('${shopPrice(line.product.price)}${line.size != null ? ' · ${l.t('size')} ${line.size}' : ''}', style: const TextStyle(color: kShopFaint, fontSize: 10)),
                  const SizedBox(height: 4),
                  Row(children: [
                    _QtyBtn(icon: Icons.remove_rounded, onTap: () => ref.read(afconShopProvider.notifier).setQty(line.key, line.qty - 1)),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('${line.qty}', style: const TextStyle(color: kShopText, fontSize: 13, fontWeight: FontWeight.w900))),
                    _QtyBtn(icon: Icons.add_rounded, onTap: () => ref.read(afconShopProvider.notifier).setQty(line.key, line.qty + 1)),
                  ]),
                ])),
                Text(shopPrice(line.total), style: const TextStyle(color: kShopGreen, fontSize: 12.5, fontWeight: FontWeight.w900)),
              ])),
          const Divider(height: 20, color: kShopLine),
          Row(children: [
            Expanded(child: _ModeTile(selected: _mode == 'pickup', icon: Icons.storefront_rounded, title: l.t('pickup'), sub: l.t('free'), onTap: () => setState(() => _mode = 'pickup'))),
            const SizedBox(width: 8),
            Expanded(child: _ModeTile(selected: _mode == 'delivery', icon: Icons.local_shipping_rounded, title: l.t('delivery'), sub: shopPrice(kShopDeliveryFee), onTap: () => setState(() => _mode = 'delivery'))),
          ]),
          const SizedBox(height: 14),
          TextField(controller: _name, decoration: shopInput(l.t('full_name'), icon: Icons.person_outline_rounded), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 10),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: shopInput(l.t('phone'), icon: Icons.phone_outlined), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _city, decoration: shopInput(l.t('city'), icon: Icons.location_city_rounded),
            dropdownColor: Colors.white, style: const TextStyle(fontSize: 12.5, color: kShopText),
            items: [
              for (final c in const ['Nairobi', 'Dar es Salaam', 'Kampala']) DropdownMenuItem(value: c, child: Text(c)),
              DropdownMenuItem(value: 'other', child: Text(l.t('other_city'))),
            ],
            onChanged: (v) => setState(() => _city = v ?? 'Nairobi'),
          ),
          if (_city == 'other') ...[const SizedBox(height: 10), TextField(controller: _otherCity, decoration: shopInput(l.t('city')), style: const TextStyle(fontSize: 12.5, color: kShopText))],
          if (_mode == 'delivery') ...[const SizedBox(height: 10), TextField(controller: _address, decoration: shopInput(l.t('address'), icon: Icons.home_outlined), style: const TextStyle(fontSize: 12.5, color: kShopText))],
          const SizedBox(height: 10),
          TextField(controller: _note, decoration: shopInput(l.t('note'), icon: Icons.sticky_note_2_outlined), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 14),
          ShopGlass(blur: 0, radius: 14, tint: Colors.white.withOpacity(0.75),
            child: Column(children: [
              _SummaryRow(label: l.t('subtotal'), value: shopPrice(state.cartSubtotal)),
              const SizedBox(height: 5),
              _SummaryRow(label: l.t('delivery_fee'), value: fee == 0 ? l.t('free') : shopPrice(fee), valueColor: fee == 0 ? kShopGreen : kShopText),
              const Divider(height: 16, color: kShopLine),
              _SummaryRow(label: l.t('total'), value: shopPrice(total), bold: true),
            ])),
          if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: const TextStyle(color: kShopRed, fontSize: 11, fontWeight: FontWeight.w700))],
        ])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: SizedBox(width: double.infinity, height: 50, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kShopGreen, disabledBackgroundColor: kShopGreen.withOpacity(0.4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: _sending ? null : () => _submit(l),
            child: _sending
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : Text('${l.t('checkout')} · ${shopPrice(total)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
          )),
        )),
      ]),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon; final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(11), onTap: onTap,
        child: Container(width: 22, height: 22, decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: Border.all(color: kShopGreen.withOpacity(0.35))), child: Icon(icon, size: 14, color: kShopGreen)),
      );
}

class _ModeTile extends StatelessWidget {
  final bool selected; final IconData icon; final String title, sub; final VoidCallback onTap;
  const _ModeTile({required this.selected, required this.icon, required this.title, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14), onTap: onTap,
        child: AnimatedContainer(duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(color: selected ? kShopGreen.withOpacity(0.08) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? kShopGreen : kShopGreen.withOpacity(0.2), width: selected ? 1.5 : 1)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: selected ? kShopGreen : kShopFaint, size: 18),
            const SizedBox(height: 5),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: selected ? kShopText : kShopMuted, fontSize: 10.5, fontWeight: FontWeight.w800)),
            Text(sub, style: TextStyle(color: selected ? kShopGreen : kShopFaint, fontSize: 10, fontWeight: FontWeight.w900)),
          ])),
      );
}

class _SummaryRow extends StatelessWidget {
  final String label, value; final bool bold; final Color valueColor;
  const _SummaryRow({required this.label, required this.value, this.bold = false, this.valueColor = kShopText});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: TextStyle(color: bold ? kShopText : kShopMuted, fontSize: bold ? 13 : 11.5, fontWeight: bold ? FontWeight.w900 : FontWeight.w600))),
        Text(value, style: TextStyle(color: bold ? kShopGreen : valueColor, fontSize: bold ? 15 : 11.5, fontWeight: bold ? FontWeight.w900 : FontWeight.w700)),
      ]);
}
