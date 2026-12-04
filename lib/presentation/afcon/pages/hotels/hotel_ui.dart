// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_ui.dart
// Charte CAN 2027 · widgets partagés · textes FR/EN
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HC {
  HC._();
  static const green = Color(0xFF006B3F);
  static const greenDeep = Color(0xFF0B4D33);
  static const lime = Color(0xFF1FCF4A);
  static const yellow = Color(0xFFFFD500);
  static const red = Color(0xFFE5322D);
  static const orange = Color(0xFFFF8F1F);
  static const cyan = Color(0xFF19B9E8);
  static const text = Color(0xFF0B3B2B);
  static const muted = Color(0xFF4A6A5C);
  static const faint = Color(0xFF8AA196);
  static const glassFill = Color(0xE6FFFFFF);
  static const glassBorder = Color(0xFFFFFFFF);
  static const line = Color(0x1F006B3F);
}

TextStyle hT(double s,
        {FontWeight w = FontWeight.w800, Color c = HC.text, double? h, FontStyle? st, TextDecoration? d}) =>
    TextStyle(fontSize: s, fontWeight: w, color: c, height: h, fontStyle: st, decoration: d);

String hMoney(double v, String cur) => '$cur ${NumberFormat.decimalPattern().format(v.round())}';

void hSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

// ─── Catalogues ───
class HAmenity {
  final String key;
  final IconData icon;
  final String en, fr;
  const HAmenity(this.key, this.icon, this.en, this.fr);
}

const List<HAmenity> kHAmenities = [
  HAmenity('wifi', Icons.wifi_rounded, 'Free Wi-Fi', 'Wi-Fi gratuit'),
  HAmenity('pool', Icons.pool_rounded, 'Pool', 'Piscine'),
  HAmenity('parking', Icons.local_parking_rounded, 'Parking', 'Parking'),
  HAmenity('breakfast', Icons.free_breakfast_rounded, 'Breakfast', 'Petit-déjeuner'),
  HAmenity('restaurant', Icons.restaurant_rounded, 'Restaurant', 'Restaurant'),
  HAmenity('ac', Icons.ac_unit_rounded, 'Air conditioning', 'Climatisation'),
  HAmenity('gym', Icons.fitness_center_rounded, 'Gym', 'Salle de sport'),
  HAmenity('spa', Icons.spa_rounded, 'Spa', 'Spa'),
  HAmenity('shuttle', Icons.directions_bus_rounded, 'Stadium shuttle', 'Navette stade'),
  HAmenity('airport', Icons.flight_land_rounded, 'Airport transfer', 'Transfert aéroport'),
  HAmenity('reception', Icons.support_agent_rounded, '24h reception', 'Réception 24h/24'),
  HAmenity('laundry', Icons.local_laundry_service_rounded, 'Laundry', 'Blanchisserie'),
  HAmenity('bar', Icons.local_bar_rounded, 'Bar', 'Bar'),
  HAmenity('family', Icons.family_restroom_rounded, 'Family rooms', 'Chambres familiales'),
  HAmenity('accessible', Icons.accessible_rounded, 'Accessible', 'Accessible PMR'),
  HAmenity('security', Icons.shield_rounded, 'Security 24h', 'Sécurité 24h/24'),
  HAmenity('generator', Icons.bolt_rounded, 'Backup power', 'Groupe électrogène'),
  HAmenity('conference', Icons.meeting_room_rounded, 'Meeting room', 'Salle de réunion'),
];

const List<HAmenity> kHIncludes = [
  HAmenity('breakfast', Icons.free_breakfast_rounded, 'Breakfast included', 'Petit-déjeuner inclus'),
  HAmenity('shuttle', Icons.directions_bus_rounded, 'Stadium shuttle', 'Navette stade'),
  HAmenity('cancel', Icons.event_available_rounded, 'Free cancellation', 'Annulation gratuite'),
  HAmenity('wifi', Icons.wifi_rounded, 'Free Wi-Fi', 'Wi-Fi gratuit'),
  HAmenity('late', Icons.schedule_rounded, 'Late check-out', 'Départ tardif'),
  HAmenity('airport', Icons.flight_land_rounded, 'Airport transfer', 'Transfert aéroport'),
];

