// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/afcon_shop_kit.dart
// 🛍️ KIT AFCON SHOP — Charte EXACTE de afcon_home_page.dart + 5 langues
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

// ─── Charte officielle CAN 2027 (copie de la home) ───
const kShopGreen = Color(0xFF006B3F);
const kShopGreenDeep = Color(0xFF0B4D33);
const kShopLime = Color(0xFF1FCF4A);
const kShopYellow = Color(0xFFFFD500);
const kShopRed = Color(0xFFE5322D);
const kShopOrange = Color(0xFFFF8F1F);
const kShopCyan = Color(0xFF19B9E8);
const kShopText = Color(0xFF0B3B2B);
const kShopMuted = Color(0xFF4A6A5C);
const kShopFaint = Color(0xFF8AA196);
const kShopGlassFill = Color(0xB8FFFFFF);
const kShopGlassBorder = Color(0xE6FFFFFF);
const kShopLine = Color(0x1F006B3F);

const kShopBucket = 'afcon-shop';
const kShopDeliveryFee = 3.0; // 💡 garder synchro avec le SQL (v_fee)
const kShopCategories = <String>['jerseys', 'accessories', 'goodies', 'collector'];
const kShopSizes = <String>['S', 'M', 'L', 'XL', 'XXL'];

String shopPrice(num v) {
  final d = v.toDouble();
  return d == d.roundToDouble() ? '\$${d.toStringAsFixed(0)}' : '\$${d.toStringAsFixed(2)}';
}

IconData shopCategoryIcon(String c) => switch (c) {
      'jerseys' => Icons.checkroom_rounded,
      'accessories' => Icons.watch_rounded,
      'goodies' => Icons.toys_rounded,
      'collector' => Icons.workspace_premium_rounded,
      _ => Icons.grid_view_rounded,
    };

Color shopStatusColor(String s) => switch (s) {
      'pending' => kShopOrange,
      'confirmed' => kShopCyan,
      'shipped' => kShopGreen,
      'delivered' => kShopGreenDeep,
      'cancelled' => kShopRed,
      _ => kShopFaint,
    };

InputDecoration shopInput(String hint, {IconData? icon}) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: kShopFaint, fontSize: 12),
      prefixIcon: icon == null ? null : Icon(icon, color: kShopGreen, size: 18),
      filled: true, fillColor: Colors.white.withOpacity(0.85),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: kShopGreen.withOpacity(0.22))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kShopGreen, width: 1.4)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 5 LANGUES (même mécanique que _L de la home · fallback EN)
// ═══════════════════════════════════════════════════════════════════════════

class ShopL {
  final String code; final String localeTag;
  const ShopL._(this.code, this.localeTag);

  factory ShopL.of(BuildContext context) {
    final loc = Localizations.localeOf(context);
    const supported = {'en', 'fr', 'sw', 'pt', 'ar'};
    final code = supported.contains(loc.languageCode) ? loc.languageCode : 'en';
    return ShopL._(code, loc.toString());
  }

  bool get isRtl => code == 'ar';
  String t(String key, {Map<String, String> args = const {}}) {
    var v = _s[code]?[key] ?? _s['en']![key] ?? key;
    args.forEach((k, val) { v = v.replaceAll('{$k}', val); });
    return v;
  }
  String cat(String c) => t('cat_$c');
  String status(String s) => t('st_$s');
  String date(String pattern, DateTime d) {
    try { return DateFormat(pattern, localeTag).format(d); } catch (_) {
      try { return DateFormat(pattern, code).format(d); } catch (_) { return DateFormat(pattern).format(d); }
    }
  }
}

