// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/shop/shop_admin_page.dart
// 🔑 ESPACE ADMIN AFCON SHOP — produits + commandes (rôle admin requis)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/afcon_shop_models.dart';
import '../../providers/afcon_shop_provider.dart';
import '../../widgets/afcon_shop_kit.dart';

class ShopAdminPage extends ConsumerStatefulWidget {
  const ShopAdminPage({super.key});
  @override
  ConsumerState<ShopAdminPage> createState() => _ShopAdminPageState();
}

class _ShopAdminPageState extends ConsumerState<ShopAdminPage> {
  int _tab = 0; String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final n = ref.read(afconShopProvider.notifier);
      await n.ensureLoaded();
      await n.checkAdmin();
      await n.loadOrders();
    });
  }

  void _snack(String msg, {bool ok = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating, backgroundColor: ok ? kShopGreenDeep : kShopRed, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
  }

  void _openForm({AfconShopProduct? product}) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _ProductFormSheet(product: product));
  }

  Future<void> _confirmDelete(AfconShopProduct p, ShopL l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.t('delete_confirm', args: {'name': p.name}), style: const TextStyle(color: kShopText, fontSize: 14, fontWeight: FontWeight.w900)),
        content: Text(l.t('delete_confirm_sub'), style: const TextStyle(color: kShopMuted, fontSize: 11.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.t('cancel'), style: const TextStyle(color: kShopMuted, fontWeight: FontWeight.w700))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: kShopRed, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () => Navigator.pop(context, true), child: Text(l.t('delete'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (ok == true) {
      try { await ref.read(afconShopProvider.notifier).deleteProduct(p.id); _snack(l.t('saved')); }
      catch (e) { _snack('$e', ok: false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ShopL.of(context);
    final state = ref.watch(afconShopProvider);
    final n = ref.read(afconShopProvider.notifier);

    if (!state.isAdmin) {
      return Scaffold(backgroundColor: Colors.white, appBar: AppBar(backgroundColor: Colors.white, elevation: 0), body: ShopEmpty(icon: Icons.lock_outline_rounded, title: l.t('admin_only'), subtitle: l.t('admin_sub')));
    }

    final validOrders = state.orders.where((o) => o.status != 'cancelled').toList();
    final revenue = validOrders.fold(0.0, (s, o) => s + o.total);
    final pending = state.orders.where((o) => o.status == 'pending').length;
    final orders = _statusFilter == 'all' ? state.orders : state.orders.where((o) => o.status == _statusFilter).toList();

    return Directionality(
      textDirection: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: _tab == 0
            ? FloatingActionButton.extended(
                backgroundColor: kShopGreen, foregroundColor: Colors.white, elevation: 4,
                onPressed: () => _openForm(), icon: const Icon(Icons.add_rounded),
                label: Text(l.t('add_product'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)))
            : null,
        body: Stack(children: [
          const Positioned.fill(child: ShopPageBackground()),
          CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 60,
              backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false, titleSpacing: 6,
              flexibleSpace: ClipRect(child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.74), border: const Border(bottom: BorderSide(color: kShopLine)))))),
              leading: IconButton(icon: const Icon(Icons.arrow_back_rounded, color: kShopText, size: 22), onPressed: () => Navigator.of(context).maybePop()),
              title: Row(children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: kShopYellow), child: const Icon(Icons.admin_panel_settings_rounded, color: kShopGreenDeep, size: 20)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(l.t('admin_space'), style: const TextStyle(color: kShopText, fontWeight: FontWeight.w900, fontSize: 15)),
                  Text(l.t('admin_sub'), style: const TextStyle(color: kShopGreen, fontWeight: FontWeight.w700, fontSize: 9)),
                ])),
              ]),
              actions: [
                IconButton(icon: const Icon(Icons.refresh_rounded, color: kShopText, size: 22), onPressed: () { n.refresh(); n.loadOrders(); }),
                const SizedBox(width: 8),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    ShopStat(value: shopPrice(revenue), label: l.t('revenue'), color: kShopGreen),
                    ShopStat(value: '${state.orders.length}', label: l.t('orders'), color: kShopCyan),
                    ShopStat(value: '$pending', label: l.t('pending_count'), color: kShopOrange),
                    ShopStat(value: '${state.lowStockCount}', label: l.t('low_stock_count'), color: kShopRed),
                  ]),
                  const SizedBox(height: 14),
                  Container(padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(22), border: Border.all(color: kShopGreen.withOpacity(0.2))),
                    child: Row(children: [
                      _TabPill(label: l.t('products'), icon: Icons.inventory_2_rounded, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                      _TabPill(label: l.t('orders'), icon: Icons.receipt_long_rounded, selected: _tab == 1, onTap: () { setState(() => _tab = 1); n.loadOrders(); }),
                    ])),
                  const SizedBox(height: 14),
                  if (_tab == 0) ...[
                    ShopSectionHeader(title: l.t('products'), subtitle: l.t('catalog_sub', args: {'n': '${state.products.length}'})),
                    const SizedBox(height: 10),
                    if (state.loading && state.products.isEmpty)
                      const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: kShopGreen)))
                    else if (state.products.isEmpty)
                      ShopGlass(child: ShopEmpty(icon: Icons.inventory_2_outlined, title: l.t('empty_shop'), subtitle: l.t('empty_shop_sub')))
                    else
                      for (final p in state.products) _AdminProductTile(product: p, l: l,
                        onEdit: () => _openForm(product: p),
                        onDelete: () => _confirmDelete(p, l),
                        onToggle: (v) async { try { await n.saveProduct(p.copyWith(isActive: v)); } catch (e) { _snack('$e', ok: false); } }),
                  ] else ...[
                    _StatusChips(l: l, selected: _statusFilter, onTap: (s) => setState(() => _statusFilter = s)),
                    const SizedBox(height: 12),
                    if (state.ordersLoading && state.orders.isEmpty)
                      const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: kShopGreen)))
                    else if (orders.isEmpty)
                      ShopGlass(child: ShopEmpty(icon: Icons.receipt_long_outlined, title: l.t('empty_orders'), subtitle: l.t('empty_orders_sub')))
                    else
                      for (final o in orders) _OrderCard(order: o, l: l, onStatus: (s) async { try { await n.setOrderStatus(o.id, s); _snack(l.t('saved')); } catch (e) { _snack('$e', ok: false); } }),
                  ],
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label; final IconData icon; final bool selected; final VoidCallback onTap;
  const _TabPill({required this.label, required this.icon, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(child: InkWell(
        borderRadius: BorderRadius.circular(18), onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: AnimatedContainer(duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(color: selected ? kShopGreen : Colors.transparent, borderRadius: BorderRadius.circular(18)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 15, color: selected ? Colors.white : kShopMuted), const SizedBox(width: 6),
            Text(label, style: TextStyle(color: selected ? Colors.white : kShopMuted, fontSize: 11.5, fontWeight: FontWeight.w800)),
          ])),
      ));
}

