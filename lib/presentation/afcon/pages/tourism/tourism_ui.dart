// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_ui.dart
// 🎨 Textes FR/EN · constantes · helpers UI Tourisme
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../hotels/hotel_repository.dart' show isAdminProvider;
import '../hotels/hotel_ui.dart';
import 'tourism_models.dart';
import 'tourism_repository.dart';

// ─── Constantes ───
class TCity {
  final String name, country, flag;
  const TCity(this.name, this.country, this.flag);
}

const kTCities = <TCity>[
  TCity('Nairobi', 'Kenya', '🇰🇪'),
  TCity('Mombasa', 'Kenya', '🇰🇪'),
  TCity('Maasai Mara', 'Kenya', '🇰🇪'),
  TCity('Diani', 'Kenya', '🇰🇪'),
  TCity('Dar es Salaam', 'Tanzania', '🇹🇿'),
  TCity('Zanzibar', 'Tanzania', '🇹🇿'),
  TCity('Arusha', 'Tanzania', '🇹🇿'),
  TCity('Serengeti', 'Tanzania', '🇹🇿'),
  TCity('Kampala', 'Uganda', '🇺🇬'),
  TCity('Entebbe', 'Uganda', '🇺🇬'),
  TCity('Jinja', 'Uganda', '🇺🇬'),
  TCity('Bwindi', 'Uganda', '🇺🇬'),
];
final List<String> kTCityNames = kTCities.map((c) => c.name).toList();
const kTCountries = ['Kenya', 'Tanzania', 'Uganda'];
const kTSiteCats = ['nature', 'wildlife', 'culture', 'beach', 'city', 'adventure', 'history'];
const kTActCats = ['safari', 'hiking', 'water', 'food', 'culture', 'nightlife', 'wellness', 'sport'];
const kTSpecs = ['wildlife', 'hiking', 'culture', 'food', 'history', 'photography', 'beach', 'family'];
const kTLangs = ['English', 'Français', 'Kiswahili', 'العربية', 'Português', 'Luganda', 'Lingála', 'Deutsch', '中文'];

IconData tKindIcon(TKind k) => switch (k) {
      TKind.site => Icons.landscape_rounded,
      TKind.circuit => Icons.route_rounded,
      TKind.guide => Icons.badge_rounded,
      TKind.activity => Icons.hiking_rounded,
      TKind.agency => Icons.business_rounded,
      TKind.video => Icons.play_circle_rounded,
    };

Color tKindColor(TKind k) => switch (k) {
      TKind.site => HC.green,
      TKind.circuit => HC.orange,
      TKind.guide => HC.cyan,
      TKind.activity => HC.red,
      TKind.agency => HC.greenDeep,
      TKind.video => HC.red,
    };

// ─── Liens externes ───
Future<void> tOpenUrl(BuildContext context, String raw) async {
  var u = raw.trim();
  if (u.isEmpty) return;
  if (!u.startsWith('http') && !u.startsWith('mailto:')) u = 'https://$u';
  try {
    final ok = await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) hSnack(context, u);
  } catch (_) {
    if (context.mounted) hSnack(context, u);
  }
}

Future<void> tWhatsApp(BuildContext context, String phone) =>
    tOpenUrl(context, 'https://wa.me/${phone.replaceAll(RegExp(r'[^0-9]'), '')}');

Future<void> tCall(String phone) async {
  try {
    await launchUrl(Uri(scheme: 'tel', path: phone));
  } catch (_) {}
}

// ─── Étoiles ───
class TStars extends StatelessWidget {
  final double rating;
  final int reviews;
  final Color color;
  const TStars({super.key, required this.rating, this.reviews = 0, this.color = HC.yellow});

  @override
  Widget build(BuildContext context) {
    if (rating <= 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: color, size: 13),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(1), style: hT(10.5, w: FontWeight.w800)),
        if (reviews > 0) Text(' ($reviews)', style: hT(9.5, w: FontWeight.w500, c: HC.faint)),
      ],
    );
  }
}