HAmenity? hAmenity(String key) {
  for (final a in [...kHAmenities, ...kHIncludes]) {
    if (a.key == key) return a;
  }
  return null;
}

class HCity {
  final String name, country;
  const HCity(this.name, this.country);
}

const List<HCity> kHCities = [
  HCity('Nairobi', 'ke'),
  HCity('Mombasa', 'ke'),
  HCity('Kisumu', 'ke'),
  HCity('Dar es Salaam', 'tz'),
  HCity('Arusha', 'tz'),
  HCity('Zanzibar', 'tz'),
  HCity('Dodoma', 'tz'),
  HCity('Kampala', 'ug'),
  HCity('Entebbe', 'ug'),
  HCity('Jinja', 'ug'),
];

String hFlag(String c) => switch (c) { 'ke' => '🇰🇪', 'tz' => '🇹🇿', _ => '🇺🇬' };

// ─── Traductions (FR / EN — autres langues : repli sur EN) ───
class HL {
  final String code;
  const HL._(this.code);
  factory HL.of(BuildContext c) => HL._(Localizations.localeOf(c).languageCode == 'fr' ? 'fr' : 'en');

  String t(String k, {Map<String, String> a = const {}}) {
    var v = _s[code]?[k] ?? _s['en']![k] ?? k;
    a.forEach((x, y) {
      v = v.replaceAll('{$x}', y);
    });
    return v;
  }