class _StatusChips extends StatelessWidget {
  final ShopL l; final String selected; final ValueChanged<String> onTap;
  const _StatusChips({required this.l, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final all = ['all', ...kShopStatuses];
    return SizedBox(height: 32, child: ListView.separated(
      scrollDirection: Axis.horizontal, itemCount: all.length,
      separatorBuilder: (_, __) => const SizedBox(width: 6),
      itemBuilder: (_, i) {
        final s = all[i]; final sel = s == selected;
        final color = s == 'all' ? kShopGreen : shopStatusColor(s);
        return InkWell(borderRadius: BorderRadius.circular(16), onTap: () => onTap(s),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(color: sel ? color : Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(sel ? 1 : 0.3))),
            child: Text(s == 'all' ? l.t('cat_all') : l.status(s), style: TextStyle(color: sel ? Colors.white : kShopText, fontSize: 10, fontWeight: FontWeight.w800))));
      },
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 TUILE PRODUIT (admin)
// ═══════════════════════════════════════════════════════════════════════════

class _AdminProductTile extends StatelessWidget {
  final AfconShopProduct product; final ShopL l;
  final VoidCallback onEdit, onDelete; final ValueChanged<bool> onToggle;
  const _AdminProductTile({required this.product, required this.l, required this.onEdit, required this.onDelete, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final p = product;
    final stockColor = p.outOfStock ? kShopRed : (p.lowStock ? kShopOrange : kShopGreen);
    return Padding(padding: const EdgeInsets.only(bottom: 8),
      child: ShopGlass(blur: 0, radius: 16, padding: const EdgeInsets.all(10),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 46, height: 46,
              child: p.image.isEmpty
                  ? Container(color: kShopGreen.withOpacity(0.06), child: Icon(shopCategoryIcon(p.category), color: kShopGreen.withOpacity(0.4), size: 22))
                  : CachedNetworkImage(imageUrl: p.image, fit: BoxFit.cover, memCacheWidth: 140))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopText, fontSize: 12.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Row(children: [
              Text(shopPrice(p.price), style: const TextStyle(color: kShopGreen, fontSize: 11, fontWeight: FontWeight.w900)),
              const SizedBox(width: 7),
              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: stockColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(l.t('stock_label', args: {'n': '${p.stock}'}), style: TextStyle(color: stockColor, fontSize: 8.5, fontWeight: FontWeight.w900))),
              if (p.isFeatured) ...[const SizedBox(width: 5), const Icon(Icons.star_rounded, color: kShopYellow, size: 13)],
            ]),
          ])),
          Switch.adaptive(value: p.isActive, activeColor: kShopGreen, onChanged: onToggle),
          IconButton(constraints: const BoxConstraints.tightFor(width: 32, height: 32), padding: EdgeInsets.zero, icon: const Icon(Icons.edit_rounded, color: kShopGreen, size: 18), onPressed: onEdit),
          IconButton(constraints: const BoxConstraints.tightFor(width: 32, height: 32), padding: EdgeInsets.zero, icon: const Icon(Icons.delete_outline_rounded, color: kShopRed, size: 18), onPressed: onDelete),
        ]),
      ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧾 CARTE COMMANDE (admin)
// ═══════════════════════════════════════════════════════════════════════════

class _OrderCard extends StatelessWidget {
  final AfconShopOrder order; final ShopL l; final ValueChanged<String> onStatus;
  const _OrderCard({required this.order, required this.l, required this.onStatus});

