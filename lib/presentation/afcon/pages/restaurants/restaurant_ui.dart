// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_ui.dart
// Textes FR/EN · catalogues (cuisines, équipements, catégories de plats) · helpers
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../hotels/hotel_ui.dart';

class RCuisine {
  final String key, emoji, en, fr;
  final Color color;
  const RCuisine(this.key, this.emoji, this.en, this.fr, this.color);
}

const List<RCuisine> kRCuisines = [
  RCuisine('local', '🍲', 'Local flavours', 'Saveurs locales', HC.green),
  RCuisine('grill', '🍖', 'Grills & BBQ', 'Grillades', HC.red),
  RCuisine('seafood', '🦐', 'Seafood', 'Fruits de mer', HC.cyan),
  RCuisine('street', '🌯', 'Street food', 'Street food', HC.orange),
  RCuisine('veg', '🥗', 'Vegetarian', 'Végétarien', HC.lime),
  RCuisine('pizza', '🍕', 'Pizza & pasta', 'Pizza & pâtes', HC.red),
  RCuisine('fast', '🍔', 'Fast food', 'Fast-food', HC.orange),
  RCuisine('cafe', '☕', 'Café & desserts', 'Café & desserts', HC.greenDeep),
  RCuisine('fine', '🍽️', 'Fine dining', 'Gastronomique', HC.green),
];

RCuisine? rCuisine(String key) {
  for (final c in kRCuisines) {
    if (c.key == key) return c;
  }
  return null;
}

const List<HAmenity> kRFeatures = [
  HAmenity('tv', Icons.tv_rounded, 'Match screens', 'Écrans de match'),
  HAmenity('terrace', Icons.deck_rounded, 'Terrace', 'Terrasse'),
  HAmenity('wifi', Icons.wifi_rounded, 'Free Wi-Fi', 'Wi-Fi gratuit'),
  HAmenity('parking', Icons.local_parking_rounded, 'Parking', 'Parking'),
  HAmenity('delivery', Icons.delivery_dining_rounded, 'Delivery', 'Livraison'),
  HAmenity('takeaway', Icons.takeout_dining_rounded, 'Takeaway', 'À emporter'),
  HAmenity('halal', Icons.verified_rounded, 'Halal', 'Halal'),
  HAmenity('family', Icons.family_restroom_rounded, 'Family friendly', 'Familial'),
  HAmenity('music', Icons.music_note_rounded, 'Live music', 'Musique live'),
  HAmenity('ac', Icons.ac_unit_rounded, 'Air conditioning', 'Climatisation'),
  HAmenity('bar', Icons.local_bar_rounded, 'Bar', 'Bar'),
  HAmenity('accessible', Icons.accessible_rounded, 'Accessible', 'Accessible PMR'),
  HAmenity('card', Icons.credit_card_rounded, 'Card payments', 'Paiement par carte'),
  HAmenity('mobile', Icons.phone_android_rounded, 'Mobile money', 'Mobile money'),
  HAmenity('reserve', Icons.event_seat_rounded, 'Table booking', 'Réservation de table'),
];

HAmenity? rFeature(String key) {
  for (final a in kRFeatures) {
    if (a.key == key) return a;
  }
  return null;
}

class RDishCat {
  final String key, emoji, en, fr;
  const RDishCat(this.key, this.emoji, this.en, this.fr);
}

const List<RDishCat> kRDishCats = [
  RDishCat('starter', '🥟', 'Starters', 'Entrées'),
  RDishCat('main', '🍛', 'Main dishes', 'Plats'),
  RDishCat('grill', '🍗', 'Grills', 'Grillades'),
  RDishCat('seafood', '🐟', 'Seafood', 'Poissons & mer'),
  RDishCat('soup', '🍲', 'Soups & stews', 'Soupes & ragoûts'),
  RDishCat('side', '🍚', 'Sides', 'Accompagnements'),
  RDishCat('snack', '🥙', 'Snacks', 'Snacks'),
  RDishCat('dessert', '🍰', 'Desserts', 'Desserts'),
  RDishCat('drink', '🥤', 'Drinks', 'Boissons'),
];