const Map<String, Map<String, String>> _s = {
  'en': {
    'shop_sub': "Official store · AFCON 2027", 'search_hint': "Search a jersey, cap…", 'retry': "Retry", 'cancel': "Cancel", 'save': "Save", 'delete': "Delete",
    'official': "OFFICIAL", 'official_caf': "OFFICIAL · CAF", 'badge_new': "New",
    'hero_title': "Wear the colours of Africa", 'hero_sub': "Official jerseys, caps & goodies · AFCON 2027", 'hero_cta': "See jerseys",
    'featured': "Featured", 'featured_sub': "PAMOJA selection", 'catalog': "Catalog", 'catalog_sub': "{n} items",
    'cat_all': "All", 'cat_jerseys': "Jerseys", 'cat_accessories': "Accessories", 'cat_goodies': "Goodies", 'cat_collector': "Collector",
    'out_of_stock': "Sold out", 'low_stock': "Only {n} left", 'in_stock': "In stock", 'stock_label': "Stock {n}",
    'size': "Size", 'select_size': "Please select a size", 'qty': "Quantity", 'add_to_cart': "Add to cart", 'added': "Added to cart ✓",
    'empty_shop': "Store being prepared", 'empty_shop_sub': "Official items are coming soon.", 'no_results': "No item found", 'description': "Description",
    'my_cart': "My cart", 'empty_cart': "Your cart is empty", 'empty_cart_sub': "Add items to place an order.", 'clear_cart': "Clear",
    'items_count': "{n} item(s)", 'see_cart': "View cart", 'subtotal': "Subtotal", 'delivery_fee': "Delivery fee", 'free': "Free",
    'pickup': "Fan Zone pickup", 'delivery': "Delivery", 'total': "Total", 'checkout': "Place order",
    'full_name': "Full name", 'phone': "Phone", 'city': "City", 'other_city': "Other city", 'address': "Delivery address", 'note': "Note (optional)",
    'order_success': "Order confirmed!", 'order_success_sub': "Keep this reference. Our team will contact you for {mode}.", 'order_ref': "Reference",
    'continue_shopping': "Continue shopping", 'login_required': "Please sign in to order.", 'stock_error': "Not enough stock. Cart refreshed.", 'field_required': "Required: name, phone, city.",
    'admin_space': "Admin space", 'admin_sub': "AFCON Shop · Management", 'products': "Products", 'orders': "Orders",
    'revenue': "Revenue", 'pending_count': "Pending", 'low_stock_count': "Low stock",
    'add_product': "Add product", 'edit_product': "Edit product", 'new_product': "New product", 'product_name': "Item name",
    'price': "Price (USD)", 'compare_price': "Compare-at price (optional)", 'stock': "Stock", 'sizes': "Sizes", 'one_size': "One size",
    'images': "Photos", 'images_hint': "JPG / PNG / WebP · 20 MB max", 'active': "Visible in store", 'featured_flag': "Feature on home", 'official_flag': "Official product",
    'delete_confirm': "Delete “{name}”?", 'delete_confirm_sub': "This action is permanent.",
    'empty_orders': "No orders yet", 'empty_orders_sub': "Orders will appear here.", 'change_status': "Change status",
    'st_pending': "Pending", 'st_confirmed': "Confirmed", 'st_shipped': "Shipped", 'st_delivered': "Delivered", 'st_cancelled': "Cancelled",
    'saved': "Saved ✓", 'name_required': "Name required", 'price_invalid': "Invalid price", 'admin_only': "Admin access required",
  },
  'fr': {
    'shop_sub': "Boutique officielle · CAN 2027", 'search_hint': "Rechercher un maillot, une casquette…", 'retry': "Réessayer", 'cancel': "Annuler", 'save': "Enregistrer", 'delete': "Supprimer",
    'official': "OFFICIEL", 'official_caf': "OFFICIEL · CAF", 'badge_new': "Nouveau",
    'hero_title': "Portez les couleurs de l'Afrique", 'hero_sub': "Maillots, casquettes & goodies officiels · CAN 2027", 'hero_cta': "Voir les maillots",
    'featured': "En vedette", 'featured_sub': "Sélection PAMOJA", 'catalog': "Catalogue", 'catalog_sub': "{n} articles",
    'cat_all': "Tous", 'cat_jerseys': "Maillots", 'cat_accessories': "Accessoires", 'cat_goodies': "Goodies", 'cat_collector': "Collector",
    'out_of_stock': "Rupture", 'low_stock': "Plus que {n} en stock", 'in_stock': "En stock", 'stock_label': "Stock {n}",
    'size': "Taille", 'select_size': "Choisissez une taille", 'qty': "Quantité", 'add_to_cart': "Ajouter au panier", 'added': "Ajouté au panier ✓",
    'empty_shop': "Boutique en préparation", 'empty_shop_sub': "Les articles officiels arrivent bientôt.", 'no_results': "Aucun article trouvé", 'description': "Description",
    'my_cart': "Mon panier", 'empty_cart': "Votre panier est vide", 'empty_cart_sub': "Ajoutez des articles pour commander.", 'clear_cart': "Vider",
    'items_count': "{n} article(s)", 'see_cart': "Voir le panier", 'subtotal': "Sous-total", 'delivery_fee': "Frais de livraison", 'free': "Gratuit",
    'pickup': "Retrait Fan Zone", 'delivery': "Livraison", 'total': "Total", 'checkout': "Commander",
    'full_name': "Nom complet", 'phone': "Téléphone", 'city': "Ville", 'other_city': "Autre ville", 'address': "Adresse de livraison", 'note': "Note (optionnel)",
    'order_success': "Commande confirmée !", 'order_success_sub': "Conservez cette référence. Notre équipe vous contacte pour : {mode}.", 'order_ref': "Référence",
    'continue_shopping': "Continuer mes achats", 'login_required': "Connectez-vous pour commander.", 'stock_error': "Stock insuffisant. Panier actualisé.", 'field_required': "Champs requis : nom, téléphone, ville.",
    'admin_space': "Espace Admin", 'admin_sub': "AFCON Shop · Gestion", 'products': "Produits", 'orders': "Commandes",
    'revenue': "Ventes", 'pending_count': "En attente", 'low_stock_count': "Stock bas",
    'add_product': "Ajouter un produit", 'edit_product': "Modifier le produit", 'new_product': "Nouveau produit", 'product_name': "Nom de l'article",
    'price': "Prix (USD)", 'compare_price': "Prix barré (option)", 'stock': "Stock", 'sizes': "Tailles", 'one_size': "Unique",
    'images': "Photos", 'images_hint': "JPG / PNG / WebP · 20 Mo max", 'active': "Visible en boutique", 'featured_flag': "Mettre en vedette", 'official_flag': "Produit officiel",
    'delete_confirm': "Supprimer « {name} » ?", 'delete_confirm_sub': "Cette action est définitive.",
    'empty_orders': "Aucune commande", 'empty_orders_sub': "Les commandes apparaîtront ici.", 'change_status': "Changer le statut",
    'st_pending': "En attente", 'st_confirmed': "Confirmée", 'st_shipped': "Expédiée", 'st_delivered': "Livrée", 'st_cancelled': "Annulée",
    'saved': "Enregistré ✓", 'name_required': "Nom requis", 'price_invalid': "Prix invalide", 'admin_only': "Accès admin requis",
  },
  'sw': {
    'shop_sub': "Duka rasmi · AFCON 2027", 'search_hint': "Tafuta jezi, kofia…", 'cancel': "Ghairi", 'official': "RASMI", 'official_caf': "RASMI · CAF", 'badge_new': "Mpya",
    'hero_title': "Vaa rangi za Afrika", 'hero_sub': "Jezi, kofia & zawadi rasmi · AFCON 2027", 'hero_cta': "Tazama jezi",
    'featured': "Maarufu", 'catalog': "Bidhaa", 'catalog_sub': "Bidhaa {n}", 'cat_all': "Zote", 'cat_jerseys': "Jezi", 'cat_accessories': "Vifaa", 'cat_goodies': "Zawadi", 'cat_collector': "Adimu",
    'out_of_stock': "Imeisha", 'low_stock': "Zimebaki {n}", 'in_stock': "Zipo", 'size': "Ukubwa", 'select_size': "Chagua ukubwa", 'qty': "Idadi",
    'add_to_cart': "Weka kwenye kikapu", 'added': "Imewekwa ✓", 'my_cart': "Kikapu changu", 'empty_cart': "Kikapu ni tupu", 'subtotal': "Jumla ndogo",
    'delivery_fee': "Usafirishaji", 'free': "Bure", 'pickup': "Kuchukua Fan Zone", 'delivery': "Usafirishaji", 'total': "Jumla", 'checkout': "Agiza",
    'full_name': "Jina kamili", 'phone': "Simu", 'city': "Jiji", 'address': "Anwani", 'order_success': "Agizo limethibitishwa!", 'continue_shopping': "Endelea kununua",
    'see_cart': "Tazama kikapu", 'items_count': "Bidhaa {n}", 'no_results': "Hakuna bidhaa", 'description': "Maelezo",
  },
  'pt': {
    'shop_sub': "Loja oficial · CAN 2027", 'search_hint': "Procurar camisola, boné…", 'cancel': "Cancelar", 'official': "OFICIAL", 'official_caf': "OFICIAL · CAF", 'badge_new': "Novo",
    'hero_title': "Vista as cores de África", 'hero_sub': "Camisolas, bonés & brindes oficiais · CAN 2027", 'hero_cta': "Ver camisolas",
    'featured': "Destaques", 'catalog': "Catálogo", 'catalog_sub': "{n} artigos", 'cat_all': "Todos", 'cat_jerseys': "Camisolas", 'cat_accessories': "Acessórios", 'cat_goodies': "Brindes", 'cat_collector': "Colecionador",
    'out_of_stock': "Esgotado", 'low_stock': "Só {n} restantes", 'in_stock': "Disponível", 'size': "Tamanho", 'select_size': "Escolha um tamanho", 'qty': "Quantidade",
    'add_to_cart': "Adicionar ao carrinho", 'added': "Adicionado ✓", 'my_cart': "O meu carrinho", 'empty_cart': "Carrinho vazio", 'subtotal': "Subtotal",
    'delivery_fee': "Entrega", 'free': "Grátis", 'pickup': "Levantamento Fan Zone", 'delivery': "Entrega", 'total': "Total", 'checkout': "Encomendar",
    'full_name': "Nome completo", 'phone': "Telefone", 'city': "Cidade", 'address': "Morada", 'order_success': "Encomenda confirmada!", 'continue_shopping': "Continuar a comprar",
    'see_cart': "Ver carrinho", 'items_count': "{n} artigo(s)", 'no_results': "Nenhum artigo", 'description': "Descrição",
  },
  'ar': {
    'shop_sub': "المتجر الرسمي · كأس إفريقيا 2027", 'search_hint': "ابحث عن قميص، قبعة…", 'cancel': "إلغاء", 'official': "رسمي", 'official_caf': "رسمي · CAF", 'badge_new': "جديد",
    'hero_title': "ارتدِ ألوان إفريقيا", 'hero_sub': "قمصان وقبعات وهدايا رسمية · 2027", 'hero_cta': "عرض القمصان",
    'featured': "مميز", 'catalog': "المنتجات", 'catalog_sub': "{n} منتج", 'cat_all': "الكل", 'cat_jerseys': "قمصان", 'cat_accessories': "إكسسوارات", 'cat_goodies': "هدايا", 'cat_collector': "نادر",
    'out_of_stock': "نفد", 'low_stock': "بقي {n} فقط", 'in_stock': "متوفر", 'size': "المقاس", 'select_size': "اختر المقاس", 'qty': "الكمية",
    'add_to_cart': "أضف إلى السلة", 'added': "تمت الإضافة ✓", 'my_cart': "سلتي", 'empty_cart': "السلة فارغة", 'subtotal': "المجموع الفرعي",
    'delivery_fee': "التوصيل", 'free': "مجاني", 'pickup': "استلام من Fan Zone", 'delivery': "توصيل", 'total': "المجموع", 'checkout': "اطلب",
    'full_name': "الاسم الكامل", 'phone': "الهاتف", 'city': "المدينة", 'address': "العنوان", 'order_success': "تم تأكيد الطلب!", 'continue_shopping': "متابعة التسوق",
    'see_cart': "عرض السلة", 'items_count': "{n} منتج", 'no_results': "لا توجد منتجات", 'description': "الوصف",
  },
};

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 WIDGETS PARTAGÉS (copies fidèles de la home)
// ═══════════════════════════════════════════════════════════════════════════