  @override
  Widget build(BuildContext context) {
    final o = order; final c = shopStatusColor(o.status);
    return Padding(padding: const EdgeInsets.only(bottom: 10),
      child: ShopGlass(blur: 0, radius: 18, padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(o.reference, style: const TextStyle(color: kShopText, fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: 0.4))),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(10), border: Border.all(color: c.withOpacity(0.3))),
              child: Text(l.status(o.status), style: TextStyle(color: c, fontSize: 9, fontWeight: FontWeight.w900))),
          ]),
          const SizedBox(height: 3),
          Text('${l.date('d MMM · HH:mm', o.createdAt)} · ${o.customerName} · ${o.customerPhone}', style: const TextStyle(color: kShopMuted, fontSize: 10)),
          const SizedBox(height: 2),
          Text('${o.city} · ${l.t(o.isDelivery ? 'delivery' : 'pickup')}${o.address != null && o.address!.isNotEmpty ? ' · ${o.address}' : ''}', style: const TextStyle(color: kShopFaint, fontSize: 9.5)),
          const Divider(height: 16, color: kShopLine),
          for (final it in o.items)
            Padding(padding: const EdgeInsets.only(bottom: 3),
              child: Row(children: [
                Text('${it.qty}×', style: const TextStyle(color: kShopGreen, fontSize: 10.5, fontWeight: FontWeight.w900)),
                const SizedBox(width: 6),
                Expanded(child: Text('${it.name}${it.size != null ? ' (${it.size})' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopText, fontSize: 10.5, fontWeight: FontWeight.w600))),
                Text(shopPrice(it.price * it.qty), style: const TextStyle(color: kShopMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ])),
          if (o.note != null && o.note!.isNotEmpty) ...[const SizedBox(height: 3), Text('📝 ${o.note}', style: const TextStyle(color: kShopFaint, fontSize: 9.5))],
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('${l.t('total')} ${shopPrice(o.total)}', style: const TextStyle(color: kShopGreen, fontSize: 13, fontWeight: FontWeight.w900))),
            PopupMenuButton<String>(
              onSelected: onStatus, color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              itemBuilder: (_) => [
                for (final s in kShopStatuses.where((s) => s != o.status))
                  PopupMenuItem(value: s, height: 38, child: Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: shopStatusColor(s), shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(l.status(s), style: const TextStyle(color: kShopText, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ])),
              ],
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: kShopGreen.withOpacity(0.3))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(l.t('change_status'), style: const TextStyle(color: kShopGreen, fontSize: 10, fontWeight: FontWeight.w800)),
                  const Icon(Icons.arrow_drop_down_rounded, color: kShopGreen, size: 16),
                ])),
            ),
          ]),
        ]),
      ));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 FORMULAIRE PRODUIT (création / édition) — upload façon hero admin
