// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/models/afcon_shop_models.dart
// 🛍️ MODÈLES AFCON SHOP — sans codegen (même style que afcon_models)
// ═══════════════════════════════════════════════════════════════════════════

const kShopStatuses = <String>['pending', 'confirmed', 'shipped', 'delivered', 'cancelled'];

double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
List<String> _ls(dynamic v) => (v as List?)?.map((e) => '$e').toList() ?? const [];
int clampQty(int v, int max) => v < 1 ? 1 : (v > max ? max : v);

class AfconShopProduct {
  final String id; final DateTime createdAt;
  final String name, description, category;
  final double price; final double? compareAtPrice;
  final List<String> images, sizes;
  final int stock; final bool isActive, isFeatured, isOfficial; final int salesCount;

  const AfconShopProduct({
    this.id = '', DateTime? createdAt, required this.name, this.description = '',
    this.category = 'accessories', required this.price, this.compareAtPrice,
    this.images = const [], this.sizes = const [], this.stock = 0,
    this.isActive = true, this.isFeatured = false, this.isOfficial = true, this.salesCount = 0,
  }) : createdAt = createdAt ?? const _Epoch().value;

  bool get isNew => DateTime.now().difference(createdAt).inDays < 14;
  bool get hasPromo => compareAtPrice != null && compareAtPrice! > price;
  int get promoPercent => hasPromo ? ((1 - price / compareAtPrice!) * 100).round() : 0;
  bool get outOfStock => stock <= 0;
  bool get lowStock => !outOfStock && stock <= 5;
  String get image => images.isNotEmpty ? images.first : '';

  factory AfconShopProduct.fromMap(Map<String, dynamic> m) => AfconShopProduct(
        id: '${m['id'] ?? ''}',
        createdAt: DateTime.tryParse('${m['created_at']}')?.toLocal() ?? DateTime.now(),
        name: '${m['name'] ?? ''}', description: '${m['description'] ?? ''}',
        category: '${m['category'] ?? 'accessories'}',
        price: _d(m['price']),
        compareAtPrice: m['compare_at_price'] == null ? null : _d(m['compare_at_price']),
        images: _ls(m['images']), sizes: _ls(m['sizes']), stock: _i(m['stock']),
        isActive: m['is_active'] != false, isFeatured: m['is_featured'] == true,
        isOfficial: m['is_official'] != false, salesCount: _i(m['sales_count']),
      );

  Map<String, dynamic> toMap() => {
        if (id.isNotEmpty) 'id': id,
        'name': name, 'description': description, 'category': category,
        'price': price, 'compare_at_price': compareAtPrice,
        'images': images, 'sizes': sizes, 'stock': stock,
        'is_active': isActive, 'is_featured': isFeatured, 'is_official': isOfficial,
      };

  AfconShopProduct copyWith({bool? isActive, bool? isFeatured, int? stock}) => AfconShopProduct(
        id: id, createdAt: createdAt, name: name, description: description, category: category,
        price: price, compareAtPrice: compareAtPrice, images: images, sizes: sizes,
        stock: stock ?? this.stock, isActive: isActive ?? this.isActive,
        isFeatured: isFeatured ?? this.isFeatured, isOfficial: isOfficial, salesCount: salesCount,
      );
}

class _Epoch { const _Epoch(); DateTime get value => DateTime(2027); }

class ShopCartLine {
  final AfconShopProduct product; final int qty; final String? size;
  const ShopCartLine({required this.product, this.qty = 1, this.size});
  String get key => '${product.id}|${size ?? ''}';
  double get total => product.price * qty;
  ShopCartLine copyWith({AfconShopProduct? product, int? qty, String? size}) =>
      ShopCartLine(product: product ?? this.product, qty: qty ?? this.qty, size: size ?? this.size);
}

class ShopOrderItem {
  final String productId, name, image; final double price; final int qty; final String? size;
  const ShopOrderItem({required this.productId, required this.name, this.image = '', required this.price, required this.qty, this.size});
  factory ShopOrderItem.fromMap(Map<String, dynamic> m) => ShopOrderItem(
        productId: '${m['product_id'] ?? ''}', name: '${m['name'] ?? ''}', image: '${m['image'] ?? ''}',
        price: _d(m['price']), qty: _i(m['qty']), size: m['size'] == null ? null : '${m['size']}',
      );
}

class AfconShopOrder {
  final String id, reference, customerName, customerPhone, city, deliveryMode, status;
  final String? address, note; final DateTime createdAt;
  final List<ShopOrderItem> items; final double subtotal, deliveryFee, total;

  const AfconShopOrder({
    required this.id, required this.createdAt, required this.reference,
    required this.customerName, required this.customerPhone, required this.city,
    this.deliveryMode = 'pickup', this.address, this.note,
    this.items = const [], this.subtotal = 0, this.deliveryFee = 0, this.total = 0, this.status = 'pending',
  });

  bool get isDelivery => deliveryMode == 'delivery';

  factory AfconShopOrder.fromMap(Map<String, dynamic> m) => AfconShopOrder(
        id: '${m['id'] ?? ''}',
        createdAt: DateTime.tryParse('${m['created_at']}')?.toLocal() ?? DateTime.now(),
        reference: '${m['reference'] ?? ''}', customerName: '${m['customer_name'] ?? ''}',
        customerPhone: '${m['customer_phone'] ?? ''}', city: '${m['city'] ?? ''}',
        deliveryMode: '${m['delivery_mode'] ?? 'pickup'}',
        address: m['address'] == null ? null : '${m['address']}',
        note: m['note'] == null ? null : '${m['note']}',
        items: ((m['items'] as List?) ?? const []).map((e) => ShopOrderItem.fromMap(Map<String, dynamic>.from(e as Map))).toList(),
        subtotal: _d(m['subtotal']), deliveryFee: _d(m['delivery_fee']), total: _d(m['total']),
        status: '${m['status'] ?? 'pending'}',
      );

  AfconShopOrder copyWith({String? status}) => AfconShopOrder(
        id: id, createdAt: createdAt, reference: reference, customerName: customerName,
        customerPhone: customerPhone, city: city, deliveryMode: deliveryMode, address: address,
        note: note, items: items, subtotal: subtotal, deliveryFee: deliveryFee, total: total,
        status: status ?? this.status,
      );
}