class ShopGlass extends StatelessWidget {
  final Widget child; final EdgeInsetsGeometry padding; final double radius, blur; final Color tint, border; final Gradient? gradient;
  const ShopGlass({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 22, this.blur = 18, this.tint = kShopGlassFill, this.border = kShopGlassBorder, this.gradient});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(color: gradient == null ? tint : null, gradient: gradient, borderRadius: r, border: Border.all(color: border, width: 1.2)),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: [BoxShadow(color: kShopGreen.withOpacity(0.07), blurRadius: 24, offset: const Offset(0, 8))]),
      child: blur <= 0 ? ClipRRect(borderRadius: r, child: panel) : ClipRRect(borderRadius: r, child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: panel)),
    );
  }
}

class ShopSheetShell extends StatelessWidget {
  final Widget child; final double? heightFactor;
  const ShopSheetShell({super.key, required this.child, this.heightFactor});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: heightFactor != null ? h * heightFactor! : null,
            decoration: const BoxDecoration(color: Color(0xF2FFFFFF), borderRadius: BorderRadius.vertical(top: Radius.circular(26)), border: Border(top: BorderSide(color: kShopLine))),
            child: child,
          ),
        ),
      ),
    );
  }
}

class ShopSheetHandle extends StatelessWidget {
  const ShopSheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(margin: const EdgeInsets.symmetric(vertical: 10), width: 38, height: 4, decoration: BoxDecoration(color: kShopGreen.withOpacity(0.25), borderRadius: BorderRadius.circular(2))),
      );
}

