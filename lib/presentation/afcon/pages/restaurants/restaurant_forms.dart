// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_forms.dart
// 📝 Formulaire restaurant · Onglet MENU (plats) · Formulaire plat
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../hotels/hotel_repository.dart' show HotelRepo, PickedImg, hotelUid;
import '../hotels/hotel_ui.dart';
import 'restaurant_fx.dart';
import 'restaurant_models.dart';
import 'restaurant_repository.dart';
import 'restaurant_ui.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 📝 FORMULAIRE RESTAURANT (création / modification)
// ═══════════════════════════════════════════════════════════════════════════

class RestaurantFormPage extends ConsumerStatefulWidget {
  final AfconRestaurant? restaurant;
  const RestaurantFormPage({super.key, this.restaurant});
  @override
  ConsumerState<RestaurantFormPage> createState() => _RestaurantFormPageState();
}

class _RestaurantFormPageState extends ConsumerState<RestaurantFormPage> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name, _address, _desc, _near, _dist, _phone, _wa, _email, _lat, _lng;
  String _country = 'ke';
  String? _city;
  int _level = 2;
  String _currency = 'USD';
  String _open = '10:00', _close = '22:00';
  final Set<String> _cuisines = {}, _features = {};
  String? _cover;
  List<String> _gallery = [];
  PickedImg? _newCover;
  final List<PickedImg> _newGallery = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.restaurant;
    String s(String? v) => v ?? '';
    _name = TextEditingController(text: s(r?.name));
    _address = TextEditingController(text: s(r?.address));
    _desc = TextEditingController(text: s(r?.description));
    _near = TextEditingController(text: s(r?.nearStadium));
    _dist = TextEditingController(text: r?.distanceKm?.toString() ?? '');
    _phone = TextEditingController(text: s(r?.phone));
    _wa = TextEditingController(text: s(r?.whatsapp));
    _email = TextEditingController(text: s(r?.email));
    _lat = TextEditingController(text: r?.lat?.toString() ?? '');
    _lng = TextEditingController(text: r?.lng?.toString() ?? '');
    if (r != null) {
      _country = r.country;
      _city = r.city;
      _level = r.priceLevel;
      _currency = r.currency;
      _open = r.openTime;
      _close = r.closeTime;
      _cuisines.addAll(r.cuisines);
      _features.addAll(r.features);
      _cover = r.coverUrl;
      _gallery = [...r.gallery];
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _desc, _near, _dist, _phone, _wa, _email, _lat, _lng]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _d(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));
  String? _n(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickTime(bool open) async {
    final cur = (open ? _open : _close).split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(cur[0]) ?? 10, minute: int.tryParse(cur.length > 1 ? cur[1] : '0') ?? 0),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: HC.green, onPrimary: Colors.white, onSurface: HC.text)),
        child: child!,
      ),
    );
    if (t == null) return;
    final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() => open ? _open = s : _close = s);
  }

  Future<void> _save() async {
    final l = RL.of(context);
    if (!_form.currentState!.validate()) return;
    if (_city == null) {
      hSnack(context, l.t('city_required'));
      return;
    }
    if (_newCover == null && (_cover == null || _cover!.isEmpty)) {
      hSnack(context, l.t('cover_required'));
      return;
    }
    setState(() => _saving = true);
    try {
      final uid = hotelUid!;
      var cover = _cover;
      if (_newCover != null) cover = await RestaurantRepo.uploadImage(_newCover!, uid);
      final gal = [..._gallery];
      for (final g in _newGallery) {
        gal.add(await RestaurantRepo.uploadImage(g, uid));
      }
      await RestaurantRepo.saveRestaurant({
        'name': _name.text.trim(),
        'country': _country,
        'city': _city,
        'address': _n(_address),
        'description': _n(_desc),
        'cuisines': _cuisines.toList(),
        'price_level': _level,
        'currency': _currency,
        'cover_url': cover,
        'gallery': gal,
        'features': _features.toList(),
        'phone': _n(_phone),
        'whatsapp': _n(_wa),
        'email': _n(_email),
        'lat': _d(_lat),
        'lng': _d(_lng),
        'near_stadium': _n(_near),
        'distance_km': _d(_dist),
        'open_time': _open,
        'close_time': _close,
      }, id: widget.restaurant?.id);
      refreshRestaurants(ref);
      if (!mounted) return;
      Navigator.pop(context);
      hSnack(context, l.t('saved'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  Widget _tf(TextEditingController c, String label, {IconData? icon, TextInputType? kb, int lines = 1, bool req = false}) {
    final l = RL.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: kb,
        maxLines: lines,
        decoration: rDec(label, icon: icon),
        validator: req ? (v) => (v == null || v.trim().isEmpty) ? l.t('required') : null : null,
      ),
    );
  }

  Widget _section(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 10), child: HSectionTitle(title: t));

  Widget _timeBtn(String label, String value, bool open) => Expanded(
        child: OutlinedButton.icon(
          onPressed: () => _pickTime(open),
          icon: const Icon(Icons.schedule_rounded, size: 17),
          style: OutlinedButton.styleFrom(foregroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          label: Text('$label  $value', style: hT(11.5, c: HC.green)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final cities = kHCities.where((c) => c.country == _country).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: HC.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.restaurant == null ? l.t('create_rest') : l.t('edit_rest'), style: hT(16, w: FontWeight.w900)),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + MediaQuery.of(context).padding.bottom),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(l.t('edit').isEmpty ? '' : (l.fr ? 'Enregistrer' : 'Save'), style: hT(14, c: Colors.white)),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _section(l.t('sec_info')),
            _tf(_name, l.t('f_name'), icon: Icons.restaurant_rounded, req: true),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _country,
                    decoration: rDec(l.t('f_country')),
                    items: [for (final c in ['ke', 'tz', 'ug']) DropdownMenuItem(value: c, child: Text('${hFlag(c)} ${l.country(c)}', style: hT(12.5)))],
                    onChanged: (v) => setState(() {
                      _country = v ?? 'ke';
                      if (_city != null && !kHCities.any((c) => c.name == _city && c.country == _country)) _city = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _city,
                    decoration: rDec(l.t('f_city')),
                    items: [for (final c in cities) DropdownMenuItem(value: c.name, child: Text(c.name, style: hT(12.5)))],
                    onChanged: (v) => setState(() => _city = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _tf(_address, l.t('f_address'), icon: Icons.place_rounded),
            _tf(_desc, l.t('f_desc'), icon: Icons.notes_rounded, lines: 4),
            Text(l.t('f_cuisines'), style: hT(12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in kRCuisines)
                  FilterChip(
                    label: Text('${c.emoji} ${l.cuisine(c)}', style: hT(11)),
                    selected: _cuisines.contains(c.key),
                    selectedColor: c.color.withOpacity(0.22),
                    onSelected: (v) => setState(() => v ? _cuisines.add(c.key) : _cuisines.remove(c.key)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.t('f_level'), style: hT(12)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var i = 1; i <= 4; i++)
                            ChoiceChip(label: Text(rLevel(i), style: hT(11.5)), selected: _level == i, selectedColor: HC.yellow.withOpacity(0.6), onSelected: (_) => setState(() => _level = i)),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 104,
                  child: DropdownButtonFormField<String>(
                    value: _currency,
                    decoration: rDec(l.t('f_currency')),
                    items: [for (final c in ['USD', 'KES', 'TZS', 'UGX', 'EUR']) DropdownMenuItem(value: c, child: Text(c, style: hT(12.5)))],
                    onChanged: (v) => setState(() => _currency = v ?? 'USD'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(children: [_timeBtn(l.t('f_open'), _open, true), const SizedBox(width: 10), _timeBtn(l.t('f_close'), _close, false)]),
            const SizedBox(height: 10),
            _tf(_near, l.t('f_near'), icon: Icons.stadium_rounded),
            _tf(_dist, l.t('f_distance'), icon: Icons.straighten_rounded, kb: const TextInputType.numberWithOptions(decimal: true)),
            _section(l.t('sec_contact')),
            _tf(_phone, l.t('f_phone'), icon: Icons.phone_rounded, kb: TextInputType.phone),
            _tf(_wa, l.t('f_whatsapp'), icon: Icons.chat_rounded, kb: TextInputType.phone),
            _tf(_email, l.t('f_email'), icon: Icons.mail_rounded, kb: TextInputType.emailAddress),
            Row(
              children: [
                Expanded(child: _tf(_lat, l.t('f_lat'), icon: Icons.my_location_rounded, kb: const TextInputType.numberWithOptions(decimal: true, signed: true))),
                const SizedBox(width: 10),
                Expanded(child: _tf(_lng, l.t('f_lng'), icon: Icons.my_location_rounded, kb: const TextInputType.numberWithOptions(decimal: true, signed: true))),
              ],
            ),
            _section(l.t('f_features')),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final a in kRFeatures)
                  FilterChip(
                    avatar: Icon(a.icon, size: 15, color: HC.green),
                    label: Text(l.feat(a), style: hT(11)),
                    selected: _features.contains(a.key),
                    selectedColor: HC.green.withOpacity(0.18),
                    onSelected: (v) => setState(() => v ? _features.add(a.key) : _features.remove(a.key)),
                  ),
              ],
            ),
            _section(l.t('sec_media')),
            Text(l.t('f_cover'), style: hT(12)),
            const SizedBox(height: 8),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(width: 120, height: 80, child: _newCover != null ? Image.memory(_newCover!.bytes, fit: BoxFit.cover) : HImage(_cover, icon: Icons.restaurant_rounded)),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await HotelRepo.pick();
                    if (p.isNotEmpty) setState(() => _newCover = p.first);
                  },
                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                  style: OutlinedButton.styleFrom(foregroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  label: Text(l.t('add_photo'), style: hT(11.5, c: HC.green)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(l.t('f_gallery'), style: hT(12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _gallery.length; i++) RThumb(image: HImage(_gallery[i]), onRemove: () => setState(() => _gallery.removeAt(i))),
                for (var i = 0; i < _newGallery.length; i++) RThumb(image: Image.memory(_newGallery[i].bytes, fit: BoxFit.cover), onRemove: () => setState(() => _newGallery.removeAt(i))),
                GestureDetector(
                  onTap: () async {
                    final p = await HotelRepo.pick(multiple: true);
                    if (p.isNotEmpty) setState(() => _newGallery.addAll(p));
                  },
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(color: HC.green.withOpacity(0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: HC.green.withOpacity(0.3))),
                    child: const Icon(Icons.add_photo_alternate_rounded, color: HC.green),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (widget.restaurant == null) Text(l.t('pending_note'), style: hT(10.5, w: FontWeight.w600, c: HC.orange, h: 1.4)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🍛 ONGLET MENU (plats) — plats locaux, spéciaux, promos
// ═══════════════════════════════════════════════════════════════════════════

class RestaurantDishesTab extends ConsumerStatefulWidget {
  const RestaurantDishesTab({super.key});
  @override
  ConsumerState<RestaurantDishesTab> createState() => _RestaurantDishesTabState();
}

class _RestaurantDishesTabState extends ConsumerState<RestaurantDishesTab> {
  String? _restId;

  void _openForm(AfconRestaurant r, {RestaurantDish? dish}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DishForm(restaurant: r, dish: dish),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);
    final rests = ref.watch(myRestaurantsProvider).valueOrNull ?? <AfconRestaurant>[];
    if (rests.isEmpty) {
      return Center(child: Text(l.t('no_rest'), style: hT(12.5, w: FontWeight.w600, c: HC.faint)));
    }
    final selected = rests.firstWhere((r) => r.id == _restId, orElse: () => rests.first);
    final dishes = ref.watch(restaurantDishesProvider(selected.id));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        HGlass(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selected.id,
              hint: Text(l.t('select_rest')),
              items: [for (final r in rests) DropdownMenuItem(value: r.id, child: Text(r.name, style: hT(13), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _restId = v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _openForm(selected),
          style: FilledButton.styleFrom(backgroundColor: HC.orange, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          icon: const Icon(Icons.add_circle_rounded, size: 19),
          label: Text(l.t('new_dish'), style: hT(13, c: Colors.white)),
        ),
        const SizedBox(height: 6),
        Text(l.t('d_hint'), style: hT(10.5, w: FontWeight.w500, c: HC.faint, h: 1.4)),
        const SizedBox(height: 12),
        dishes.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
          data: (list) => list.isEmpty
              ? HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_dishes'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
              : Column(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      RxReveal(index: i, child: Padding(padding: const EdgeInsets.only(bottom: 10), child: _row(l, selected, list[i]))),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _row(RL l, AfconRestaurant rest, RestaurantDish d) {
    return HGlass(
      padding: const EdgeInsets.all(11),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 64, height: 64, child: HImage(d.imageUrl, icon: Icons.restaurant_rounded))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(hMoney(d.finalPrice, rest.currency), style: hT(13, c: HC.green, w: FontWeight.w900)),
                        if (d.isPromo) ...[const SizedBox(width: 6), HPill(text: '-${d.discountPercent}%', color: HC.red, filled: true)],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 3,
                      children: [
                        if (d.isLocal) HPill(icon: Icons.flag_rounded, text: l.t('tag_local'), color: HC.green),
                        if (d.isSpecial) HPill(icon: Icons.local_fire_department_rounded, text: l.t('tag_special'), color: HC.orange),
                        if (d.isVeg) HPill(icon: Icons.eco_rounded, text: l.t('tag_veg'), color: HC.lime),
                      ],
                    ),
                  ],
                ),
              ),
              Switch(
                value: d.isAvailable,
                activeColor: HC.green,
                onChanged: (v) async {
                  try {
                    await RestaurantRepo.setDishAvailable(d.id, v);
                    refreshRestaurants(ref);
                  } catch (e) {
                    if (mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              RxFlags(isDish: true, id: d.id, spotlight: d.isSpotlight, popular: d.isPopular, size: 30),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _openForm(rest, dish: d),
                icon: const Icon(Icons.edit_rounded, size: 16, color: HC.green),
                label: Text(l.t('edit'), style: hT(11, c: HC.green)),
              ),
              TextButton.icon(
                onPressed: () async {
                  if (!await rConfirm(context, l)) return;
                  try {
                    await RestaurantRepo.deleteDish(d.id);
                    refreshRestaurants(ref);
                  } catch (e) {
                    if (mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                  }
                },
                icon: const Icon(Icons.delete_rounded, size: 16, color: HC.red),
                label: Text(l.t('delete'), style: hT(11, c: HC.red)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 FORMULAIRE PLAT
// ═══════════════════════════════════════════════════════════════════════════

class _DishForm extends ConsumerStatefulWidget {
  final AfconRestaurant restaurant;
  final RestaurantDish? dish;
  const _DishForm({required this.restaurant, this.dish});
  @override
  ConsumerState<_DishForm> createState() => _DishFormState();
}

class _DishFormState extends ConsumerState<_DishForm> {
  late final TextEditingController _name, _desc, _price, _origin, _prep;
  String _cat = 'main';
  double _disc = 0;
  DateTime? _until;
  bool _local = false, _special = false, _veg = false, _avail = true, _saving = false;
  int _spicy = 0;
  PickedImg? _img;
  String? _imgUrl;

  @override
  void initState() {
    super.initState();
    final d = widget.dish;
    _name = TextEditingController(text: d?.name ?? '');
    _desc = TextEditingController(text: d?.description ?? '');
    _price = TextEditingController(text: d == null ? '' : d.price.toStringAsFixed(d.price % 1 == 0 ? 0 : 2));
    _origin = TextEditingController(text: d?.origin ?? '');
    _prep = TextEditingController(text: d?.prepMinutes?.toString() ?? '');
    if (d != null) {
      _cat = d.category;
      _disc = d.discountPercent.toDouble();
      _until = d.promoUntil;
      _local = d.isLocal;
      _special = d.isSpecial;
      _veg = d.isVeg;
      _spicy = d.spicy;
      _avail = d.isAvailable;
      _imgUrl = d.imageUrl;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _desc, _price, _origin, _prep]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickUntil() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _until ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2027, 12, 31),
    );
    if (d != null) setState(() => _until = d);
  }

  Future<void> _save() async {
    final l = RL.of(context);
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (_name.text.trim().isEmpty || price == null || price <= 0) {
      hSnack(context, l.t('required'));
      return;
    }
    setState(() => _saving = true);
    try {
      var url = _imgUrl;
      if (_img != null) url = await RestaurantRepo.uploadImage(_img!, hotelUid!);
      await RestaurantRepo.saveDish({
        'restaurant_id': widget.restaurant.id,
        'name': _name.text.trim(),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'category': _cat,
        'price': price,
        'discount_percent': _disc.round(),
        'promo_until': (_disc > 0 && _until != null) ? DateFormat('yyyy-MM-dd').format(_until!) : null,
        'image_url': url,
        'origin': _origin.text.trim().isEmpty ? null : _origin.text.trim(),
        'is_local': _local,
        'is_special': _special,
        'is_veg': _veg,
        'spicy': _spicy,
        'prep_minutes': int.tryParse(_prep.text.trim()),
        'is_available': _avail,
      }, id: widget.dish?.id);
      refreshRestaurants(ref);
      if (!mounted) return;
      Navigator.pop(context);
      hSnack(context, l.t('saved'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = RL.of(context);

    Widget sw(String label, bool v, ValueChanged<bool> on) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: v,
          activeColor: HC.green,
          title: Text(label, style: hT(12.5)),
          onChanged: on,
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.dish == null ? l.t('new_dish') : l.t('edit_dish'), style: hT(16, w: FontWeight.w900)),
              Text(widget.restaurant.name, style: hT(11.5, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 14),
              TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: rDec(l.t('d_name'))),
              const SizedBox(height: 10),
              TextField(controller: _desc, maxLines: 3, decoration: rDec(l.t('d_desc'))),
              const SizedBox(height: 12),
              Text(l.t('d_cat'), style: hT(12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in kRDishCats)
                    ChoiceChip(label: Text('${c.emoji} ${l.cat(c)}', style: hT(11)), selected: _cat == c.key, selectedColor: HC.green.withOpacity(0.2), onSelected: (_) => setState(() => _cat = c.key)),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: rDec('${l.t('d_price')} (${widget.restaurant.currency})')),
              const SizedBox(height: 10),
              HGlass(
                radius: 18,
                tint: const Color(0xCCFFF9DB),
                border: HC.yellow.withOpacity(0.7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.t('d_discount', a: {'n': '${_disc.round()}'}), style: hT(12.5, w: FontWeight.w800)),
                    Slider(value: _disc, min: 0, max: 70, divisions: 14, activeColor: HC.red, onChanged: (v) => setState(() => _disc = v)),
                    if (_disc > 0)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickUntil,
                              icon: const Icon(Icons.event_rounded, size: 16),
                              style: OutlinedButton.styleFrom(foregroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                              label: Text(_until == null ? l.t('d_until') : l.date(_until!), style: hT(11, c: HC.green)),
                            ),
                          ),
                          if (_until != null) TextButton(onPressed: () => setState(() => _until = null), child: Text(l.t('d_clear'), style: hT(10.5, c: HC.muted))),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              sw(l.t('d_is_local'), _local, (v) => setState(() => _local = v)),
              sw(l.t('d_is_special'), _special, (v) => setState(() => _special = v)),
              sw(l.t('d_is_veg'), _veg, (v) => setState(() => _veg = v)),
              const SizedBox(height: 6),
              Text(l.t('d_spicy'), style: hT(12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i <= 3; i++)
                    ChoiceChip(label: Text(i == 0 ? '–' : '🌶️' * i, style: hT(12)), selected: _spicy == i, selectedColor: HC.red.withOpacity(0.2), onSelected: (_) => setState(() => _spicy = i)),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: _origin, decoration: rDec(l.t('d_origin'), icon: Icons.public_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _prep, keyboardType: TextInputType.number, decoration: rDec(l.t('d_prep'), icon: Icons.timer_rounded)),
              const SizedBox(height: 12),
              Text(l.t('d_photo'), style: hT(12)),
              const SizedBox(height: 8),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(width: 90, height: 90, child: _img != null ? Image.memory(_img!.bytes, fit: BoxFit.cover) : HImage(_imgUrl, icon: Icons.restaurant_rounded)),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final p = await HotelRepo.pick();
                      if (p.isNotEmpty) setState(() => _img = p.first);
                    },
                    icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                    style: OutlinedButton.styleFrom(foregroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    label: Text(l.t('add_photo'), style: hT(11.5, c: HC.green)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              sw(l.t('d_available'), _avail, (v) => setState(() => _avail = v)),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(l.fr ? 'Enregistrer' : 'Save', style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
