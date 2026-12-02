// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_manager_page.dart  (v2)
// 🏢 Espace hôtelier : hôtels · CHAMBRES · offres · réservations · modération
//    + HotelFormPage (créer/modifier) + HotelMyBookingsPage (voyageur)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'hotel_detail_page.dart';
import 'hotel_extra.dart';
import 'hotel_hero_admin_sheet.dart';
import 'hotel_models.dart';
import 'hotel_repository.dart';
import 'hotel_rooms_tab.dart';
import 'hotel_ui.dart';

Future<bool> _confirm(BuildContext context, HL l) async {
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

Future<void> _tel(String phone) async {
  try {
    await launchUrl(Uri.parse('tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}'));
  } catch (_) {}
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏢 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class HotelManagerPage extends ConsumerWidget {
  const HotelManagerPage({super.key});

  PreferredSizeWidget _bar(HL l, TabBar? tabs) => AppBar(
        backgroundColor: Colors.white,
        foregroundColor: HC.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(l.t('manager_title'), style: hT(16, w: FontWeight.w900)),
        bottom: tabs,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = HL.of(context);
    if (hotelUid == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _bar(l, null),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.t('login_manager'), textAlign: TextAlign.center, style: hT(14, w: FontWeight.w600, c: HC.muted)),
          ),
        ),
      );
    }

    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    final tabs = <Tab>[
      Tab(icon: const Icon(Icons.apartment_rounded, size: 18), text: l.t('tab_hotels')),
      Tab(icon: const Icon(Icons.bed_rounded, size: 18), text: l.tx('tab_rooms')),
      Tab(icon: const Icon(Icons.local_offer_rounded, size: 18), text: l.t('tab_offers')),
      Tab(icon: const Icon(Icons.book_online_rounded, size: 18), text: l.t('tab_bookings')),
      if (isAdmin) Tab(icon: const Icon(Icons.admin_panel_settings_rounded, size: 18), text: l.t('tab_admin')),
    ];

    return DefaultTabController(
      key: ValueKey(isAdmin),
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _bar(
          l,
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: HC.green,
            unselectedLabelColor: HC.muted,
            indicatorColor: HC.green,
            labelStyle: hT(11),
            tabs: tabs,
          ),
        ),
        body: Stack(
          children: [
            const Positioned.fill(child: HBackground()),
            TabBarView(
              children: [
                const _MyHotelsTab(),
                const HotelRoomsTab(),
                const _OffersTab(),
                const _BookingsTab(),
                if (isAdmin) const _AdminTab(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏨 MES HÔTELS
// ═══════════════════════════════════════════════════════════════════════════

class _MyHotelsTab extends ConsumerWidget {
  const _MyHotelsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = HL.of(context);
    final async = ref.watch(myHotelsProvider);

    return RefreshIndicator(
      color: HC.green,
      onRefresh: () async {
        ref.invalidate(myHotelsProvider);
        try {
          await ref.read(myHotelsProvider.future);
        } catch (_) {}
      },
      child: ListView(
        padding: const EdgeInsets.all(14),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HotelFormPage())),
            style: FilledButton.styleFrom(
              backgroundColor: HC.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.add_business_rounded, size: 19),
            label: Text(l.t('create_hotel'), style: hT(13, c: Colors.white)),
          ),
          const SizedBox(height: 14),
          async.when(
            loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
            error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
            data: (list) => list.isEmpty
                ? HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_hotels'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
                : Column(
                    children: [
                      for (var i = 0; i < list.length; i++)
                        HReveal(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: HGlass(
                              padding: const EdgeInsets.all(11),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: SizedBox(width: 68, height: 68, child: HImage(list[i].coverUrl)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(list[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(14, w: FontWeight.w900)),
                                            const SizedBox(height: 2),
                                            Text('${list[i].city} · ${list[i].flag}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                            const SizedBox(height: 4),
                                            Text('${l.t('from')} ${hMoney(list[i].priceFrom, list[i].currency)}${l.t('per_night')}', style: hT(11.5, c: HC.green)),
                                          ],
                                        ),
                                      ),
                                      HStatusBadge(list[i].status),
                                    ],
                                  ),
                                  if (list[i].status == 'pending') ...[
                                    const SizedBox(height: 8),
                                    Text(l.t('pending_note'), style: hT(10.5, w: FontWeight.w600, c: HC.orange, h: 1.35)),
                                  ],
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 4,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HotelDetailPage(hotelId: list[i].id))),
                                        icon: const Icon(Icons.visibility_rounded, size: 16),
                                        label: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                                      ),
                                      TextButton.icon(
                                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HotelFormPage(hotel: list[i]))),
                                        icon: const Icon(Icons.edit_rounded, size: 16, color: HC.green),
                                        label: Text(l.t('edit'), style: hT(11, c: HC.green)),
                                      ),
                                      TextButton.icon(
                                        onPressed: () async {
                                          if (!await _confirm(context, l)) return;
                                          try {
                                            await HotelRepo.deleteHotel(list[i].id);
                                            refreshHotels(ref);
                                          } catch (e) {
                                            if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                          }
                                        },
                                        icon: const Icon(Icons.delete_rounded, size: 16, color: HC.red),
                                        label: Text(l.t('delete'), style: hT(11, c: HC.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ OFFRES
// ═══════════════════════════════════════════════════════════════════════════

class _OffersTab extends ConsumerStatefulWidget {
  const _OffersTab();
  @override
  ConsumerState<_OffersTab> createState() => _OffersTabState();
}

class _OffersTabState extends ConsumerState<_OffersTab> {
  String? _hotelId;

  void _openForm(AfconHotel hotel, {HotelOffer? offer}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OfferForm(hotel: hotel, offer: offer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final hotels = ref.watch(myHotelsProvider).valueOrNull ?? <AfconHotel>[];
    if (hotels.isEmpty) {
      return Center(child: Text(l.t('no_hotels'), style: hT(12.5, w: FontWeight.w600, c: HC.faint)));
    }
    final selected = hotels.firstWhere((h) => h.id == _hotelId, orElse: () => hotels.first);
    final offers = ref.watch(hotelOffersProvider(selected.id));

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
              hint: Text(l.t('select_hotel')),
              items: [for (final h in hotels) DropdownMenuItem(value: h.id, child: Text(h.name, style: hT(13), overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _hotelId = v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _openForm(selected),
          style: FilledButton.styleFrom(
            backgroundColor: HC.orange,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.local_offer_rounded, size: 18),
          label: Text(l.t('new_offer'), style: hT(13, c: Colors.white)),
        ),
        const SizedBox(height: 14),
        offers.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
          data: (list) => list.isEmpty
              ? HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_offers_owner'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
              : Column(
                  children: [
                    for (final o in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: HGlass(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(width: 56, height: 56, child: HImage(o.imageUrl ?? selected.coverUrl, icon: Icons.local_offer_rounded)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(o.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13, w: FontWeight.w900)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${hMoney(o.finalPrice, selected.currency)}${l.t('per_night')}${o.discountPercent > 0 ? '  (-${o.discountPercent}%)' : ''}',
                                      style: hT(11.5, c: HC.green),
                                    ),
                                    if (o.validTo != null) Text(l.t('valid_until', a: {'d': l.date(o.validTo!)}), style: hT(10, w: FontWeight.w600, c: HC.faint)),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  Switch(
                                    value: o.isActive,
                                    activeColor: HC.green,
                                    onChanged: (v) async {
                                      try {
                                        await HotelRepo.setOfferActive(o.id, v);
                                        ref.invalidate(hotelOffersProvider(selected.id));
                                        ref.invalidate(hotelDealsProvider);
                                      } catch (e) {
                                        if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                      }
                                    },
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () => _openForm(selected, offer: o),
                                        child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.edit_rounded, size: 18, color: HC.green)),
                                      ),
                                      InkWell(
                                        onTap: () async {
                                          if (!await _confirm(context, l)) return;
                                          try {
                                            await HotelRepo.deleteOffer(o.id);
                                            ref.invalidate(hotelOffersProvider(selected.id));
                                            ref.invalidate(hotelDealsProvider);
                                          } catch (e) {
                                            if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                          }
                                        },
                                        child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.delete_rounded, size: 18, color: HC.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _OfferForm extends ConsumerStatefulWidget {
  final AfconHotel hotel;
  final HotelOffer? offer;
  const _OfferForm({required this.hotel, this.offer});
  @override
  ConsumerState<_OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends ConsumerState<_OfferForm> {
  late final TextEditingController _title;
  late final TextEditingController _room;
  late final TextEditingController _price;
  late final TextEditingController _desc;
  double _disc = 0;
  final Set<String> _inc = {};
  DateTime? _from, _to;
  PickedImg? _img;
  String? _imgUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final o = widget.offer;
    _title = TextEditingController(text: o?.title ?? '');
    _room = TextEditingController(text: o?.roomType ?? '');
    _price = TextEditingController(text: o == null ? '' : o.pricePerNight.toStringAsFixed(0));
    _desc = TextEditingController(text: o?.description ?? '');
    _disc = (o?.discountPercent ?? 0).toDouble();
    _inc.addAll(o?.includes ?? []);
    _from = o?.validFrom;
    _to = o?.validTo;
    _imgUrl = o?.imageUrl;
  }

  @override
  void dispose() {
    _title.dispose();
    _room.dispose();
    _price.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool from) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2027, 12, 31),
    );
    if (d != null) setState(() => from ? _from = d : _to = d);
  }

  Future<void> _save() async {
    final l = HL.of(context);
    final price = double.tryParse(_price.text.replaceAll(',', '.'));
    if (_title.text.trim().isEmpty || price == null || price <= 0) {
      hSnack(context, l.t('required'));
      return;
    }
    setState(() => _saving = true);
    try {
      var url = _imgUrl;
      if (_img != null) url = await HotelRepo.uploadImage(_img!, hotelUid!);
      final fmt = DateFormat('yyyy-MM-dd');
      await HotelRepo.saveOffer({
        'hotel_id': widget.hotel.id,
        'title': _title.text.trim(),
        'room_type': _room.text.trim().isEmpty ? null : _room.text.trim(),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'price_per_night': price,
        'discount_percent': _disc.round(),
        'includes': _inc.toList(),
        'image_url': url,
        'valid_from': _from == null ? null : fmt.format(_from!),
        'valid_to': _to == null ? null : fmt.format(_to!),
      }, id: widget.offer?.id);
      ref.invalidate(hotelOffersProvider(widget.hotel.id));
      ref.invalidate(hotelDealsProvider);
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

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    Widget dateBtn(String label, DateTime? d, bool from) => Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickDate(from),
            icon: const Icon(Icons.event_rounded, size: 16),
            style: OutlinedButton.styleFrom(
              foregroundColor: HC.green,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            label: Text(d == null ? label : l.date(d), style: hT(11, c: HC.green)),
          ),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.offer == null ? l.t('new_offer') : l.t('edit_offer'), style: hT(16, w: FontWeight.w900)),
              Text(widget.hotel.name, style: hT(11.5, w: FontWeight.w600, c: HC.muted)),
              const SizedBox(height: 14),
              TextField(controller: _title, decoration: _dec(l.t('offer_title'))),
              const SizedBox(height: 10),
              TextField(controller: _room, decoration: _dec(l.t('room_type'))),
              const SizedBox(height: 10),
              TextField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _dec('${l.t('price_night')} (${widget.hotel.currency})')),
              const SizedBox(height: 10),
              Text(l.t('discount', a: {'n': '${_disc.round()}'}), style: hT(12)),
              Slider(value: _disc, min: 0, max: 60, divisions: 12, activeColor: HC.red, onChanged: (v) => setState(() => _disc = v)),
              TextField(controller: _desc, maxLines: 3, decoration: _dec(l.t('description'))),
              const SizedBox(height: 12),
              Text(l.t('includes'), style: hT(12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final a in kHIncludes)
                    FilterChip(
                      avatar: Icon(a.icon, size: 15, color: HC.green),
                      label: Text(l.amenity(a), style: hT(11)),
                      selected: _inc.contains(a.key),
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (v) => setState(() => v ? _inc.add(a.key) : _inc.remove(a.key)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(children: [dateBtn(l.t('valid_from'), _from, true), const SizedBox(width: 8), dateBtn(l.t('valid_to'), _to, false)]),
              const SizedBox(height: 12),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: _img != null ? Image.memory(_img!.bytes, fit: BoxFit.cover) : HImage(_imgUrl, icon: Icons.image_rounded),
                    ),
                  ),
                  const SizedBox(width: 10),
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
              const SizedBox(height: 18),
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

// ═══════════════════════════════════════════════════════════════════════════
// 📋 RÉSERVATIONS REÇUES
// ═══════════════════════════════════════════════════════════════════════════

class _BookingsTab extends ConsumerStatefulWidget {
  const _BookingsTab();
  @override
  ConsumerState<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends ConsumerState<_BookingsTab> {
  String _filter = 'all';

  Future<void> _set(HotelBooking b, String status) async {
    final l = HL.of(context);
    try {
      await HotelRepo.setBookingStatus(b.id, status);
      ref.invalidate(ownerBookingsProvider);
    } catch (e) {
      if (mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final async = ref.watch(ownerBookingsProvider);

    return RefreshIndicator(
      color: HC.green,
      onRefresh: () async {
        ref.invalidate(ownerBookingsProvider);
        try {
          await ref.read(ownerBookingsProvider.future);
        } catch (_) {}
      },
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
        error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(20), child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)))]),
        data: (all) {
          final list = _filter == 'all' ? all : all.where((b) => b.status == _filter).toList();
          final pending = all.where((b) => b.status == 'pending').length;
          return ListView(
            padding: const EdgeInsets.all(14),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (pending > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: HGlass(
                    radius: 16,
                    tint: const Color(0xCCFFF9DB),
                    border: HC.yellow.withOpacity(0.7),
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_active_rounded, color: HC.orange, size: 18),
                        const SizedBox(width: 8),
                        Text(l.t('summary_pending', a: {'n': '$pending'}), style: hT(12.5)),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final s in ['all', 'pending', 'confirmed', 'cancelled'])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(s == 'all' ? l.t('all') : l.t('st_$s'), style: hT(11)),
                          selected: _filter == s,
                          selectedColor: HC.green.withOpacity(0.18),
                          onSelected: (_) => setState(() => _filter = s),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_bookings'), textAlign: TextAlign.center, style: hT(12.5, w: FontWeight.w600, c: HC.faint))))
              else
                for (final b in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HGlass(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(b.hotelName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11, w: FontWeight.w700, c: HC.muted))),
                              HStatusBadge(b.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(b.guestName, style: hT(15, w: FontWeight.w900)),
                          if ((b.roomName ?? '').isNotEmpty) ...[
                            const SizedBox(height: 4),
                            HPill(icon: Icons.bed_rounded, text: b.roomName!, color: HC.cyan),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.date_range_rounded, size: 15, color: HC.green),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text('${l.date(b.checkIn, pattern: 'd MMM')} → ${l.date(b.checkOut, pattern: 'd MMM yyyy')} · ${l.t('nights', a: {'n': '${b.nights}'})}',
                                    style: hT(11.5, w: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${l.t('guests')}: ${b.guests} · ${l.t('rooms')}: ${b.rooms}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                          if ((b.notes ?? '').isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('“${b.notes}”', style: hT(11, w: FontWeight.w500, c: HC.muted, st: FontStyle.italic)),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(hMoney(b.totalPrice, b.currency), style: hT(16, c: HC.green, w: FontWeight.w900)),
                              const Spacer(),
                              IconButton(onPressed: () => _tel(b.guestPhone), icon: const Icon(Icons.call_rounded, color: HC.green), tooltip: b.guestPhone),
                              if (b.status == 'pending') ...[
                                OutlinedButton(
                                  onPressed: () => _set(b, 'cancelled'),
                                  style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: const BorderSide(color: HC.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                  child: Text(l.t('decline'), style: hT(11, c: HC.red)),
                                ),
                                const SizedBox(width: 6),
                                FilledButton(
                                  onPressed: () => _set(b, 'confirmed'),
                                  style: FilledButton.styleFrom(backgroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                  child: Text(l.t('confirm'), style: hT(11, c: Colors.white)),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ MODÉRATION (ADMIN) : approuver · à la une · À L'AFFICHE · PLUS RÉSERVÉS
// ═══════════════════════════════════════════════════════════════════════════

class _AdminTab extends ConsumerWidget {
  const _AdminTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = HL.of(context);
    final async = ref.watch(adminHotelsProvider);

    Future<void> run(Future<void> Function() f) async {
      try {
        await f();
        refreshHotels(ref);
      } catch (e) {
        if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        OutlinedButton.icon(
          onPressed: () => HotelHeroAdminSheet.show(context),
          icon: const Icon(Icons.add_photo_alternate_rounded),
          style: OutlinedButton.styleFrom(
            foregroundColor: HC.green,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          label: Text(l.t('hero_admin'), style: hT(12.5, c: HC.green)),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)),
          data: (list) {
            final sorted = [...list]..sort((a, b) => (a.status == 'pending' ? 0 : 1).compareTo(b.status == 'pending' ? 0 : 1));
            return Column(
              children: [
                for (final h in sorted)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HGlass(
                      padding: const EdgeInsets.all(11),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(width: 56, height: 56, child: HImage(h.coverUrl)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(13.5, w: FontWeight.w900)),
                                    Text('${h.city} · ${h.flag}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                  ],
                                ),
                              ),
                              HStatusBadge(h.status),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              HAdminFlags(isRoom: false, id: h.id, spotlight: h.isSpotlight, topBooked: h.isTopBooked, size: 34),
                              const Spacer(),
                              TextButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HotelDetailPage(hotelId: h.id))),
                                child: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                              ),
                            ],
                          ),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              if (h.status != 'approved')
                                FilledButton(
                                  onPressed: () => run(() => HotelRepo.moderate(h.id, 'approved')),
                                  style: FilledButton.styleFrom(backgroundColor: HC.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                  child: Text(l.t('approve'), style: hT(11, c: Colors.white)),
                                ),
                              if (h.status != 'rejected')
                                OutlinedButton(
                                  onPressed: () => run(() => HotelRepo.moderate(h.id, 'rejected')),
                                  style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: const BorderSide(color: HC.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                  child: Text(l.t('reject'), style: hT(11, c: HC.red)),
                                ),
                              if (h.status == 'approved') ...[
                                Text(l.t('feature'), style: hT(11, c: HC.muted)),
                                Switch(
                                  value: h.isFeatured,
                                  activeColor: HC.orange,
                                  onChanged: (v) => run(() => HotelRepo.setFeatured(h.id, v)),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📝 FORMULAIRE HÔTEL (création / modification)
// ═══════════════════════════════════════════════════════════════════════════

class HotelFormPage extends ConsumerStatefulWidget {
  final AfconHotel? hotel;
  const HotelFormPage({super.key, this.hotel});
  @override
  ConsumerState<HotelFormPage> createState() => _HotelFormPageState();
}

class _HotelFormPageState extends ConsumerState<HotelFormPage> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name, _address, _desc, _price, _near, _dist, _phone, _wa, _email, _lat, _lng, _cin, _cout, _pol;
  String _country = 'ke';
  String? _city;
  int _stars = 3;
  String _currency = 'USD';
  final Set<String> _amen = {};
  String? _cover;
  List<String> _gallery = [];
  PickedImg? _newCover;
  final List<PickedImg> _newGallery = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final h = widget.hotel;
    String s(String? v) => v ?? '';
    _name = TextEditingController(text: s(h?.name));
    _address = TextEditingController(text: s(h?.address));
    _desc = TextEditingController(text: s(h?.description));
    _price = TextEditingController(text: h == null ? '' : h.priceFrom.toStringAsFixed(0));
    _near = TextEditingController(text: s(h?.nearStadium));
    _dist = TextEditingController(text: h?.distanceKm?.toString() ?? '');
    _phone = TextEditingController(text: s(h?.phone));
    _wa = TextEditingController(text: s(h?.whatsapp));
    _email = TextEditingController(text: s(h?.email));
    _lat = TextEditingController(text: h?.lat?.toString() ?? '');
    _lng = TextEditingController(text: h?.lng?.toString() ?? '');
    _cin = TextEditingController(text: h?.checkIn ?? '14:00');
    _cout = TextEditingController(text: h?.checkOut ?? '11:00');
    _pol = TextEditingController(text: s(h?.policies));
    if (h != null) {
      _country = h.country;
      _city = h.city;
      _stars = h.stars;
      _currency = h.currency;
      _amen.addAll(h.amenities);
      _cover = h.coverUrl;
      _gallery = [...h.gallery];
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _desc, _price, _near, _dist, _phone, _wa, _email, _lat, _lng, _cin, _cout, _pol]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _d(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));
  String? _n(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    final l = HL.of(context);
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
      if (_newCover != null) cover = await HotelRepo.uploadImage(_newCover!, uid);
      final gal = [..._gallery];
      for (final g in _newGallery) {
        gal.add(await HotelRepo.uploadImage(g, uid));
      }
      await HotelRepo.saveHotel({
        'name': _name.text.trim(),
        'country': _country,
        'city': _city,
        'address': _n(_address),
        'description': _n(_desc),
        'stars': _stars,
        'price_from': _d(_price) ?? 0,
        'currency': _currency,
        'cover_url': cover,
        'gallery': gal,
        'amenities': _amen.toList(),
        'phone': _n(_phone),
        'whatsapp': _n(_wa),
        'email': _n(_email),
        'lat': _d(_lat),
        'lng': _d(_lng),
        'near_stadium': _n(_near),
        'distance_km': _d(_dist),
        'check_in': _cin.text.trim().isEmpty ? '14:00' : _cin.text.trim(),
        'check_out': _cout.text.trim().isEmpty ? '11:00' : _cout.text.trim(),
        'policies': _n(_pol),
      }, id: widget.hotel?.id);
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

  InputDecoration _dec(String label, {IconData? icon}) => InputDecoration(
        labelText: label,
        labelStyle: hT(12, w: FontWeight.w600, c: HC.muted),
        prefixIcon: icon == null ? null : Icon(icon, color: HC.green, size: 19),
        filled: true,
        fillColor: HC.green.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Widget _tf(TextEditingController c, String label, {IconData? icon, TextInputType? kb, int lines = 1, bool req = false}) {
    final l = HL.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: kb,
        maxLines: lines,
        decoration: _dec(label, icon: icon),
        validator: req ? (v) => (v == null || v.trim().isEmpty) ? l.t('required') : null : null,
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 10),
        child: HSectionTitle(title: t),
      );

  Widget _thumb(Widget img, VoidCallback onRemove) => Stack(
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 84, height: 84, child: img)),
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
    final cities = kHCities.where((c) => c.country == _country).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: HC.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.hotel == null ? l.t('create_hotel') : l.t('edit_hotel'), style: hT(16, w: FontWeight.w900)),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + MediaQuery.of(context).padding.bottom),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: HC.green,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(l.t('save'), style: hT(14, c: Colors.white)),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _section(l.t('sec_info')),
            _tf(_name, l.t('f_name'), icon: Icons.hotel_rounded, req: true),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _country,
                    decoration: _dec(l.t('f_country')),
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
                    decoration: _dec(l.t('f_city')),
                    items: [for (final c in cities) DropdownMenuItem(value: c.name, child: Text(c.name, style: hT(12.5)))],
                    onChanged: (v) => setState(() => _city = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _tf(_address, l.t('f_address'), icon: Icons.place_rounded),
            Text(l.t('f_stars'), style: hT(12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (var s = 1; s <= 5; s++)
                  ChoiceChip(
                    label: Text('$s★', style: hT(12)),
                    selected: _stars == s,
                    selectedColor: HC.yellow.withOpacity(0.6),
                    onSelected: (_) => setState(() => _stars = s),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(flex: 2, child: _tf(_price, l.t('f_price'), icon: Icons.payments_rounded, kb: const TextInputType.numberWithOptions(decimal: true), req: true)),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DropdownButtonFormField<String>(
                      value: _currency,
                      decoration: _dec(l.t('f_currency')),
                      items: [for (final c in ['USD', 'KES', 'TZS', 'UGX', 'EUR']) DropdownMenuItem(value: c, child: Text(c, style: hT(12.5)))],
                      onChanged: (v) => setState(() => _currency = v ?? 'USD'),
                    ),
                  ),
                ),
              ],
            ),
            Text(l.tx('r_hint'), style: hT(10, w: FontWeight.w500, c: HC.faint, h: 1.4)),
            const SizedBox(height: 10),
            _tf(_desc, l.t('f_desc'), icon: Icons.notes_rounded, lines: 4),
            _tf(_near, l.t('f_near'), icon: Icons.stadium_rounded),
            _tf(_dist, l.t('f_distance'), icon: Icons.straighten_rounded, kb: const TextInputType.numberWithOptions(decimal: true)),
            Row(
              children: [
                Expanded(child: _tf(_cin, l.t('f_checkin'), icon: Icons.login_rounded)),
                const SizedBox(width: 10),
                Expanded(child: _tf(_cout, l.t('f_checkout'), icon: Icons.logout_rounded)),
              ],
            ),
            _tf(_pol, l.t('f_policies'), icon: Icons.policy_rounded, lines: 3),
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
            _section(l.t('amenities')),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final a in kHAmenities)
                  FilterChip(
                    avatar: Icon(a.icon, size: 15, color: HC.green),
                    label: Text(l.amenity(a), style: hT(11)),
                    selected: _amen.contains(a.key),
                    selectedColor: HC.green.withOpacity(0.18),
                    onSelected: (v) => setState(() => v ? _amen.add(a.key) : _amen.remove(a.key)),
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
                  child: SizedBox(width: 120, height: 80, child: _newCover != null ? Image.memory(_newCover!.bytes, fit: BoxFit.cover) : HImage(_cover)),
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
                for (var i = 0; i < _gallery.length; i++) _thumb(HImage(_gallery[i]), () => setState(() => _gallery.removeAt(i))),
                for (var i = 0; i < _newGallery.length; i++) _thumb(Image.memory(_newGallery[i].bytes, fit: BoxFit.cover), () => setState(() => _newGallery.removeAt(i))),
                GestureDetector(
                  onTap: () async {
                    final p = await HotelRepo.pick(multiple: true);
                    if (p.isNotEmpty) setState(() => _newGallery.addAll(p));
                  },
                  child: Container(
                    width: 84,
                    height: 84,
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
            if (widget.hotel == null) Text(l.t('pending_note'), style: hT(10.5, w: FontWeight.w600, c: HC.orange, h: 1.4)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧳 MES RÉSERVATIONS (voyageur)
// ═══════════════════════════════════════════════════════════════════════════

class HotelMyBookingsPage extends ConsumerWidget {
  const HotelMyBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = HL.of(context);
    final async = ref.watch(myBookingsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: HC.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(l.t('my_bookings_title'), style: hT(16, w: FontWeight.w900)),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: HBackground()),
          hotelUid == null
              ? Center(child: Text(l.t('login_required'), style: hT(13, w: FontWeight.w600, c: HC.muted)))
              : RefreshIndicator(
                  color: HC.green,
                  onRefresh: () async {
                    ref.invalidate(myBookingsProvider);
                    try {
                      await ref.read(myBookingsProvider.future);
                    } catch (_) {}
                  },
                  child: async.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
                    error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(20), child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(11, c: HC.red)))]),
                    data: (list) => list.isEmpty
                        ? ListView(children: [
                            const SizedBox(height: 120),
                            Center(child: Text(l.t('no_bookings'), style: hT(12.5, w: FontWeight.w600, c: HC.faint))),
                          ])
                        : ListView(
                            padding: const EdgeInsets.all(14),
                            children: [
                              for (final b in list)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: HGlass(
                                    padding: const EdgeInsets.all(13),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(child: Text(b.hotelName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(14.5, w: FontWeight.w900))),
                                            HStatusBadge(b.status),
                                          ],
                                        ),
                                        if ((b.roomName ?? '').isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          HPill(icon: Icons.bed_rounded, text: b.roomName!, color: HC.cyan),
                                        ],
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(Icons.date_range_rounded, size: 15, color: HC.green),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Text('${l.date(b.checkIn, pattern: 'd MMM')} → ${l.date(b.checkOut, pattern: 'd MMM yyyy')} · ${l.t('nights', a: {'n': '${b.nights}'})}',
                                                  style: hT(11.5, w: FontWeight.w700)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text('${l.t('guests')}: ${b.guests} · ${l.t('rooms')}: ${b.rooms}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Text(hMoney(b.totalPrice, b.currency), style: hT(16, c: HC.green, w: FontWeight.w900)),
                                            const Spacer(),
                                            TextButton(
                                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HotelDetailPage(hotelId: b.hotelId))),
                                              child: Text(l.t('view'), style: hT(11, c: HC.cyan)),
                                            ),
                                            if (b.status != 'cancelled')
                                              TextButton(
                                                onPressed: () async {
                                                  try {
                                                    await HotelRepo.setBookingStatus(b.id, 'cancelled');
                                                    ref.invalidate(myBookingsProvider);
                                                  } catch (e) {
                                                    if (context.mounted) hSnack(context, l.t('err_generic', a: {'e': '$e'}));
                                                  }
                                                },
                                                child: Text(l.t('cancel_booking'), style: hT(11, c: HC.red)),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
        ],
      ),
    );
  }
}
