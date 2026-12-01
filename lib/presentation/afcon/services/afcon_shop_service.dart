// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/afcon_shop_service.dart
// 🛍️ ACCÈS SUPABASE — produits, commandes, upload (pattern AfconHeroController)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/afcon_shop_models.dart';
import '../widgets/afcon_shop_kit.dart' show kShopBucket;

class AfconShopService {
  SupabaseClient get _db => Supabase.instance.client;
  static const _products = 'afcon_shop_products';
  static const _orders = 'afcon_shop_orders';

  /// Admin strict : role (ou account_type) == 'admin' (même règle que le hero).
  Future<bool> isAdmin() async {
    final user = _db.auth.currentUser;
    if (user == null) return false;
    try {
      final data = await _db.from('profiles').select('role, account_type').eq('id', user.id).maybeSingle().timeout(const Duration(seconds: 15));
      if (data == null) return false;
      final role = (data['role'] ?? data['account_type'] ?? '').toString().toLowerCase().trim();
      return role == 'admin';
    } catch (e) {
      debugPrint('[AfconShop] ⚠️ admin check failed: $e');
      return false;
    }
  }

  /// La RLS filtre déjà : public → actifs uniquement, admin → tout.
  Future<List<AfconShopProduct>> fetchProducts() async {
    final rows = await _db.from(_products).select().order('created_at', ascending: false).timeout(const Duration(seconds: 20));
    return rows.map((r) => AfconShopProduct.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  Future<void> saveProduct(AfconShopProduct p) async {
    final map = p.toMap();
    if (p.id.isEmpty) {
      map.remove('id');
      await _db.from(_products).insert(map).timeout(const Duration(seconds: 20));
    } else {
      await _db.from(_products).update(map).eq('id', p.id).timeout(const Duration(seconds: 20));
    }
  }

  Future<void> deleteProduct(String id) async {
    await _db.from(_products).delete().eq('id', id).timeout(const Duration(seconds: 20));
  }

  Future<String> uploadImage(Uint8List bytes, String ext) async {
    final e = ext.toLowerCase();
    final contentType = e == 'png' ? 'image/png' : e == 'webp' ? 'image/webp' : 'image/jpeg';
    final path = 'shop_${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.$e';
    await _db.storage.from(kShopBucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType)).timeout(const Duration(seconds: 60));
    return _db.storage.from(kShopBucket).getPublicUrl(path);
  }

  Future<List<AfconShopOrder>> fetchOrders() async {
    final rows = await _db.from(_orders).select().order('created_at', ascending: false).limit(200).timeout(const Duration(seconds: 20));
    return rows.map((r) => AfconShopOrder.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  Future<void> updateOrderStatus(String id, String status) async {
    await _db.from(_orders).update({'status': status}).eq('id', id).timeout(const Duration(seconds: 20));
  }

  /// RPC atomique : stock vérifié + décrémenté côté serveur.
  Future<Map<String, dynamic>> placeOrder({
    required List<ShopCartLine> lines, required String name, required String phone,
    required String city, required String mode, String? address, String? note,
  }) async {
    final res = await _db.rpc('afcon_shop_place_order', params: {
      'p_items': [for (final l in lines) {'product_id': l.product.id, 'qty': l.qty, if (l.size != null) 'size': l.size}],
      'p_name': name, 'p_phone': phone, 'p_city': city, 'p_mode': mode,
      'p_address': address, 'p_note': note,
    }).timeout(const Duration(seconds: 30));
    return Map<String, dynamic>.from(res as Map);
  }
}