class ShopSectionHeader extends StatelessWidget {
  final String title; final String subtitle;
  const ShopSectionHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 4, height: 30, decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kShopGreen, kShopYellow, kShopRed]), borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: kShopText, fontSize: 15, fontWeight: FontWeight.w900)),
            Text(subtitle, style: const TextStyle(color: kShopFaint, fontSize: 10)),
          ])),
        ],
      );
}

class ShopBadge extends StatelessWidget {
  final String text; final Color bg, fg;
  const ShopBadge(this.text, {super.key, this.bg = kShopYellow, this.fg = kShopGreenDeep});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.4)),
      );
}

class ShopStat extends StatelessWidget {
  final String value; final String label; final Color color;
  const ShopStat({super.key, required this.value, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsetsDirectional.only(end: 6), padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.22))),
          child: Column(children: [
            FittedBox(child: Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w900))),
            Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kShopMuted, fontSize: 9)),
          ]),
        ),
      );
}

class ShopEmpty extends StatelessWidget {
  final IconData icon; final String title; final String subtitle;
  const ShopEmpty({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        child: Column(children: [
          Container(width: 64, height: 64, decoration: BoxDecoration(color: kShopGreen.withOpacity(0.08), shape: BoxShape.circle), child: Icon(icon, color: kShopGreen, size: 30)),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kShopText, fontSize: 13.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: kShopFaint, fontSize: 11, height: 1.4)),
        ]),
      );
}