  String amenity(HAmenity a) => code == 'fr' ? a.fr : a.en;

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
    'hotels_title': 'Hotels & Stay', 'hotels_sub': 'AFCON 2027', 'hero_title': 'Stay close to the festival',
    'hero_sub': 'Book your hotel in Kenya, Tanzania & Uganda', 'hero_badge': 'AFCON 2027 · Direct booking',
    'search_hint': 'Hotel, city, stadium…', 'filters': 'Filters', 'all': 'All',
    'benefit_verified': 'Verified hotels', 'benefit_direct': 'Direct booking', 'benefit_contact': 'Direct contact',
    'deals_title': 'AFCON deals', 'deals_sub': 'Limited-time offers from hotels',
    'featured_title': 'Featured', 'featured_sub': 'Top picks near the action',
    'all_hotels': 'All hotels', 'results': '{n} hotels', 'no_results': 'No hotel found',
    'no_results_sub': 'Try changing your filters or search.', 'reset': 'Reset',
    'err_load': 'Unable to load hotels', 'retry': 'Retry', 'per_night': '/night', 'from': 'from',
    'owner_cta_title': 'You run a hotel?', 'owner_cta_sub': 'List your hotel, post offers and receive bookings from AFCON visitors.',
    'owner_cta_btn': 'Hotelier space', 'my_bookings': 'My bookings', 'hotelier_space': 'Hotelier space',
    'stars_any': 'Any', 'price_max': 'Max price: {p}/night', 'unlimited': 'No limit', 'amenities': 'Amenities',
    'sort': 'Sort by', 'sort_recommended': 'Recommended', 'sort_price_asc': 'Price ↑', 'sort_price_desc': 'Price ↓',
    'sort_rating': 'Best rated', 'sort_distance': 'Closest to stadium', 'apply': 'Apply',
    'featured_badge': 'Featured', 'km_stadium': '{n} km from stadium',
    'about': 'About', 'equipment': 'Amenities', 'offers_title': 'AFCON offers', 'no_offers': 'No offer available right now.',
    'book_now': 'Book now', 'book_offer': 'Book this offer', 'practical': 'Practical info',
    'checkin': 'Check-in', 'checkout': 'Check-out', 'address': 'Address', 'near_stadium': 'Near',
    'tips_title': 'Visitor tips', 'tip1': 'Book early: rooms near stadiums sell out on match days.',
    'tip2': 'Ask the hotel about stadium shuttles and airport pick-up.',
    'tip3': 'Keep your booking confirmation and passport at hand at check-in.',
    'policies': 'Hotel policies', 'call': 'Call', 'whatsapp': 'WhatsApp', 'email': 'Email', 'map': 'Map',
    'not_found': 'Hotel not found', 'err_open': 'Unable to open', 'includes': 'Included',
    'valid_until': 'Valid until {d}', 'reviews': '{n} reviews', 'book_title': 'Book your stay',
    'rate': 'Rate', 'standard_rate': 'Standard rate', 'dates': 'Dates', 'select_dates': 'Select your dates',
    'guests': 'Guests', 'rooms': 'Rooms', 'full_name': 'Full name', 'phone': 'Phone (with country code)',
    'email_opt': 'Email (optional)', 'notes_opt': 'Special requests (optional)', 'nights': '{n} night(s)',
    'total': 'Estimated total', 'confirm_booking': 'Send booking request', 'book_sent': 'Request sent! The hotel will confirm shortly.',
    'login_required': 'Please sign in to book.', 'fill_required': 'Please fill name, phone and dates.',
    'pay_note': 'Payment is made directly to the hotel. Your booking is confirmed by the hotel.',
    'manager_title': 'Hotelier space', 'tab_hotels': 'My hotels', 'tab_offers': 'Offers', 'tab_bookings': 'Bookings',
    'tab_admin': 'Moderation', 'create_hotel': 'Add my hotel', 'edit_hotel': 'Edit hotel', 'no_hotels': 'No hotel yet.',
    'pending_note': 'Under review by the AFCON team — visible to visitors once approved.', 'view': 'View', 'edit': 'Edit',
    'delete': 'Delete', 'confirm_delete': 'Delete this item permanently?', 'cancel': 'Cancel', 'yes_delete': 'Delete',
    'new_offer': 'New offer', 'edit_offer': 'Edit offer', 'select_hotel': 'Select a hotel', 'no_offers_owner': 'No offer yet.',
    'active': 'Active', 'offer_title': 'Offer title', 'room_type': 'Room type (e.g. Double deluxe)',
    'price_night': 'Price per night', 'discount': 'Discount: {n}%', 'valid_from': 'Valid from', 'valid_to': 'Valid to',
    'description': 'Description', 'save': 'Save', 'no_bookings': 'No booking yet.', 'confirm': 'Confirm', 'decline': 'Decline',
    'my_bookings_title': 'My bookings', 'cancel_booking': 'Cancel booking',
    'f_name': 'Hotel name', 'f_country': 'Country', 'f_city': 'City', 'f_address': 'Address', 'f_stars': 'Stars',
    'f_price': 'Price from (per night)', 'f_currency': 'Currency', 'f_desc': 'Description', 'f_near': 'Nearest stadium',
    'f_distance': 'Distance to stadium (km)', 'f_phone': 'Phone', 'f_whatsapp': 'WhatsApp', 'f_email': 'Email',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_checkin': 'Check-in time', 'f_checkout': 'Check-out time',
    'f_policies': 'Policies (cancellation, children, pets…)', 'f_cover': 'Cover photo', 'f_gallery': 'Gallery photos',
    'add_photo': 'Add photo', 'required': 'Required', 'cover_required': 'A cover photo is required.',
    'city_required': 'Select a city.', 'saved': 'Saved.', 'approve': 'Approve', 'reject': 'Reject', 'feature': 'Featured',
    'hero_admin': 'Hero banner photos', 'hero_admin_sub': 'Admin only · recommended 16:9 (1600×900)',
    'hero_add': 'Add photos', 'hero_empty': 'No photo yet — default slides are shown.', 'login_manager': 'Please sign in to access the hotelier space.',
    'err_generic': 'Error: {e}', 'country_ke': 'Kenya', 'country_tz': 'Tanzania', 'country_ug': 'Uganda',
    'st_pending': 'Pending', 'st_approved': 'Approved', 'st_rejected': 'Rejected', 'st_confirmed': 'Confirmed', 'st_cancelled': 'Cancelled',
    'guest': 'Guest', 'sec_info': 'Information', 'sec_contact': 'Contact', 'sec_media': 'Photos', 'sec_options': 'Options',
    'summary_pending': '{n} pending',
  },
  'fr': {
    'hotels_title': 'Hôtels & Logement', 'hotels_sub': 'CAN 2027', 'hero_title': 'Logez au cœur de la fête',
    'hero_sub': 'Réservez votre hôtel au Kenya, en Tanzanie et en Ouganda', 'hero_badge': 'CAN 2027 · Réservation directe',
    'search_hint': 'Hôtel, ville, stade…', 'filters': 'Filtres', 'all': 'Tous',
    'benefit_verified': 'Hôtels vérifiés', 'benefit_direct': 'Réservation directe', 'benefit_contact': 'Contact direct',
    'deals_title': 'Offres CAN', 'deals_sub': 'Offres limitées des hôtels',
    'featured_title': 'À la une', 'featured_sub': 'Sélection au plus près de l\'action',
    'all_hotels': 'Tous les hôtels', 'results': '{n} hôtels', 'no_results': 'Aucun hôtel trouvé',
    'no_results_sub': 'Modifiez vos filtres ou votre recherche.', 'reset': 'Réinitialiser',
    'err_load': 'Impossible de charger les hôtels', 'retry': 'Réessayer', 'per_night': '/nuit', 'from': 'dès',
    'owner_cta_title': 'Vous gérez un hôtel ?', 'owner_cta_sub': 'Inscrivez votre hôtel, publiez vos offres et recevez les réservations des visiteurs de la CAN.',
    'owner_cta_btn': 'Espace hôtelier', 'my_bookings': 'Mes réservations', 'hotelier_space': 'Espace hôtelier',
    'stars_any': 'Toutes', 'price_max': 'Prix max : {p}/nuit', 'unlimited': 'Illimité', 'amenities': 'Équipements',
    'sort': 'Trier par', 'sort_recommended': 'Recommandés', 'sort_price_asc': 'Prix ↑', 'sort_price_desc': 'Prix ↓',
    'sort_rating': 'Mieux notés', 'sort_distance': 'Plus proches du stade', 'apply': 'Appliquer',
    'featured_badge': 'À la une', 'km_stadium': '{n} km du stade',
    'about': 'À propos', 'equipment': 'Équipements', 'offers_title': 'Offres CAN', 'no_offers': 'Aucune offre disponible pour le moment.',
    'book_now': 'Réserver', 'book_offer': 'Réserver cette offre', 'practical': 'Infos pratiques',
    'checkin': 'Arrivée', 'checkout': 'Départ', 'address': 'Adresse', 'near_stadium': 'Proche de',
    'tips_title': 'Conseils aux visiteurs', 'tip1': 'Réservez tôt : les chambres près des stades se remplissent les jours de match.',
    'tip2': 'Demandez à l\'hôtel les navettes vers le stade et le transfert aéroport.',
    'tip3': 'Gardez votre confirmation et votre passeport à portée de main à l\'arrivée.',
    'policies': 'Politique de l\'hôtel', 'call': 'Appeler', 'whatsapp': 'WhatsApp', 'email': 'E-mail', 'map': 'Carte',
    'not_found': 'Hôtel introuvable', 'err_open': 'Impossible d\'ouvrir', 'includes': 'Inclus',
    'valid_until': 'Valable jusqu\'au {d}', 'reviews': '{n} avis', 'book_title': 'Réservez votre séjour',
    'rate': 'Tarif', 'standard_rate': 'Tarif standard', 'dates': 'Dates', 'select_dates': 'Choisissez vos dates',
    'guests': 'Voyageurs', 'rooms': 'Chambres', 'full_name': 'Nom complet', 'phone': 'Téléphone (avec indicatif)',
    'email_opt': 'E-mail (facultatif)', 'notes_opt': 'Demandes spéciales (facultatif)', 'nights': '{n} nuit(s)',
    'total': 'Total estimé', 'confirm_booking': 'Envoyer la demande', 'book_sent': 'Demande envoyée ! L\'hôtel va confirmer rapidement.',
    'login_required': 'Connectez-vous pour réserver.', 'fill_required': 'Renseignez nom, téléphone et dates.',
    'pay_note': 'Paiement directement à l\'hôtel. La réservation est confirmée par l\'hôtel.',
    'manager_title': 'Espace hôtelier', 'tab_hotels': 'Mes hôtels', 'tab_offers': 'Offres', 'tab_bookings': 'Réservations',
    'tab_admin': 'Modération', 'create_hotel': 'Ajouter mon hôtel', 'edit_hotel': 'Modifier l\'hôtel', 'no_hotels': 'Aucun hôtel pour le moment.',
    'pending_note': 'En cours de validation par l\'équipe CAN — visible des visiteurs après approbation.', 'view': 'Voir', 'edit': 'Modifier',
    'delete': 'Supprimer', 'confirm_delete': 'Supprimer définitivement cet élément ?', 'cancel': 'Annuler', 'yes_delete': 'Supprimer',
    'new_offer': 'Nouvelle offre', 'edit_offer': 'Modifier l\'offre', 'select_hotel': 'Choisir un hôtel', 'no_offers_owner': 'Aucune offre pour le moment.',
    'active': 'Active', 'offer_title': 'Titre de l\'offre', 'room_type': 'Type de chambre (ex. Double deluxe)',
    'price_night': 'Prix par nuit', 'discount': 'Réduction : {n}%', 'valid_from': 'Valable du', 'valid_to': 'Valable au',
    'description': 'Description', 'save': 'Enregistrer', 'no_bookings': 'Aucune réservation pour le moment.', 'confirm': 'Confirmer', 'decline': 'Refuser',
    'my_bookings_title': 'Mes réservations', 'cancel_booking': 'Annuler la réservation',
    'f_name': 'Nom de l\'hôtel', 'f_country': 'Pays', 'f_city': 'Ville', 'f_address': 'Adresse', 'f_stars': 'Étoiles',
    'f_price': 'Prix dès (par nuit)', 'f_currency': 'Devise', 'f_desc': 'Description', 'f_near': 'Stade le plus proche',
    'f_distance': 'Distance du stade (km)', 'f_phone': 'Téléphone', 'f_whatsapp': 'WhatsApp', 'f_email': 'E-mail',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_checkin': 'Heure d\'arrivée', 'f_checkout': 'Heure de départ',
    'f_policies': 'Politique (annulation, enfants, animaux…)', 'f_cover': 'Photo de couverture', 'f_gallery': 'Photos de la galerie',
    'add_photo': 'Ajouter une photo', 'required': 'Obligatoire', 'cover_required': 'Une photo de couverture est obligatoire.',
    'city_required': 'Choisissez une ville.', 'saved': 'Enregistré.', 'approve': 'Approuver', 'reject': 'Rejeter', 'feature': 'À la une',
    'hero_admin': 'Photos du hero banner', 'hero_admin_sub': 'Admin uniquement · 16:9 recommandé (1600×900)',
    'hero_add': 'Ajouter des photos', 'hero_empty': 'Aucune photo — les visuels par défaut sont affichés.', 'login_manager': 'Connectez-vous pour accéder à l\'espace hôtelier.',
    'err_generic': 'Erreur : {e}', 'country_ke': 'Kenya', 'country_tz': 'Tanzanie', 'country_ug': 'Ouganda',
    'st_pending': 'En attente', 'st_approved': 'Approuvé', 'st_rejected': 'Rejeté', 'st_confirmed': 'Confirmée', 'st_cancelled': 'Annulée',
    'guest': 'Client', 'sec_info': 'Informations', 'sec_contact': 'Contact', 'sec_media': 'Photos', 'sec_options': 'Options',
    'summary_pending': '{n} en attente',
  },
};

