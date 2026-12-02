// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_extra.dart  (NOUVEAU)
// Textes v2 (FR/EN) · équipements chambre · animations douces · boutons admin
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotel_repository.dart';
import 'hotel_ui.dart';

// ─── Textes supplémentaires (sans toucher à hotel_ui.dart) ───
extension HLX on HL {
  String tx(String k, {Map<String, String> a = const {}}) {
    var v = _x[code]?[k] ?? _x['en']![k] ?? k;
    a.forEach((x, y) {
      v = v.replaceAll('{$x}', y);
    });
    return v;
  }
}

const Map<String, Map<String, String>> _x = {
  'en': {
    'cat_spot': "On show", 'cat_spot_sub': "Hand-picked by the AFCON team",
    'cat_top': "Most booked", 'cat_top_sub': "Visitors' favourites",
    'cat_promo': "Promos", 'cat_promo_sub': "Rooms at a reduced price",
    'cat_cheap': "Best prices", 'cat_cheap_sub': "The cheapest rooms right now",
    'cat_near': "Near the stadiums", 'cat_near_sub': "An easy trip to the match",
    'sh_spot': "On show", 'sh_top': "Top booked", 'sh_promo': "Promos", 'sh_cheap': "Cheapest", 'sh_near': "Stadiums",
    'none_yet': "Nothing here yet.",
    'admin_hint': "Admin: use the ★ (On show) and 🔥 (Most booked) buttons on any hotel or room to fill these categories.",
    'flag_spot_on': "Added to “On show”", 'flag_spot_off': "Removed from “On show”",
    'flag_top_on': "Added to “Most booked”", 'flag_top_off': "Removed from “Most booked”",
    'tt_spot': "On show (admin)", 'tt_top': "Most booked (admin)",
    'promo_left': "Ends in {n} d", 'promo_last': "Last day", 'sleeps': "Sleeps {n}", 'sqm': "{n} m²",
    'room_selected': "Selected", 'rooms_title': "Rooms & rates", 'no_rooms_hotel': "No room listed yet — standard rate applies.",
    'choose_room': "Choose your room", 'too_many_guests': "This room sleeps {n} guests max. Add rooms or pick another.",
    'tab_rooms': "Rooms", 'new_room': "New room", 'edit_room': "Edit room",
    'no_rooms_owner': "No room yet. Add your room types (single, double, suite…).",
    'r_name': "Room name (e.g. Deluxe double)", 'r_type': "Room type", 'r_price': "Price per night",
    'r_capacity': "Guests (max)", 'r_qty': "Rooms of this type", 'r_beds': "Beds (e.g. 1 king bed)",
    'r_size': "Size (m²)", 'r_desc': "Description", 'r_amen': "Room amenities", 'r_photos': "Room photos (up to 6)",
    'r_promo': "Promotion", 'r_discount': "Discount: {n}%", 'r_until': "Promo valid until", 'r_clear_date': "No end date",
    'r_active': "Visible to visitors", 'r_hint': "Visitors see your cheapest active room as the hotel “from” price.",
    'back_top': "Back to top",
  },
  'fr': {
    'cat_spot': "À l'affiche", 'cat_spot_sub': "Sélection de l'équipe CAN",
    'cat_top': "Les plus réservés", 'cat_top_sub': "Les préférés des visiteurs",
    'cat_promo': "Promos", 'cat_promo_sub': "Chambres à prix réduit",
    'cat_cheap': "Meilleurs prix", 'cat_cheap_sub': "Les chambres les moins chères du moment",
    'cat_near': "Près des stades", 'cat_near_sub': "Pour aller facilement au match",
    'sh_spot': "À l'affiche", 'sh_top': "Plus réservés", 'sh_promo': "Promos", 'sh_cheap': "Moins chers", 'sh_near': "Stades",
    'none_yet': "Rien ici pour le moment.",
    'admin_hint': "Admin : utilisez les boutons ★ (À l'affiche) et 🔥 (Plus réservés) sur chaque hôtel ou chambre pour remplir ces catégories.",
    'flag_spot_on': "Ajouté à « À l'affiche »", 'flag_spot_off': "Retiré de « À l'affiche »",
    'flag_top_on': "Ajouté aux « Plus réservés »", 'flag_top_off': "Retiré des « Plus réservés »",
    'tt_spot': "À l'affiche (admin)", 'tt_top': "Plus réservés (admin)",
    'promo_left': "Fin dans {n} j", 'promo_last': "Dernier jour", 'sleeps': "{n} pers.", 'sqm': "{n} m²",
    'room_selected': "Sélectionnée", 'rooms_title': "Chambres & tarifs", 'no_rooms_hotel': "Aucune chambre listée — tarif standard.",
    'choose_room': "Choisissez votre chambre", 'too_many_guests': "Cette chambre accueille {n} personnes max. Ajoutez des chambres ou changez.",
    'tab_rooms': "Chambres", 'new_room': "Nouvelle chambre", 'edit_room': "Modifier la chambre",
    'no_rooms_owner': "Aucune chambre. Ajoutez vos types de chambres (simple, double, suite…).",
    'r_name': "Nom de la chambre (ex. Double deluxe)", 'r_type': "Type de chambre", 'r_price': "Prix par nuit",
    'r_capacity': "Personnes (max)", 'r_qty': "Chambres de ce type", 'r_beds': "Lits (ex. 1 lit king size)",
    'r_size': "Surface (m²)", 'r_desc': "Description", 'r_amen': "Équipements de la chambre", 'r_photos': "Photos de la chambre (6 max)",
    'r_promo': "Promotion", 'r_discount': "Réduction : {n}%", 'r_until': "Promo valable jusqu'au", 'r_clear_date': "Sans date de fin",
    'r_active': "Visible des visiteurs", 'r_hint': "Les visiteurs voient votre chambre active la moins chère comme prix « dès » de l'hôtel.",
    'back_top': "Haut de page",
  },
};