// ─── Fond tri-nations (copie du _PageBackground de la home) ───
class ShopPageBackground extends StatelessWidget {
  const ShopPageBackground({super.key});
  @override
  Widget build(BuildContext context) => const IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _ShopTriNationPainter(), size: Size.infinite)));
}

class _ShopTriNationPainter extends CustomPainter {
  const _ShopTriNationPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width; final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.45), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kShopGreen.withOpacity(0.08), Colors.white.withOpacity(0)]).createShader(Rect.fromLTWH(0, 0, w, h * 0.45)));
    canvas.save(); canvas.translate(w * 0.92, h * 0.12); canvas.rotate(-0.45);
    final shield = Rect.fromCenter(center: Offset.zero, width: w * 0.66, height: h * 0.20);
    canvas.drawOval(shield, Paint()..color = kShopRed.withOpacity(0.11));
    canvas.drawOval(shield.deflate(w * 0.045), Paint()..color = kShopGreen.withOpacity(0.10));
    canvas.drawOval(shield.deflate(w * 0.11), Paint()..color = Colors.white.withOpacity(0.55));
    canvas.restore();
    canvas.save(); canvas.translate(-w * 0.15, h * 0.46); canvas.rotate(-0.38);
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 1.4, h * 0.045), Paint()..color = kShopLime.withOpacity(0.11));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.045, w * 1.4, h * 0.010), Paint()..color = kShopYellow.withOpacity(0.20));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.055, w * 1.4, h * 0.045), Paint()..color = kShopCyan.withOpacity(0.11));
    canvas.restore();
    canvas.save(); canvas.translate(-w * 0.05, h * 0.80); canvas.rotate(0.09);
    final colors = <Color>[kShopYellow.withOpacity(0.16), kShopRed.withOpacity(0.11), kShopGreen.withOpacity(0.09), kShopYellow.withOpacity(0.12)];
    for (var i = 0; i < colors.length; i++) { canvas.drawRect(Rect.fromLTWH(0, i * h * 0.026, w * 1.2, h * 0.026), Paint()..color = colors[i]); }
    canvas.restore();
    final c = Offset(w * 0.86, h * 0.90);
    canvas.drawCircle(c, w * 0.17, Paint()..color = kShopYellow.withOpacity(0.10));
    canvas.drawCircle(c, w * 0.17, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = kShopRed.withOpacity(0.12));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