// ─── Mises en avant : visibles UNIQUEMENT par les admins ───
class TAdminFlags extends ConsumerWidget {
  final TItem item;
  final double size;
  const TAdminFlags({super.key, required this.item, this.size = 26});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    if (!isAdmin) return const SizedBox.shrink();
    final l = TL.of(context);
    final flags = <(String, String)>[
      ('is_spotlight', 'f_spot'),
      ('is_popular', 'f_popular'),
      if (item.kind == TKind.site) ('is_wonder', 'f_wonder'),
      if (item.kind == TKind.guide || item.kind == TKind.agency) ('verified', 'f_verified'),
    ];
    return PopupMenuButton<String>(
      tooltip: 'Admin',
      padding: EdgeInsets.zero,
      onSelected: (field) async {
        try {
          await tourismSetField(item.kind, item.id, field, !tB(item.raw, field));
          tourismRefresh(ref);
        } catch (e) {
          if (context.mounted) hSnack(context, '$e');
        }
      },
      itemBuilder: (_) => [
        for (final f in flags)
          CheckedPopupMenuItem<String>(value: f.$1, checked: tB(item.raw, f.$1), child: Text(l.t(f.$2), style: hT(12))),
      ],
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), shape: BoxShape.circle),
        child: Icon(Icons.tune_rounded, size: size * 0.55, color: HC.green),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TEXTES (FR / EN — ajoutez 'sw', 'pt', 'ar' en copiant la structure)
// ═══════════════════════════════════════════════════════════════════════════

class TL {
  final String code;
  const TL._(this.code);
  factory TL.of(BuildContext c) => TL._(Localizations.localeOf(c).languageCode == 'fr' ? 'fr' : 'en');

  String t(String k, {Map<String, String> a = const {}}) {
    var v = _kT[code]?[k] ?? _kT['en']![k] ?? k;
    a.forEach((x, y) {
      v = v.replaceAll('{$x}', y);
    });
    return v;
  }

  String label(String key) => t('x_$key');
}