// ─── Widgets partagés ───
class HGlass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color tint, border;
  final Gradient? gradient;
  const HGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 22,
    this.tint = HC.glassFill,
    this.border = HC.glassBorder,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [BoxShadow(color: HC.green.withOpacity(0.08), blurRadius: 22, offset: const Offset(0, 8))],
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: gradient == null ? tint : null,
          gradient: gradient,
          borderRadius: r,
          border: Border.all(color: border, width: 1.2),
        ),
        child: child,
      ),
    );
  }
}

class HBackground extends StatelessWidget {
  const HBackground({super.key});
  @override
  Widget build(BuildContext context) =>
      const IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _BgPainter(), size: Size.infinite)));
}

class _BgPainter extends CustomPainter {
  const _BgPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.4),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [HC.green.withOpacity(0.08), Colors.white.withOpacity(0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.4)),
    );
    canvas.save();
    canvas.translate(-w * 0.15, h * 0.50);
    canvas.rotate(-0.38);
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 1.4, h * 0.04), Paint()..color = HC.lime.withOpacity(0.10));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.04, w * 1.4, h * 0.01), Paint()..color = HC.yellow.withOpacity(0.18));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.05, w * 1.4, h * 0.04), Paint()..color = HC.cyan.withOpacity(0.10));
    canvas.restore();
    final c = Offset(w * 0.88, h * 0.92);
    canvas.drawCircle(c, w * 0.17, Paint()..color = HC.yellow.withOpacity(0.10));
    canvas.drawCircle(c, w * 0.17, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = HC.red.withOpacity(0.12));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle, actionLabel;
  final VoidCallback? onAction;
  const HSectionTitle({super.key, required this.title, this.subtitle, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: subtitle == null ? 22 : 32,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [HC.green, HC.yellow, HC.red]),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: hT(15.5, w: FontWeight.w900)),
              if (subtitle != null) Text(subtitle!, style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!, style: hT(11.5, c: HC.green)),
          ),
      ],
    );
  }
}