RDishCat? rDishCat(String key) {
  for (final c in kRDishCats) {
    if (c.key == key) return c;
  }
  return null;
}

// ─── Helpers partagés ───
InputDecoration rDec(String label, {IconData? icon}) => InputDecoration(
      labelText: label,
      labelStyle: hT(12, w: FontWeight.w600, c: HC.muted),
      prefixIcon: icon == null ? null : Icon(icon, color: HC.green, size: 19),
      filled: true,
      fillColor: HC.green.withOpacity(0.05),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );

Future<bool> rConfirm(BuildContext context, RL l) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(l.t('confirm_delete'), style: hT(13, w: FontWeight.w600)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.t('cancel'), style: hT(12, c: HC.muted))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.t('yes_delete'), style: hT(12, c: HC.red))),
      ],
    ),
  );
  return r == true;
}

Future<void> rCall(String phone) async {
  try {
    await launchUrl(Uri.parse('tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}'));
  } catch (_) {}
}

class RThumb extends StatelessWidget {
  final Widget image;
  final VoidCallback onRemove;
  final double size;
  const RThumb({super.key, required this.image, required this.onRemove, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: size, height: size, child: image)),
        PositionedDirectional(
          top: 3,
          end: 3,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: HC.red, shape: BoxShape.circle),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Traductions FR / EN ───
class RL {
  final String code;
  const RL._(this.code);
  factory RL.of(BuildContext c) => RL._(Localizations.localeOf(c).languageCode == 'fr' ? 'fr' : 'en');

  bool get fr => code == 'fr';

  String t(String k, {Map<String, String> a = const {}}) {
    var v = _s[code]?[k] ?? _s['en']![k] ?? k;
    a.forEach((x, y) {
      v = v.replaceAll('{$x}', y);
    });
    return v;
  }

  String cuisine(RCuisine c) => fr ? c.fr : c.en;
  String feat(HAmenity a) => fr ? a.fr : a.en;
  String cat(RDishCat c) => fr ? c.fr : c.en;
  String country(String c) => t('country_$c');

