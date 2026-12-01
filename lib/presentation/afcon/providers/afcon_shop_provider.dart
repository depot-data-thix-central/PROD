// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/afcon_shop_provider.dart
// 🛍️ STATE RIVERPOD — catalogue + panier + admin + commandes
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/afcon_shop_models.dart';
import '../services/afcon_shop_service.dart';

final afconShopServiceProvider = Provider<AfconShopService>((ref) => AfconShopService());

class AfconShopState {
  final bool loading; final String? error;
  final List<AfconShopProduct> products;
  final String category, query;
  final List<ShopCartLine> cart;
  final bool isAdmin;
  final List<AfconShopOrder> orders; final bool ordersLoading;

  const AfconShopState({
    this.loading = false, this.error, this.products = const [],
    this.category = 'all', this.query = '', this.cart = const [],
    this.isAdmin = false, this.orders = const [], this.ordersLoading = false,
  });

  static const _unset = Object();
  AfconShopState copyWith({
    bool? loading, Object? error = _unset, List<AfconShopProduct>? products,
    String? category, String? query, List<ShopCartLine>? cart, bool? isAdmin,
    List<AfconShopOrder>? orders, bool? ordersLoading,
  }) => AfconShopState(
        loading: loading ?? this.loading,
        error: identical(error, _unset) ? this.error : error as String?,
        products: products ?? this.products, category: category ?? this.category,
        query: query ?? this.query, cart: cart ?? this.cart, isAdmin: isAdmin ?? this.isAdmin,
        orders: orders ?? this.orders, ordersLoading: ordersLoading ?? this.ordersLoading,
      );

  List<AfconShopProduct> get storefront => products.where((p) => p.isActive).toList();
  List<AfconShopProduct> get visible {
    var list = storefront;
    if (category != 'all') list = list.where((p) => p.category == category).toList();
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) list = list.where((p) => p.name.toLowerCase().contains(q)).toList();
    return list;
  }
  List<AfconShopProduct> get featured => storefront.where((p) => p.isFeatured && !p.outOfStock).toList();
  int get cartCount => cart.fold(0, (s, l) => s + l.qty);
  double get cartSubtotal => cart.fold(0.0, (s, l) => s + l.total);
  int get lowStockCount => products.where((p) => p.isActive && p.lowStock).length;
}

class AfconShopNotifier extends Notifier<AfconShopState> {
  bool _booted = false;
  AfconShopService get _svc => ref.read(afconShopServiceProvider);

  @override
  AfconShopState build() => const AfconShopState();

  Future<void> ensureLoaded() async {
    if (_booted) return;
    _booted = true;
    await Future.wait([refresh(), checkAdmin()]);
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final p = await _svc.fetchProducts();
      state = state.copyWith(products: p, loading: false);
      _syncCart();
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  void _syncCart() {
    final byId = {for (final p in state.products) p.id: p};
    final next = <ShopCartLine>[];
    for (final l in state.cart) {
      final p = byId[l.product.id];
      if (p == null || !p.isActive || p.outOfStock) continue;
      next.add(l.copyWith(product: p, qty: clampQty(l.qty, p.stock)));
    }
    state = state.copyWith(cart: next);
  }

  Future<void> checkAdmin() async {
    final a = await _svc.isAdmin();
    if (a != state.isAdmin) state = state.copyWith(isAdmin: a);
  }

  void setCategory(String c) => state = state.copyWith(category: c);
  void setQuery(String q) => state = state.copyWith(query: q);

  void add(ShopCartLine line) {
    final cart = [...state.cart];
    final i = cart.indexWhere((l) => l.key == line.key);
    if (i >= 0) {
      cart[i] = cart[i].copyWith(qty: clampQty(cart[i].qty + line.qty, cart[i].product.stock));
    } else {
      cart.add(line.copyWith(qty: clampQty(line.qty, line.product.stock)));
    }
    state = state.copyWith(cart: cart);
  }

  void setQty(String key, int qty) {
    final cart = [...state.cart];
    final i = cart.indexWhere((l) => l.key == key);
    if (i < 0) return;
    if (qty <= 0) { cart.removeAt(i); } else { cart[i] = cart[i].copyWith(qty: clampQty(qty, cart[i].product.stock)); }
    state = state.copyWith(cart: cart);
  }

  void clearCart() => state = state.copyWith(cart: const []);

  Future<Map<String, dynamic>> placeOrder({required String name, required String phone, required String city, required String mode, String? address, String? note}) async {
    final res = await _svc.placeOrder(lines: state.cart, name: name, phone: phone, city: city, mode: mode, address: address, note: note);
    clearCart();
    await refresh();
    return res;
  }

  Future<void> loadOrders() async {
    state = state.copyWith(ordersLoading: true);
    try {
      final o = await _svc.fetchOrders();
      state = state.copyWith(orders: o, ordersLoading: false);
    } catch (_) {
      state = state.copyWith(ordersLoading: false);
    }
  }

  Future<void> setOrderStatus(String id, String status) async {
    await _svc.updateOrderStatus(id, status);
    state = state.copyWith(orders: [for (final o in state.orders) o.id == id ? o.copyWith(status: status) : o]);
  }

  Future<void> saveProduct(AfconShopProduct p) async { await _svc.saveProduct(p); await refresh(); }
  Future<void> deleteProduct(String id) async { await _svc.deleteProduct(id); await refresh(); }
  Future<String> uploadImage(Uint8List bytes, String ext) => _svc.uploadImage(bytes, ext);
}

final afconShopProvider = NotifierProvider<AfconShopNotifier, AfconShopState>(AfconShopNotifier.new);
