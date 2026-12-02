// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_rooms_tab.dart  (NOUVEAU)
// 🛏️ Espace hôtelier : créer / modifier les chambres (types, photos, promo)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'hotel_extra.dart';
import 'hotel_models.dart';
import 'hotel_repository.dart';
import 'hotel_ui.dart';

class HotelRoomsTab extends ConsumerStatefulWidget {
  const HotelRoomsTab({super.key});
  @override
  ConsumerState<HotelRoomsTab> createState() => _HotelRoomsTabState();
}

class _HotelRoomsTabState extends ConsumerState<HotelRoomsTab> {
  String? _hotelId;

  void _openForm(AfconHotel hotel, {HotelRoom? room}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RoomForm(hotel: hotel, room: room),
    );
  }

  Future<bool> _ask(HL l) async {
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

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final hotels = ref.watch(myHotelsProvider).valueOrNull ?? <AfconHotel>[];
    if (hotels.isEmpty) {
      return Center(child: Text(l.t('no_hotels'), style: hT(12.5, w: FontWeight.w600, c: HC.faint)));
    }
    final selected = hotels.firstWhere((h) => h.id == _hotelId, orElse: () => hotels.first);
    final rooms = ref.watch(hotelRoomsProvider(selected.id));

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
              items: [for (final h in hotels) DropdownMenuItem(value: h.id, child: Text(h.name, style: hT(13), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _hotelId = v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _openForm(selected),
          style: FilledButton.styleFrom(
            backgroundColor: HC.green,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.bed_rounded, size: 19),
          label: Text(l.tx('new_room'), style: hT(13, c: Colors.white)),
        ),
        const SizedBox(height: 6),
        Text(l.tx('r_hint'), style: hT(10.5, w: FontWeight.w500, c: HC.faint, h: 1.4)),
        const SizedBox(height: 12),
        rooms.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
          data: (list) => list.isEmpty
              ? HGlass(child: SizedBox(width: double.infinity, child: Text(l.tx('no_rooms_owner'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
              : Column(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      HReveal(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _roomRow(l, selected, list[i]),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _roomRow(HL l, AfconHotel hotel, HotelRoom r) {
    return HGlass(
      padding: const EdgeInsets.all(11),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 66, height: 66, child: HImage(r.cover ?? hotel.coverUrl, icon: Icons.bed_rounded)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text('${r.roomType ?? ''}${(r.roomType ?? '').isEmpty ? '' : ' · '}${l.tx('sleeps', a: {'n': '${r.capacity}'})} · ×${r.quantity}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10.5, w: FontWeight.w600, c: HC.muted)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(hMoney(r.finalPrice, hotel.currency), style: hT(13, c: HC.green, w: FontWeight.w900)),
                        Text(l.t('per_night'), style: hT(9.5, w: FontWeight.w600, c: HC.faint)),
                        if (r.isPromo) ...[
                          const SizedBox(width: 6),
                          HPill(text: '-${r.discountPercent}%', color: HC.red, filled: true),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Switch(
                value: r.isActive,
                activeColor: HC.green,
                onChanged: (v) async {
                  try {
                    await HotelRepo.setRoomActive(r.id, v);
                    refreshHotels(ref);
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
              HAdminFlags(isRoom: true, id: r.id, spotlight: r.isSpotlight, topBooked: r.isTopBooked, size: 30),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _openForm(hotel, room: r),
                icon: const Icon(Icons.edit_rounded, size: 16, color: HC.green),
                label: Text(l.t('edit'), style: hT(11, c: HC.green)),
              ),
              TextButton.icon(
                onPressed: () async {
                  if (!await _ask(l)) return;
                  try {
                    await HotelRepo.deleteRoom(r.id);
                    refreshHotels(ref);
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
// 📝 FORMULAIRE CHAMBRE
// ═══════════════════════════════════════════════════════════════════════════

class _RoomForm extends ConsumerStatefulWidget {
  final AfconHotel hotel;
  final HotelRoom? room;
  const _RoomForm({required this.hotel, this.room});
  @override
  ConsumerState<_RoomForm> createState() => _RoomFormState();
}

class _RoomFormState extends ConsumerState<_RoomForm> {
  late final TextEditingController _name, _type, _price, _beds, _size, _desc;
  double _disc = 0;
  int _cap = 2, _qty = 1;
  DateTime? _until;
  bool _active = true, _saving = false;
  final Set<String> _amen = {};
  List<String> _urls = [];
  final List<PickedImg> _new = [];

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    String s(String? v) => v ?? '';
    _name = TextEditingController(text: s(r?.name));
    _type = TextEditingController(text: s(r?.roomType));
    _price = TextEditingController(text: r == null ? '' : r.pricePerNight.toStringAsFixed(0));
    _beds = TextEditingController(text: s(r?.beds));
    _size = TextEditingController(text: r?.sizeM2?.toString() ?? '');
    _desc = TextEditingController(text: s(r?.description));
    if (r != null) {
      _disc = r.discountPercent.toDouble();
      _cap = r.capacity;
      _qty = r.quantity;
      _until = r.promoUntil;
      _active = r.isActive;
      _amen.addAll(r.amenities);
      _urls = [...r.images];
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _type, _price, _beds, _size, _desc]) {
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
    final l = HL.of(context);
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (_name.text.trim().isEmpty || price == null || price <= 0) {
      hSnack(context, l.t('required'));
      return;
    }
    setState(() => _saving = true);
    try {
      final urls = [..._urls];
      for (final img in _new) {
        urls.add(await HotelRepo.uploadImage(img, hotelUid!));
      }
      await HotelRepo.saveRoom({
        'hotel_id': widget.hotel.id,
        'name': _name.text.trim(),
        'room_type': _type.text.trim().isEmpty ? null : _type.text.trim(),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'price_per_night': price,
        'discount_percent': _disc.round(),
        'promo_until': (_disc > 0 && _until != null) ? DateFormat('yyyy-MM-dd').format(_until!) : null,
        'capacity': _cap,
        'quantity': _qty,
        'beds': _beds.text.trim().isEmpty ? null : _beds.text.trim(),
        'size_m2': int.tryParse(_size.text.trim()),
        'images': urls,
        'amenities': _amen.toList(),
        'is_active': _active,
      }, id: widget.room?.id);
      refreshHotels(ref);
      if (!mounted) return;
      Navigator.pop(context);
      hSnack(context, l.t('saved'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: hT(12, w: FontWeight.w600, c: HC.muted),
        filled: true,
        fillColor: HC.green.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Widget _thumb(Widget img, VoidCallback onRemove) => Stack(
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 78, height: 78, child: img)),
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

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final total = _urls.length + _new.length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.room == null ? l.tx('new_room') : l.tx('edit_room'), style: hT(16, w: FontWeight.w900)),
              Text(widget.hotel.name, style: hT(11.5, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 14),
              TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: _dec(l.tx('r_name'))),
              const SizedBox(height: 10),
              TextField(controller: _type, decoration: _dec(l.tx('r_type'))),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final t in kHRoomTypes)
                    ActionChip(
                      label: Text(t, style: hT(10.5)),
                      backgroundColor: HC.green.withOpacity(0.07),
                      onPressed: () => setState(() => _type.text = t),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _dec('${l.tx('r_price')} (${widget.hotel.currency})'),
              ),
              const SizedBox(height: 12),
              HCounter(label: l.tx('r_capacity'), value: _cap, max: 20, onChanged: (v) => setState(() => _cap = v)),
              HCounter(label: l.tx('r_qty'), value: _qty, max: 100, onChanged: (v) => setState(() => _qty = v)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: TextField(controller: _beds, decoration: _dec(l.tx('r_beds')))),
                  const SizedBox(width: 10),
                  SizedBox(width: 110, child: TextField(controller: _size, keyboardType: TextInputType.number, decoration: _dec(l.tx('r_size')))),
                ],
              ),
              const SizedBox(height: 10),
              TextField(controller: _desc, maxLines: 3, decoration: _dec(l.tx('r_desc'))),
              const SizedBox(height: 14),
              HGlass(
                radius: 18,
                tint: const Color(0xCCFFF9DB),
                border: HC.yellow.withOpacity(0.7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.local_offer_rounded, color: HC.red, size: 18),
                      const SizedBox(width: 6),
                      Text(l.tx('r_promo'), style: hT(13, w: FontWeight.w900)),
                    ]),
                    Text(l.tx('r_discount', a: {'n': '${_disc.round()}'}), style: hT(12)),
                    Slider(
                      value: _disc,
                      min: 0,
                      max: 70,
                      divisions: 14,
                      activeColor: HC.red,
                      onChanged: (v) => setState(() => _disc = v),
                    ),
                    if (_disc > 0)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickUntil,
                              icon: const Icon(Icons.event_rounded, size: 16),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: HC.green,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              label: Text(_until == null ? l.tx('r_until') : l.date(_until!), style: hT(11, c: HC.green)),
                            ),
                          ),
                          if (_until != null)
                            TextButton(onPressed: () => setState(() => _until = null), child: Text(l.tx('r_clear_date'), style: hT(10.5, c: HC.muted))),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(l.tx('r_amen'), style: hT(12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final a in kHRoomAmenities)
                    FilterChip(
                      avatar: Icon(a.icon, size: 15, color: HC.green),
                      label: Text(l.amenity(a), style: hT(11)),
                      selected: _amen.contains(a.key),
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (v) => setState(() => v ? _amen.add(a.key) : _amen.remove(a.key)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(l.tx('r_photos'), style: hT(12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _urls.length; i++) _thumb(HImage(_urls[i]), () => setState(() => _urls.removeAt(i))),
                  for (var i = 0; i < _new.length; i++) _thumb(Image.memory(_new[i].bytes, fit: BoxFit.cover), () => setState(() => _new.removeAt(i))),
                  if (total < 6)
                    GestureDetector(
                      onTap: () async {
                        final p = await HotelRepo.pick(multiple: true);
                        if (p.isEmpty) return;
                        setState(() => _new.addAll(p.take(6 - total)));
                      },
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: HC.green.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: HC.green.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.add_photo_alternate_rounded, color: HC.green),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                activeColor: HC.green,
                title: Text(l.tx('r_active'), style: hT(12.5)),
                onChanged: (v) => setState(() => _active = v),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: HC.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(l.t('save'), style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