  String date(DateTime d, {String pattern = 'd MMM yyyy'}) {
    try {
      return DateFormat(pattern, code).format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }
}

const Map<String, Map<String, String>> _s = {
  'en': {
    'r_title': 'Food & Restaurants', 'r_sub': 'AFCON 2027', 'hero_title': 'Taste the festival',
    'hero_sub': 'Local dishes, daily specials & the best tables in Kenya, Tanzania & Uganda',
    'hero_badge': 'AFCON 2027 · Food guide', 'search_hint': 'Restaurant, dish, city…', 'all': 'All',
    'filters': 'Filters', 'apply': 'Apply', 'reset': 'Reset', 'sort': 'Sort by', 'sort_recommended': 'Recommended',
    'sort_price_asc': 'Price ↑', 'sort_rating': 'Best rated', 'sort_distance': 'Closest to stadium',
    'price_level_max': 'Max price level: {p}', 'features': 'Features', 'any': 'Any',
    'tk1': 'Local flavours', 'tk2': 'Daily specials', 'tk3': 'Hot promos', 'tk4': 'Near the stadiums', 'tk5': 'Book a table',
    'cat_spot': 'On show', 'cat_spot_sub': 'Hand-picked by the AFCON team',
    'cat_pop': 'Most popular', 'cat_pop_sub': "Visitors' favourites",
    'cat_local': 'Local flavours', 'cat_local_sub': 'Taste the real East Africa',
    'cat_special': 'Specials', 'cat_special_sub': 'Chef specials & dishes of the day',
    'cat_promo': 'Promos', 'cat_promo_sub': 'Delicious dishes at a reduced price',
    'cat_cheap': 'Best prices', 'cat_cheap_sub': 'Eat well for less',
    'cat_near': 'Near the stadiums', 'cat_near_sub': 'A bite before the match',
    'none_yet': 'Nothing here yet.',
    'admin_hint': 'Admin: use the ★ (On show) and ❤ (Most popular) buttons on any restaurant or dish to fill these categories.',
    'flag_spot_on': 'Added to “On show”', 'flag_spot_off': 'Removed from “On show”',
    'flag_pop_on': 'Added to “Most popular”', 'flag_pop_off': 'Removed from “Most popular”',
    'tt_spot': 'On show (admin)', 'tt_pop': 'Most popular (admin)',
    'all_rest': 'All restaurants', 'results': '{n} restaurants', 'no_results': 'No restaurant found',
    'no_results_sub': 'Try changing your filters or search.', 'err_load': 'Unable to load restaurants',
    'retry': 'Retry', 'from': 'from', 'open_now': 'Open', 'closed': 'Closed',
    'tag_local': 'Local', 'tag_special': 'Special', 'tag_veg': 'Veg',
    'owner_cta_title': 'You run a restaurant?', 'owner_cta_sub': 'Add your restaurant, publish your menu, promote local dishes and receive table bookings.',
    'owner_cta_btn': 'Restaurateur space', 'my_bookings': 'My bookings', 'manager': 'Restaurateur space', 'back_top': 'Back to top',
    'menu': 'Menu', 'menu_empty': 'The menu is not published yet.', 'd_all': 'All', 'd_local_f': 'Local', 'd_special_f': 'Specials',
    'd_promo_f': 'Promos', 'about': 'About', 'features_title': 'Features', 'practical': 'Practical info',
    'hours': 'Opening hours', 'address': 'Address', 'near_stadium': 'Near', 'reserve': 'Reserve a table',
    'call': 'Call', 'whatsapp': 'WhatsApp', 'email': 'Email', 'map': 'Map', 'tips_title': 'Visitor tips',
    'tip1': 'Book early on match days: tables near stadiums fill up fast.',
    'tip2': 'Try the dishes tagged “Local” — they are the soul of the region.',
    'tip3': 'Ask about match-day specials and group menus.',
    'not_found': 'Restaurant not found', 'err_open': 'Unable to open', 'prep': '{n} min', 'origin': 'Origin: {o}',
    'promo_left': 'Ends in {n} d', 'promo_last': 'Last day', 'order_hint': 'Order directly at the restaurant.',
    'reviews': '{n} reviews', 'km_stadium': '{n} km from stadium',
    'book_title': 'Reserve a table', 'pick_date': 'Choose a date', 'time': 'Time', 'guests': 'Guests',
    'full_name': 'Full name', 'phone': 'Phone (with country code)', 'email_opt': 'Email (optional)',
    'notes_opt': 'Special requests (optional)', 'confirm_booking': 'Send reservation', 'book_sent': 'Request sent! The restaurant will confirm shortly.',
    'login_required': 'Please sign in to reserve.', 'fill_required': 'Please fill name, phone, date and time.',
    'pay_note': 'You pay at the restaurant. Your table is confirmed by the restaurant.', 'table_for': 'Table for {n}',
    'manager_title': 'Restaurateur space', 'tab_rest': 'My restaurants', 'tab_menu': 'Menu', 'tab_book': 'Bookings',
    'tab_admin': 'Moderation', 'create_rest': 'Add my restaurant', 'edit_rest': 'Edit restaurant',
    'no_rest': 'No restaurant yet.', 'pending_note': 'Under review by the AFCON team — visible to visitors once approved.',
    'view': 'View', 'edit': 'Edit', 'delete': 'Delete', 'confirm_delete': 'Delete this item permanently?',
    'cancel': 'Cancel', 'yes_delete': 'Delete', 'select_rest': 'Select a restaurant', 'new_dish': 'New dish',
    'edit_dish': 'Edit dish', 'no_dishes': 'No dish yet. Add your menu!', 'confirm': 'Confirm', 'decline': 'Decline',
    'no_bookings': 'No booking yet.', 'my_bookings_title': 'My table bookings', 'cancel_booking': 'Cancel',
    'login_manager': 'Please sign in to access the restaurateur space.',
    'stat_rest': 'Restaurants', 'stat_dishes': 'Dishes', 'stat_pending': 'Pending', 'summary_pending': '{n} pending',
    'f_name': 'Restaurant name', 'f_country': 'Country', 'f_city': 'City', 'f_address': 'Address', 'f_desc': 'Description',
    'f_cuisines': 'Cuisine types', 'f_level': 'Price level', 'f_currency': 'Currency', 'f_near': 'Nearest stadium',
    'f_distance': 'Distance to stadium (km)', 'f_phone': 'Phone', 'f_whatsapp': 'WhatsApp', 'f_email': 'Email',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_open': 'Opens at', 'f_close': 'Closes at', 'f_features': 'Features',
    'f_cover': 'Cover photo', 'f_gallery': 'Gallery photos', 'add_photo': 'Add photo', 'required': 'Required',
    'cover_required': 'A cover photo is required.', 'city_required': 'Select a city.', 'saved': 'Saved.',
    'sec_info': 'Information', 'sec_contact': 'Contact', 'sec_media': 'Photos', 'sec_options': 'Options',
    'd_name': 'Dish name', 'd_desc': 'Description', 'd_cat': 'Category', 'd_price': 'Price', 'd_discount': 'Discount: {n}%',
    'd_until': 'Promo valid until', 'd_clear': 'No end date', 'd_origin': 'Origin / region (e.g. Swahili coast)',
    'd_prep': 'Prep time (min)', 'd_is_local': 'Local dish 🇰🇪🇹🇿🇺🇬', 'd_is_special': 'Special of the day 🔥',
    'd_is_veg': 'Vegetarian 🌿', 'd_spicy': 'Spice level', 'd_photo': 'Dish photo', 'd_available': 'Available on the menu',
    'd_hint': 'Local dishes and specials are promoted on the food home page.',
    'approve': 'Approve', 'reject': 'Reject', 'feature': 'Featured', 'hero_admin': 'Hero banner photos',
    'hero_admin_sub': 'Admin only · recommended 16:9 (1600×900)', 'hero_add': 'Add photos',
    'hero_empty': 'No photo yet — default slides are shown.',
    'st_pending': 'Pending', 'st_approved': 'Approved', 'st_rejected': 'Rejected', 'st_confirmed': 'Confirmed', 'st_cancelled': 'Cancelled',
    'err_generic': 'Error: {e}', 'country_ke': 'Kenya', 'country_tz': 'Tanzania', 'country_ug': 'Uganda',
  },
  'fr': {
    'r_title': 'Gastronomie & Restaurants', 'r_sub': 'CAN 2027', 'hero_title': 'Savourez la fête',
    'hero_sub': 'Plats locaux, spéciaux du jour et meilleures tables au Kenya, en Tanzanie et en Ouganda',
    'hero_badge': 'CAN 2027 · Guide gourmand', 'search_hint': 'Restaurant, plat, ville…', 'all': 'Tous',
    'filters': 'Filtres', 'apply': 'Appliquer', 'reset': 'Réinitialiser', 'sort': 'Trier par', 'sort_recommended': 'Recommandés',
    'sort_price_asc': 'Prix ↑', 'sort_rating': 'Mieux notés', 'sort_distance': 'Plus proches du stade',
    'price_level_max': 'Niveau de prix max : {p}', 'features': 'Équipements', 'any': 'Tous',
    'tk1': 'Saveurs locales', 'tk2': 'Spéciaux du jour', 'tk3': 'Promos chaudes', 'tk4': 'Près des stades', 'tk5': 'Réservez une table',
    'cat_spot': "À l'affiche", 'cat_spot_sub': "Sélection de l'équipe CAN",
    'cat_pop': 'Les plus populaires', 'cat_pop_sub': 'Les préférés des visiteurs',
    'cat_local': 'Saveurs locales', 'cat_local_sub': "Le vrai goût de l'Afrique de l'Est",
    'cat_special': 'Plats spéciaux', 'cat_special_sub': 'Spécialités du chef et plats du jour',
    'cat_promo': 'Promos', 'cat_promo_sub': 'De bons plats à prix réduit',
    'cat_cheap': 'Petits prix', 'cat_cheap_sub': 'Bien manger pour moins cher',
    'cat_near': 'Près des stades', 'cat_near_sub': 'Une bouchée avant le match',
    'none_yet': 'Rien ici pour le moment.',
    'admin_hint': "Admin : utilisez les boutons ★ (À l'affiche) et ❤ (Plus populaires) sur chaque restaurant ou plat pour remplir ces catégories.",
    'flag_spot_on': "Ajouté à « À l'affiche »", 'flag_spot_off': "Retiré de « À l'affiche »",
    'flag_pop_on': 'Ajouté aux « Plus populaires »', 'flag_pop_off': 'Retiré des « Plus populaires »',
    'tt_spot': "À l'affiche (admin)", 'tt_pop': 'Plus populaires (admin)',
    'all_rest': 'Tous les restaurants', 'results': '{n} restaurants', 'no_results': 'Aucun restaurant trouvé',
    'no_results_sub': 'Modifiez vos filtres ou votre recherche.', 'err_load': 'Impossible de charger les restaurants',
    'retry': 'Réessayer', 'from': 'dès', 'open_now': 'Ouvert', 'closed': 'Fermé',
    'tag_local': 'Local', 'tag_special': 'Spécial', 'tag_veg': 'Végé',
    'owner_cta_title': 'Vous gérez un restaurant ?', 'owner_cta_sub': 'Ajoutez votre restaurant, publiez votre menu, mettez en avant vos plats locaux et recevez des réservations.',
    'owner_cta_btn': 'Espace restaurateur', 'my_bookings': 'Mes réservations', 'manager': 'Espace restaurateur', 'back_top': 'Haut de page',
    'menu': 'Menu', 'menu_empty': "Le menu n'est pas encore publié.", 'd_all': 'Tous', 'd_local_f': 'Locaux', 'd_special_f': 'Spéciaux',
    'd_promo_f': 'Promos', 'about': 'À propos', 'features_title': 'Équipements', 'practical': 'Infos pratiques',
    'hours': "Horaires d'ouverture", 'address': 'Adresse', 'near_stadium': 'Proche de', 'reserve': 'Réserver une table',
    'call': 'Appeler', 'whatsapp': 'WhatsApp', 'email': 'E-mail', 'map': 'Carte', 'tips_title': 'Conseils aux visiteurs',
    'tip1': 'Réservez tôt les jours de match : les tables près des stades partent vite.',
    'tip2': 'Essayez les plats étiquetés « Local » : ils font l\'âme de la région.',
    'tip3': 'Demandez les spéciaux de jour de match et les menus de groupe.',
    'not_found': 'Restaurant introuvable', 'err_open': "Impossible d'ouvrir", 'prep': '{n} min', 'origin': 'Origine : {o}',
    'promo_left': 'Fin dans {n} j', 'promo_last': 'Dernier jour', 'order_hint': 'Commandez directement au restaurant.',
    'reviews': '{n} avis', 'km_stadium': '{n} km du stade',
    'book_title': 'Réserver une table', 'pick_date': 'Choisir une date', 'time': 'Heure', 'guests': 'Couverts',
    'full_name': 'Nom complet', 'phone': 'Téléphone (avec indicatif)', 'email_opt': 'E-mail (facultatif)',
    'notes_opt': 'Demandes spéciales (facultatif)', 'confirm_booking': 'Envoyer la réservation', 'book_sent': 'Demande envoyée ! Le restaurant va confirmer rapidement.',
    'login_required': 'Connectez-vous pour réserver.', 'fill_required': 'Renseignez nom, téléphone, date et heure.',
    'pay_note': 'Vous payez au restaurant. La table est confirmée par le restaurant.', 'table_for': 'Table pour {n}',
    'manager_title': 'Espace restaurateur', 'tab_rest': 'Mes restaurants', 'tab_menu': 'Menu', 'tab_book': 'Réservations',
    'tab_admin': 'Modération', 'create_rest': 'Ajouter mon restaurant', 'edit_rest': 'Modifier le restaurant',
    'no_rest': 'Aucun restaurant pour le moment.', 'pending_note': "En cours de validation par l'équipe CAN — visible des visiteurs après approbation.",
    'view': 'Voir', 'edit': 'Modifier', 'delete': 'Supprimer', 'confirm_delete': 'Supprimer définitivement cet élément ?',
    'cancel': 'Annuler', 'yes_delete': 'Supprimer', 'select_rest': 'Choisir un restaurant', 'new_dish': 'Nouveau plat',
    'edit_dish': 'Modifier le plat', 'no_dishes': 'Aucun plat. Ajoutez votre menu !', 'confirm': 'Confirmer', 'decline': 'Refuser',
    'no_bookings': 'Aucune réservation pour le moment.', 'my_bookings_title': 'Mes réservations de table', 'cancel_booking': 'Annuler',
    'login_manager': "Connectez-vous pour accéder à l'espace restaurateur.",
    'stat_rest': 'Restaurants', 'stat_dishes': 'Plats', 'stat_pending': 'En attente', 'summary_pending': '{n} en attente',
    'f_name': 'Nom du restaurant', 'f_country': 'Pays', 'f_city': 'Ville', 'f_address': 'Adresse', 'f_desc': 'Description',
    'f_cuisines': 'Types de cuisine', 'f_level': 'Niveau de prix', 'f_currency': 'Devise', 'f_near': 'Stade le plus proche',
    'f_distance': 'Distance du stade (km)', 'f_phone': 'Téléphone', 'f_whatsapp': 'WhatsApp', 'f_email': 'E-mail',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_open': 'Ouvre à', 'f_close': 'Ferme à', 'f_features': 'Équipements',
    'f_cover': 'Photo de couverture', 'f_gallery': 'Photos de la galerie', 'add_photo': 'Ajouter une photo', 'required': 'Obligatoire',
    'cover_required': 'Une photo de couverture est obligatoire.', 'city_required': 'Choisissez une ville.', 'saved': 'Enregistré.',
    'sec_info': 'Informations', 'sec_contact': 'Contact', 'sec_media': 'Photos', 'sec_options': 'Options',
    'd_name': 'Nom du plat', 'd_desc': 'Description', 'd_cat': 'Catégorie', 'd_price': 'Prix', 'd_discount': 'Réduction : {n}%',
    'd_until': "Promo valable jusqu'au", 'd_clear': 'Sans date de fin', 'd_origin': 'Origine / région (ex. côte swahilie)',
    'd_prep': 'Temps de préparation (min)', 'd_is_local': 'Plat local 🇰🇪🇹🇿🇺🇬', 'd_is_special': 'Spécial du jour 🔥',
    'd_is_veg': 'Végétarien 🌿', 'd_spicy': 'Niveau de piment', 'd_photo': 'Photo du plat', 'd_available': 'Disponible au menu',
    'd_hint': "Les plats locaux et spéciaux sont mis en avant sur l'accueil gastronomie.",
    'approve': 'Approuver', 'reject': 'Rejeter', 'feature': 'À la une', 'hero_admin': 'Photos du hero banner',
    'hero_admin_sub': 'Admin uniquement · 16:9 recommandé (1600×900)', 'hero_add': 'Ajouter des photos',
    'hero_empty': 'Aucune photo — les visuels par défaut sont affichés.',
    'st_pending': 'En attente', 'st_approved': 'Approuvé', 'st_rejected': 'Rejeté', 'st_confirmed': 'Confirmée', 'st_cancelled': 'Annulée',
    'err_generic': 'Erreur : {e}', 'country_ke': 'Kenya', 'country_tz': 'Tanzanie', 'country_ug': 'Ouganda',
  },
};