// ═══════════════════════════════════════════════════════════════════════════

class _ProductFormSheet extends ConsumerStatefulWidget {
  final AfconShopProduct? product;
  const _ProductFormSheet({this.product});
  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _price = TextEditingController(text: widget.product != null ? '${widget.product!.price}' : '');
  late final _compare = TextEditingController(text: widget.product?.compareAtPrice != null ? '${widget.product!.compareAtPrice}' : '');
  late final _stock = TextEditingController(text: '${widget.product?.stock ?? 0}');
  late final _desc = TextEditingController(text: widget.product?.description ?? '');
  late String _category = widget.product?.category ?? 'accessories';
  late List<String> _images = [...?widget.product?.images];
  late Set<String> _sizes = {...?widget.product?.sizes};
  late bool _active = widget.product?.isActive ?? true;
  late bool _featured = widget.product?.isFeatured ?? false;
  late bool _official = widget.product?.isOfficial ?? true;
  bool _saving = false, _uploading = false; String? _error;

  @override
  void dispose() { _name.dispose(); _price.dispose(); _compare.dispose(); _stock.dispose(); _desc.dispose(); super.dispose(); }

  Future<void> _pickImages() async {
    if (_uploading || _images.length >= 5) return;
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'], allowMultiple: true, withData: true);
      if (result == null || result.files.isEmpty) return;
      setState(() { _uploading = true; _error = null; });
      final room = 5 - _images.length;
      for (final f in result.files.take(room)) {
        final ext = (f.extension ?? '').toLowerCase();
        final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
        if (bytes == null || bytes.length > 20 * 1024 * 1024) continue;
        try {
          final url = await ref.read(afconShopProvider.notifier).uploadImage(bytes, ext);
          if (mounted) setState(() => _images = [..._images, url]);
        } catch (e) {
          if (mounted) setState(() => _error = '${f.name} : $e');
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save(ShopL l) async {
    if (_saving) return;
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    final compare = _compare.text.trim().isEmpty ? null : double.tryParse(_compare.text.trim().replaceAll(',', '.'));
    final stock = int.tryParse(_stock.text.trim()) ?? 0;
    if (name.isEmpty) { setState(() => _error = l.t('name_required')); return; }
    if (price == null || price <= 0) { setState(() => _error = l.t('price_invalid')); return; }
    setState(() { _saving = true; _error = null; });
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await ref.read(afconShopProvider.notifier).saveProduct(AfconShopProduct(
        id: widget.product?.id ?? '', createdAt: widget.product?.createdAt,
        name: name, description: _desc.text.trim(), category: _category,
        price: price, compareAtPrice: compare, images: _images,
        sizes: [for (final s in kShopSizes) if (_sizes.contains(s)) s],
        stock: stock < 0 ? 0 : stock, isActive: _active, isFeatured: _featured, isOfficial: _official,
        salesCount: widget.product?.salesCount ?? 0,
      ));
      HapticFeedback.mediumImpact();
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.t('saved')), behavior: SnackBarBehavior.floating, backgroundColor: kShopGreenDeep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
    } catch (e) {
      if (mounted) setState(() { _saving = false; _error = '$e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ShopL.of(context);
    final editing = widget.product != null;
    return ShopSheetShell(heightFactor: 0.92,
      child: Column(children: [
        const ShopSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(18, 2, 10, 8),
          child: Row(children: [
            const Icon(Icons.inventory_2_rounded, color: kShopGreen, size: 20), const SizedBox(width: 8),
            Expanded(child: Text(editing ? l.t('edit_product') : l.t('new_product'), style: const TextStyle(color: kShopText, fontSize: 15, fontWeight: FontWeight.w900))),
            IconButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, color: kShopMuted)),
          ])),
        const Divider(height: 1, color: kShopLine),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 12), children: [
          Text('${l.t('images')} (${_images.length}/5)', style: const TextStyle(color: kShopText, fontSize: 12.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(l.t('images_hint'), style: const TextStyle(color: kShopFaint, fontSize: 10)),
          const SizedBox(height: 8),
          SizedBox(height: 84, child: ListView(scrollDirection: Axis.horizontal, children: [
            GestureDetector(onTap: _pickImages,
              child: Container(width: 112, height: 84, margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(color: kShopGreen.withOpacity(0.07), borderRadius: BorderRadius.circular(16), border: Border.all(color: kShopGreen.withOpacity(0.35), width: 1.4)),
                alignment: Alignment.center,
                child: _uploading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: kShopGreen))
                    : const Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_photo_alternate_rounded, color: kShopGreen, size: 26), SizedBox(height: 4), Text('+', style: TextStyle(color: kShopGreen, fontSize: 11, fontWeight: FontWeight.w800))]))),
            for (final url in _images)
              Container(width: 112, height: 84, margin: const EdgeInsets.only(right: 10),
                child: Stack(fit: StackFit.expand, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, memCacheWidth: 360)),
                  Positioned(top: 5, right: 5, child: GestureDetector(onTap: () => setState(() => _images = _images.where((u) => u != url).toList()),
                    child: Container(width: 24, height: 24, decoration: BoxDecoration(color: kShopGreenDeep.withOpacity(0.85), shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 15, color: Colors.white)))),
                ])),
          ])),
          const SizedBox(height: 14),
          TextField(controller: _name, decoration: shopInput(l.t('product_name')), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 12),
          Text(l.t('catalog'), style: const TextStyle(color: kShopMuted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in kShopCategories)
              InkWell(borderRadius: BorderRadius.circular(14), onTap: () => setState(() => _category = c),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(color: _category == c ? kShopGreen : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _category == c ? kShopGreen : kShopGreen.withOpacity(0.25))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(shopCategoryIcon(c), size: 13, color: _category == c ? Colors.white : kShopGreen), const SizedBox(width: 5),
                    Text(l.cat(c), style: TextStyle(color: _category == c ? Colors.white : kShopText, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ]))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: shopInput(l.t('price')), style: const TextStyle(fontSize: 12.5, color: kShopText))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _compare, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: shopInput(l.t('compare_price')), style: const TextStyle(fontSize: 12.5, color: kShopText))),
          ]),
          const SizedBox(height: 10),
          TextField(controller: _stock, keyboardType: TextInputType.number, decoration: shopInput(l.t('stock'), icon: Icons.numbers_rounded), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 12),
          Text(l.t('sizes'), style: const TextStyle(color: kShopMuted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() => _sizes = {}),
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: _sizes.isEmpty ? kShopGreen : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _sizes.isEmpty ? kShopGreen : kShopGreen.withOpacity(0.25))),
                child: Text(l.t('one_size'), style: TextStyle(color: _sizes.isEmpty ? Colors.white : kShopText, fontSize: 10.5, fontWeight: FontWeight.w800)))),
            for (final s in kShopSizes)
              InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() => _sizes.contains(s) ? _sizes.remove(s) : _sizes.add(s)),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: _sizes.contains(s) ? kShopGreen : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _sizes.contains(s) ? kShopGreen : kShopGreen.withOpacity(0.25))),
                  child: Text(s, style: TextStyle(color: _sizes.contains(s) ? Colors.white : kShopText, fontSize: 10.5, fontWeight: FontWeight.w800)))),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _desc, maxLines: 3, decoration: shopInput(l.t('description')), style: const TextStyle(fontSize: 12.5, color: kShopText)),
          const SizedBox(height: 8),
          _SwitchRow(label: l.t('active'), value: _active, onChanged: (v) => setState(() => _active = v)),
          _SwitchRow(label: l.t('featured_flag'), value: _featured, onChanged: (v) => setState(() => _featured = v)),
          _SwitchRow(label: l.t('official_flag'), value: _official, onChanged: (v) => setState(() => _official = v)),
          if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: const TextStyle(color: kShopRed, fontSize: 11, fontWeight: FontWeight.w700))],
        ])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: SizedBox(width: double.infinity, height: 50, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kShopGreen, disabledBackgroundColor: kShopGreen.withOpacity(0.4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: (_saving || _uploading) ? null : () => _save(l),
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : Text(l.t('save'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
          )),
        )),
      ]),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label; final bool value; final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: kShopText, fontSize: 12, fontWeight: FontWeight.w700))),
        Switch.adaptive(value: value, activeColor: kShopGreen, onChanged: onChanged),
      ]);
}