class HStars extends StatelessWidget {
  final int count;
  final double size;
  final Color color;
  const HStars(this.count, {super.key, this.size = 13, this.color = HC.yellow});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < count; i++) Icon(Icons.star_rounded, size: size, color: color)],
      );
}

class HPill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color color;
  final bool filled;
  const HPill({super.key, this.icon, required this.text, this.color = HC.green, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, c: fg))),
        ],
      ),
    );
  }
}

class HStatusBadge extends StatelessWidget {
  final String status;
  const HStatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = switch (status) {
      'approved' || 'confirmed' => HC.green,
      'rejected' || 'cancelled' => HC.red,
      _ => HC.orange,
    };
    return HPill(text: HL.of(context).t('st_$status'), color: c);
  }
}

class HImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final IconData icon;
  const HImage(this.url, {super.key, this.fit = BoxFit.cover, this.icon = Icons.hotel_rounded});

  Widget _ph() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [HC.green, HC.greenDeep]),
        ),
        child: Center(child: Icon(icon, color: Colors.white.withOpacity(0.35), size: 40)),
      );

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _ph();
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => Container(color: HC.green.withOpacity(0.08)),
      errorWidget: (_, __, ___) => _ph(),
    );
  }
}

class HCounter extends StatelessWidget {
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const HCounter({super.key, required this.label, required this.value, required this.onChanged, this.min = 1, this.max = 10});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: hT(12.5))),
        IconButton(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: HC.green,
        ),
        SizedBox(width: 24, child: Text('$value', textAlign: TextAlign.center, style: hT(16, w: FontWeight.w900))),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: HC.green,
        ),
      ],
    );
  }
}

class HSheet extends StatelessWidget {
  final Widget child;
  const HSheet({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: HC.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: HC.green.withOpacity(0.25), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}
// ═══════════════════════════════════════════════════════════════════════════
// 💓 HPRESS : bouton avec effet de pression élastique
// ═══════════════════════════════════════════════════════════════════════════

class HPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const HPress({super.key, required this.child, this.onTap});

  @override
  State<HPress> createState() => _HPressState();
}

class _HPressState extends State<HPress> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1.0,
        duration: Duration(milliseconds: _down ? 100 : 200),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