const Map<String, Map<String, String>> _kT = {
  'fr': {
    't_title': 'Tourisme CAN 2027', 't_sub': 'Kenya · Tanzanie · Ouganda', 'hero_badge': 'GUIDE OFFICIEL',
    'hero_title': "Vivez l'Afrique de l'Est autrement", 'hero_sub': 'Merveilles, safaris, guides locaux & circuits — avant et après le match',
    'tk1': 'Safaris inoubliables', 'tk2': 'Guides locaux certifiés', 'tk3': 'Circuits clé en main', 'tk4': 'Plages & îles', 'tk5': 'Réservation en 1 minute',
    'search_hint': 'Site, circuit, guide, activité…', 'all': 'Tout',
    'sh_wonder': 'Merveilles', 'sh_circuit': 'Circuits', 'sh_guide': 'Guides', 'sh_act': 'Activités', 'sh_video': 'Vidéos', 'sh_promo': 'Promos', 'sh_agency': 'Agences', 'sh_spot': "À l'affiche",
    'cat_spot': "À l'affiche", 'cat_spot_sub': "Sélection de l'équipe CAN",
    'cat_wonder': 'Merveilles à découvrir', 'cat_wonder_sub': 'Les lieux qui font rêver',
    'cat_video': 'Vidéos immersives', 'cat_video_sub': 'Plongez avant de partir',
    'cat_circuit': 'Circuits populaires', 'cat_circuit_sub': 'Itinéraires clé en main',
    'cat_guide': 'Guides locaux', 'cat_guide_sub': 'Vérifiés, passionnés, multilingues',
    'cat_act': 'Activités', 'cat_act_sub': 'Safari, randonnée, plongée…',
    'cat_pop': 'Les plus populaires', 'cat_pop_sub': 'Choisis par les supporters',
    'cat_promo': 'Bons plans', 'cat_promo_sub': 'Offres à durée limitée',
    'cat_agency': 'Agences partenaires', 'cat_agency_sub': 'Opérateurs de confiance',
    'explore': 'Explorer', 'results': '{n} résultats', 'no_results': 'Aucun résultat', 'no_results_sub': 'Essayez une autre ville ou un autre mot-clé.',
    'reset': 'Réinitialiser', 'err_load': 'Chargement impossible', 'retry': 'Réessayer', 'back_top': 'Haut de page', 'none_yet': 'Bientôt disponible',
    'admin_hint': 'Admin : aucune merveille ni mise en avant. Ajoutez-en depuis l’espace gestion → Sites / Admin.',
    'per_day': '/jour', 'per_pers': '/pers.', 'from': 'À partir de', 'days_short': '{n} j', 'hours_short': '{n} h',
    'my_bookings': 'Mes réservations', 'manager': 'Espace guide & agence',
    'owner_cta_title': 'Vous êtes guide ou agence ?', 'owner_cta_sub': 'Créez votre profil et recevez les réservations des supporters du monde entier.', 'owner_cta_btn': 'Créer mon profil',
    'stat_sites': 'Sites', 'stat_circuits': 'Circuits', 'stat_guides': 'Guides', 'stat_acts': 'Activités', 'verified': 'Vérifié', 'wonder_tag': 'Merveille',
    'k_site': 'Site', 'k_circuit': 'Circuit', 'k_guide': 'Guide', 'k_activity': 'Activité', 'k_agency': 'Agence', 'k_video': 'Vidéo',
    'd_about': 'À propos', 'd_video': 'Voir la vidéo', 'd_tips': 'Conseils pratiques', 'd_stops': 'Étapes du circuit', 'd_includes': 'Inclus',
    'd_guides': 'Guides disponibles', 'd_guides_sub': 'Choisissez un guide pour votre visite', 'd_circuits': 'Circuits proposés',
    'd_contact': 'Contacter', 'd_whatsapp': 'WhatsApp', 'd_call': 'Appeler', 'd_book': 'Réserver', 'd_book_guide': 'Réserver ce guide',
    'd_langs': 'Langues', 'd_specs': 'Spécialités', 'd_cities': 'Villes couvertes', 'd_exp': "{n} ans d'expérience", 'd_max': 'Max {n} pers.',
    'd_map': 'Voir sur la carte', 'd_website': 'Site web', 'd_no_guide': 'Sans guide', 'd_selected': 'Guide choisi', 'd_reviews': '{n} avis', 'd_gallery_empty': 'Aucune photo',
    'b_title': 'Réserver', 'b_date': 'Date de la visite', 'b_people': 'Voyageurs', 'b_days': 'Nombre de jours', 'b_name': 'Nom complet',
    'b_phone': 'Téléphone / WhatsApp', 'b_notes': 'Précisions (optionnel)', 'b_total': 'Total estimé', 'b_guide_cost': 'Guide ({n} j)',
    'b_confirm': 'Confirmer la réservation', 'b_ok': 'Demande envoyée ! Le prestataire va vous répondre.',
    'b_login': 'Connectez-vous pour réserver', 'b_need': 'Nom et téléphone requis', 'b_err': 'Erreur : {e}',
    'mb_title': 'Réservations', 'mb_mine': 'Mes demandes', 'mb_in': 'Reçues', 'mb_empty': 'Aucune réservation',
    'st_pending': 'En attente', 'st_confirmed': 'Confirmée', 'st_declined': 'Refusée', 'st_cancelled': 'Annulée',
    'act_confirm': 'Confirmer', 'act_decline': 'Refuser', 'act_cancel': 'Annuler',
    'm_title': 'Espace guide & agence', 'tab_guide': 'Profil guide', 'tab_agency': 'Mon agence', 'tab_circuit': 'Circuits', 'tab_site': 'Sites',
    'tab_act': 'Activités', 'tab_video': 'Vidéos', 'tab_book': 'Réservations', 'tab_admin': 'Admin',
    'm_add': 'Ajouter', 'm_edit': 'Modifier', 'm_delete': 'Supprimer', 'm_delete_q': 'Supprimer définitivement ?', 'm_empty': "Rien ici pour l'instant",
    'm_save': 'Enregistrer', 'm_saved': 'Enregistré', 'm_note': "Chaque publication est validée par l'équipe avant d'apparaître.",
    'm_login': 'Connectez-vous pour gérer vos offres', 'm_required': 'Champ obligatoire : {f}', 'm_cancel': 'Annuler',
    'ms_approved': 'Publié', 'ms_pending': 'En validation', 'ms_rejected': 'Rejeté',
    'a_pending': 'À valider', 'a_approved': 'Publiés', 'a_approve': 'Approuver', 'a_reject': 'Rejeter', 'a_hero': 'Bannière hero (photos)', 'a_flags': 'Mises en avant',
    'h_title': 'Photos du bandeau', 'h_add': 'Ajouter des photos', 'h_empty': 'Aucune photo — le visuel par défaut est utilisé',
    'f_name': 'Nom', 'f_title': 'Titre', 'f_category': 'Catégorie', 'f_city': 'Ville', 'f_country': 'Pays', 'f_desc': 'Description',
    'f_image': 'Image principale', 'f_gallery': 'Galerie photos', 'f_video': 'Vidéo de présentation', 'f_price': 'Prix (USD)',
    'f_price_day': 'Prix par jour (USD)', 'f_discount': 'Remise (%)', 'f_duration': 'Durée (heures)', 'f_tips': 'Conseils pratiques',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_photo': 'Photo de profil', 'f_bio': 'Présentation', 'f_langs': 'Langues parlées',
    'f_cities': 'Villes couvertes', 'f_specs': 'Spécialités', 'f_phone': 'Téléphone', 'f_whatsapp': 'WhatsApp', 'f_exp': "Années d'expérience",
    'f_logo': 'Logo', 'f_cover': 'Photo de couverture', 'f_email': 'Email', 'f_website': 'Site web', 'f_license': 'N° de licence',
    'f_days': 'Nombre de jours', 'f_stops': 'Étapes (une par ligne)', 'f_includes': 'Inclus (un par ligne)', 'f_maxp': 'Voyageurs max',
    'f_agency': "Nom de l'agence", 'f_provider': 'Prestataire', 'f_url': 'Vidéo', 'f_thumb': 'Miniature',
    'f_wonder': 'Merveille', 'f_spot': "À l'affiche", 'f_popular': 'Populaire', 'f_verified': 'Vérifié', 'f_rating': 'Note (0-5)',
    'v_add': 'Ajouter une vidéo', 'v_ready': 'Vidéo ajoutée', 'v_replace': 'Remplacer', 'v_hint': 'MP4, MOV ou WebM · 50 Mo max',
    'v_too_big': 'Vidéo trop lourde (max {n} Mo)', 'p_add': 'Ajouter des photos', 'p_count': '{n} photo(s)', 'up_busy': 'Envoi en cours…',
    'x_nature': 'Nature', 'x_wildlife': 'Faune', 'x_culture': 'Culture', 'x_beach': 'Plage', 'x_city': 'Ville', 'x_adventure': 'Aventure', 'x_history': 'Histoire',
    'x_safari': 'Safari', 'x_hiking': 'Randonnée', 'x_water': 'Nautique', 'x_food': 'Gastronomie', 'x_nightlife': 'Vie nocturne', 'x_wellness': 'Bien-être',
    'x_sport': 'Sport', 'x_photography': 'Photo', 'x_family': 'Famille',
  },
  'en': {
    't_title': 'AFCON 2027 Tourism', 't_sub': 'Kenya · Tanzania · Uganda', 'hero_badge': 'OFFICIAL GUIDE',
    'hero_title': 'Experience East Africa like never before', 'hero_sub': 'Wonders, safaris, local guides & tours — before and after the match',
    'tk1': 'Unforgettable safaris', 'tk2': 'Certified local guides', 'tk3': 'Ready-made tours', 'tk4': 'Beaches & islands', 'tk5': 'Book in 1 minute',
    'search_hint': 'Site, tour, guide, activity…', 'all': 'All',
    'sh_wonder': 'Wonders', 'sh_circuit': 'Tours', 'sh_guide': 'Guides', 'sh_act': 'Activities', 'sh_video': 'Videos', 'sh_promo': 'Deals', 'sh_agency': 'Agencies', 'sh_spot': 'Featured',
    'cat_spot': 'Featured', 'cat_spot_sub': 'Picked by the AFCON team',
    'cat_wonder': 'Wonders to discover', 'cat_wonder_sub': 'Places that make you dream',
    'cat_video': 'Immersive videos', 'cat_video_sub': 'Dive in before you go',
    'cat_circuit': 'Popular tours', 'cat_circuit_sub': 'Ready-made itineraries',
    'cat_guide': 'Local guides', 'cat_guide_sub': 'Verified, passionate, multilingual',
    'cat_act': 'Activities', 'cat_act_sub': 'Safari, hiking, diving…',
    'cat_pop': 'Most popular', 'cat_pop_sub': 'Chosen by supporters',
    'cat_promo': 'Great deals', 'cat_promo_sub': 'Limited-time offers',
    'cat_agency': 'Partner agencies', 'cat_agency_sub': 'Trusted operators',
    'explore': 'Explore', 'results': '{n} results', 'no_results': 'No results', 'no_results_sub': 'Try another city or keyword.',
    'reset': 'Reset', 'err_load': 'Could not load', 'retry': 'Retry', 'back_top': 'Back to top', 'none_yet': 'Coming soon',
    'admin_hint': 'Admin: no wonders or featured items yet. Add some from the management space → Sites / Admin.',
    'per_day': '/day', 'per_pers': '/pers.', 'from': 'From', 'days_short': '{n} d', 'hours_short': '{n} h',
    'my_bookings': 'My bookings', 'manager': 'Guide & agency space',
    'owner_cta_title': 'Are you a guide or an agency?', 'owner_cta_sub': 'Create your profile and get bookings from supporters around the world.', 'owner_cta_btn': 'Create my profile',
    'stat_sites': 'Sites', 'stat_circuits': 'Tours', 'stat_guides': 'Guides', 'stat_acts': 'Activities', 'verified': 'Verified', 'wonder_tag': 'Wonder',
    'k_site': 'Site', 'k_circuit': 'Tour', 'k_guide': 'Guide', 'k_activity': 'Activity', 'k_agency': 'Agency', 'k_video': 'Video',
    'd_about': 'About', 'd_video': 'Watch the video', 'd_tips': 'Practical tips', 'd_stops': 'Itinerary', 'd_includes': 'Included',
    'd_guides': 'Available guides', 'd_guides_sub': 'Pick a guide for your visit', 'd_circuits': 'Tours offered',
    'd_contact': 'Contact', 'd_whatsapp': 'WhatsApp', 'd_call': 'Call', 'd_book': 'Book now', 'd_book_guide': 'Book this guide',
    'd_langs': 'Languages', 'd_specs': 'Specialties', 'd_cities': 'Cities covered', 'd_exp': '{n} years of experience', 'd_max': 'Max {n} pers.',
    'd_map': 'View on map', 'd_website': 'Website', 'd_no_guide': 'No guide', 'd_selected': 'Selected guide', 'd_reviews': '{n} reviews', 'd_gallery_empty': 'No photo',
    'b_title': 'Book', 'b_date': 'Visit date', 'b_people': 'Travelers', 'b_days': 'Number of days', 'b_name': 'Full name',
    'b_phone': 'Phone / WhatsApp', 'b_notes': 'Notes (optional)', 'b_total': 'Estimated total', 'b_guide_cost': 'Guide ({n} d)',
    'b_confirm': 'Confirm booking', 'b_ok': 'Request sent! The provider will get back to you.',
    'b_login': 'Sign in to book', 'b_need': 'Name and phone required', 'b_err': 'Error: {e}',
    'mb_title': 'Bookings', 'mb_mine': 'My requests', 'mb_in': 'Received', 'mb_empty': 'No bookings',
    'st_pending': 'Pending', 'st_confirmed': 'Confirmed', 'st_declined': 'Declined', 'st_cancelled': 'Cancelled',
    'act_confirm': 'Confirm', 'act_decline': 'Decline', 'act_cancel': 'Cancel',
    'm_title': 'Guide & agency space', 'tab_guide': 'Guide profile', 'tab_agency': 'My agency', 'tab_circuit': 'Tours', 'tab_site': 'Sites',
    'tab_act': 'Activities', 'tab_video': 'Videos', 'tab_book': 'Bookings', 'tab_admin': 'Admin',
    'm_add': 'Add', 'm_edit': 'Edit', 'm_delete': 'Delete', 'm_delete_q': 'Delete permanently?', 'm_empty': 'Nothing here yet',
    'm_save': 'Save', 'm_saved': 'Saved', 'm_note': 'Every listing is reviewed by the team before it goes live.',
    'm_login': 'Sign in to manage your listings', 'm_required': 'Required field: {f}', 'm_cancel': 'Cancel',
    'ms_approved': 'Live', 'ms_pending': 'In review', 'ms_rejected': 'Rejected',
    'a_pending': 'To review', 'a_approved': 'Published', 'a_approve': 'Approve', 'a_reject': 'Reject', 'a_hero': 'Hero banner (photos)', 'a_flags': 'Highlights',
    'h_title': 'Banner photos', 'h_add': 'Add photos', 'h_empty': 'No photo — default visual is used',
    'f_name': 'Name', 'f_title': 'Title', 'f_category': 'Category', 'f_city': 'City', 'f_country': 'Country', 'f_desc': 'Description',
    'f_image': 'Main image', 'f_gallery': 'Photo gallery', 'f_video': 'Presentation video', 'f_price': 'Price (USD)',
    'f_price_day': 'Price per day (USD)', 'f_discount': 'Discount (%)', 'f_duration': 'Duration (hours)', 'f_tips': 'Practical tips',
    'f_lat': 'Latitude', 'f_lng': 'Longitude', 'f_photo': 'Profile photo', 'f_bio': 'About you', 'f_langs': 'Languages spoken',
    'f_cities': 'Cities covered', 'f_specs': 'Specialties', 'f_phone': 'Phone', 'f_whatsapp': 'WhatsApp', 'f_exp': 'Years of experience',
    'f_logo': 'Logo', 'f_cover': 'Cover photo', 'f_email': 'Email', 'f_website': 'Website', 'f_license': 'License no.',
    'f_days': 'Number of days', 'f_stops': 'Stops (one per line)', 'f_includes': 'Included (one per line)', 'f_maxp': 'Max travelers',
    'f_agency': 'Agency name', 'f_provider': 'Provider', 'f_url': 'Video', 'f_thumb': 'Thumbnail',
    'f_wonder': 'Wonder', 'f_spot': 'Featured', 'f_popular': 'Popular', 'f_verified': 'Verified', 'f_rating': 'Rating (0-5)',
    'v_add': 'Add a video', 'v_ready': 'Video added', 'v_replace': 'Replace', 'v_hint': 'MP4, MOV or WebM · 50 MB max',
    'v_too_big': 'Video too large (max {n} MB)', 'p_add': 'Add photos', 'p_count': '{n} photo(s)', 'up_busy': 'Uploading…',
    'x_nature': 'Nature', 'x_wildlife': 'Wildlife', 'x_culture': 'Culture', 'x_beach': 'Beach', 'x_city': 'City', 'x_adventure': 'Adventure', 'x_history': 'History',
    'x_safari': 'Safari', 'x_hiking': 'Hiking', 'x_water': 'Water sports', 'x_food': 'Food', 'x_nightlife': 'Nightlife', 'x_wellness': 'Wellness',
    'x_sport': 'Sport', 'x_photography': 'Photography', 'x_family': 'Family',
  },
};