// ─── Équipements de chambre ───
const List<HAmenity> kHRoomAmenities = [
  HAmenity('wifi', Icons.wifi_rounded, 'Free Wi-Fi', 'Wi-Fi gratuit'),
  HAmenity('ac', Icons.ac_unit_rounded, 'Air conditioning', 'Climatisation'),
  HAmenity('tv', Icons.tv_rounded, 'TV', 'Télévision'),
  HAmenity('balcony', Icons.balcony_rounded, 'Balcony', 'Balcon'),
  HAmenity('fridge', Icons.kitchen_rounded, 'Fridge', 'Réfrigérateur'),
  HAmenity('bathtub', Icons.bathtub_rounded, 'Bathtub', 'Baignoire'),
  HAmenity('hotwater', Icons.hot_tub_rounded, 'Hot water', 'Eau chaude'),
  HAmenity('view', Icons.landscape_rounded, 'Nice view', 'Belle vue'),
  HAmenity('desk', Icons.work_rounded, 'Work desk', 'Bureau'),
  HAmenity('safe', Icons.lock_rounded, 'Safe', 'Coffre-fort'),
  HAmenity('breakfast', Icons.free_breakfast_rounded, 'Breakfast', 'Petit-déjeuner'),
];

const List<String> kHRoomTypes = ['Single', 'Double', 'Twin', 'Family', 'Suite', 'Deluxe'];

HAmenity? hAmenityX(String key) {
  for (final a in [...kHRoomAmenities, ...kHAmenities, ...kHIncludes]) {
    if (a.key == key) return a;
  }
  return null;
}

// ─── Animation : apparition douce (fondu + glissement) ───
class HReveal extends StatefulWidget {
  final Widget child;
  final int index;
  const HReveal({super.key, required this.child, this.index = 0});
  @override
  State<HReveal> createState() => _HRevealState();
}

class _HRevealState extends State<HReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 70 * widget.index.clamp(0, 8)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, child) => Opacity(
        opacity: _a.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 18 * (1 - _a.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

// ─── Animation : effet « pression » sur les cartes ───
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
        scale: _down ? 0.965 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ─── Animation : pulsation douce (badges, anneaux, squelettes) ───
class HPulse extends StatefulWidget {
  final Widget child;
  final bool fade;
  final Duration duration;
  const HPulse({super.key, required this.child, this.fade = false, this.duration = const Duration(milliseconds: 1500)});
  @override
  State<HPulse> createState() => _HPulseState();
}

class _HPulseState extends State<HPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.fade
        ? FadeTransition(opacity: Tween<double>(begin: 0.45, end: 1).animate(_t), child: widget.child)
        : ScaleTransition(scale: Tween<double>(begin: 1, end: 1.04).animate(_t), child: widget.child);
  }
}

// ─── Boutons ADMIN : « À l'affiche » ★ et « Les plus réservés » 🔥 ───
// Visibles uniquement des admins (invisible pour tous les autres).
class HAdminFlags extends ConsumerWidget {
  final bool isRoom, spotlight, topBooked;
  final String id;
  final double size;
  const HAdminFlags({
    super.key,
    required this.isRoom,
    required this.id,
    required this.spotlight,
    required this.topBooked,
    this.size = 32,
  });

  Future<void> _set(BuildContext context, WidgetRef ref, String field, bool v, String msg) async {
    HapticFeedback.mediumImpact();
    try {
      await HotelRepo.setFlag(isRoom, id, field, v);
      refreshHotels(ref);
      ref.invalidate(hotelProvider);
      if (context.mounted) hSnack(context, msg);
    } catch (e) {
      if (context.mounted) hSnack(context, HL.of(context).t('err_generic', a: {'e': '$e'}));
    }
  }

  Widget _btn(IconData icon, bool on, Color c, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? c : Colors.white.withOpacity(0.92),
            border: Border.all(color: on ? Colors.white : c.withOpacity(0.5), width: 1.4),
            boxShadow: [BoxShadow(color: c.withOpacity(on ? 0.45 : 0.15), blurRadius: on ? 10 : 5)],
          ),
          child: Icon(icon, size: size * 0.58, color: on ? Colors.white : c),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    if (!isAdmin) return const SizedBox.shrink();
    final l = HL.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.star_rounded, spotlight, HC.yellow.withOpacity(1), l.tx('tt_spot'),
            () => _set(context, ref, 'is_spotlight', !spotlight, l.tx(spotlight ? 'flag_spot_off' : 'flag_spot_on'))),
        const SizedBox(width: 6),
        _btn(Icons.local_fire_department_rounded, topBooked, HC.orange, l.tx('tt_top'),
            () => _set(context, ref, 'is_top_booked', !topBooked, l.tx(topBooked ? 'flag_top_off' : 'flag_top_on'))),
      ],
    );
  }
}
