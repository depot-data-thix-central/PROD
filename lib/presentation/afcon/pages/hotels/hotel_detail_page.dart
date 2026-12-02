// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_detail_page.dart
// 🏨 Détail hôtel · galerie · offres · infos pratiques · réservation
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'hotel_models.dart';
import 'hotel_repository.dart';
import 'hotel_ui.dart';

class HotelDetailPage extends ConsumerStatefulWidget {
  final String hotelId;
  const HotelDetailPage({super.key, required this.hotelId});
  @override
  ConsumerState<HotelDetailPage> createState() => _HotelDetailPageState();
}

class _HotelDetailPageState extends ConsumerState<HotelDetailPage> {
  final _pc = PageController();
  int _img = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _launch(String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) hSnack(context, HL.of(context).t('err_open'));
    } catch (_) {
      if (mounted) hSnack(context, HL.of(context).t('err_open'));
    }
  }

  String _digits(String s) => s.replaceAll(RegExp(r'[^0-9+]'), '');

  void _book(AfconHotel h, List<HotelOffer> offers, HotelOffer? initial) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(hotel: h, offers: offers, initial: initial),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final async = ref.watch(hotelProvider(widget.hotelId));
    final offersAll = ref.watch(hotelOffersProvider(widget.hotelId)).valueOrNull ?? <HotelOffer>[];
    final offers = offersAll.where((o) => o.isValidNow).toList();

    return async.when(
      loading: () => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, foregroundColor: HC.text, elevation: 0),
        body: const Center(child: CircularProgressIndicator(color: HC.green)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, foregroundColor: HC.text, elevation: 0),
        body: Center(child: Text(l.t('err_generic', a: {'e': '$e'}), style: hT(12, c: HC.red))),
      ),
      data: (h) {
        if (h == null) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(backgroundColor: Colors.white, foregroundColor: HC.text, elevation: 0),
            body: Center(child: Text(l.t('not_found'), style: hT(14))),
          );
        }
        return _content(context, l, h, offers);
      },
    );
  }

  Widget _content(BuildContext context, HL l, AfconHotel h, List<HotelOffer> offers) {
    final images = h.allImages;
    final amen = h.amenities.map(hAmenity).whereType<HAmenity>().toList();
    final mapUrl = (h.lat != null && h.lng != null)
        ? 'https://www.google.com/maps/search/?api=1&query=${h.lat},${h.lng}'
        : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${h.name} ${h.city}')}';

    Widget action(IconData i, String label, Color c, String? url) => Expanded(
          child: Opacity(
            opacity: url == null ? 0.4 : 1,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: url == null ? null : () => _launch(url),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: c.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.withOpacity(0.25)),
                ),
                child: Column(
                  children: [
                    Icon(i, color: c, size: 21),
                    const SizedBox(height: 4),
                    Text(label, style: hT(10, c: c)),
                  ],
                ),
              ),
            ),
          ),
        );

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: HC.line)),
          boxShadow: [BoxShadow(color: HC.green.withOpacity(0.10), blurRadius: 18, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.t('from'), style: hT(10, w: FontWeight.w600, c: HC.faint)),
                  Text.rich(TextSpan(children: [
                    TextSpan(text: hMoney(h.priceFrom, h.currency), style: hT(18, c: HC.green, w: FontWeight.w900)),
                    TextSpan(text: l.t('per_night'), style: hT(10.5, w: FontWeight.w600, c: HC.faint)),
                  ])),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _book(h, offers, null),
                  style: FilledButton.styleFrom(
                    backgroundColor: HC.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: Text(l.t('book_now'), style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: HBackground()),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 300,
                backgroundColor: HC.greenDeep,
                automaticallyImplyLeading: false,
                leading: Padding(
                  padding: const EdgeInsets.all(7),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withOpacity(0.92),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 18),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      images.isEmpty
                          ? const HImage(null)
                          : PageView.builder(
                              controller: _pc,
                              itemCount: images.length,
                              onPageChanged: (i) => setState(() => _img = i),
                              itemBuilder: (_, i) => HImage(images[i]),
                            ),
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0.6, 1.0],
                              colors: [Color(0x00000000), Color(0x990B4D33)],
                            ),
                          ),
                        ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < images.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                  width: i == _img ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: i == _img ? HC.yellow : Colors.white.withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          HStars(h.stars, size: 16),
                          const Spacer(),
                          if (h.isFeatured)
                            HPill(icon: Icons.local_fire_department_rounded, text: l.t('featured_badge'), color: HC.red, filled: true),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(h.name, style: hT(22, w: FontWeight.w900, h: 1.15)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: HC.green, size: 16),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text('${h.address == null || h.address!.isEmpty ? '' : '${h.address}, '}${h.city} · ${h.flag} ${l.country(h.country)}',
                                style: hT(12, w: FontWeight.w600, c: HC.muted)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (h.rating > 0)
                            HPill(
                              icon: Icons.star_rounded,
                              color: HC.green,
                              text: '${h.rating.toStringAsFixed(1)} · ${l.t('reviews', a: {'n': '${h.reviewsCount}'})}',
                            ),
                          if (h.distanceKm != null)
                            HPill(icon: Icons.stadium_rounded, color: HC.orange, text: l.t('km_stadium', a: {'n': h.distanceKm!.toStringAsFixed(1)})),
                          if ((h.nearStadium ?? '').isNotEmpty)
                            HPill(icon: Icons.sports_soccer_rounded, color: HC.cyan, text: h.nearStadium!),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          action(Icons.call_rounded, l.t('call'), HC.green, (h.phone ?? '').isEmpty ? null : 'tel:${_digits(h.phone!)}'),
                          const SizedBox(width: 8),
                          action(Icons.chat_rounded, l.t('whatsapp'), const Color(0xFF1FA855),
                              (h.whatsapp ?? '').isEmpty ? null : 'https://wa.me/${_digits(h.whatsapp!).replaceAll('+', '')}'),
                          const SizedBox(width: 8),
                          action(Icons.mail_rounded, l.t('email'), HC.cyan, (h.email ?? '').isEmpty ? null : 'mailto:${h.email}'),
                          const SizedBox(width: 8),
                          action(Icons.map_rounded, l.t('map'), HC.orange, mapUrl),
                        ],
                      ),
                      if ((h.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 20),
                        HSectionTitle(title: l.t('about')),
                        const SizedBox(height: 8),
                        Text(h.description!, style: hT(12.5, w: FontWeight.w500, c: HC.muted, h: 1.55)),
                      ],
                      if (amen.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        HSectionTitle(title: l.t('equipment')),
                        const SizedBox(height: 10),
                        HGlass(
                          radius: 20,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final a in amen)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: HC.green.withOpacity(0.07),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(a.icon, color: HC.green, size: 15),
                                      const SizedBox(width: 6),
                                      Text(l.amenity(a), style: hT(11, c: HC.text)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      HSectionTitle(title: l.t('offers_title')),
                      const SizedBox(height: 10),
                      if (offers.isEmpty)
                        HGlass(child: SizedBox(width: double.infinity, child: Text(l.t('no_offers'), style: hT(12, w: FontWeight.w600, c: HC.faint))))
                      else
                        for (final o in offers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OfferTile(offer: o, currency: h.currency, l: l, onBook: () => _book(h, offers, o)),
                          ),
                      const SizedBox(height: 8),
                      HSectionTitle(title: l.t('practical')),
                      const SizedBox(height: 10),
                      HGlass(
                        radius: 20,
                        child: Column(
                          children: [
                            _InfoRow(Icons.login_rounded, l.t('checkin'), h.checkIn),
                            _InfoRow(Icons.logout_rounded, l.t('checkout'), h.checkOut),
                            if ((h.address ?? '').isNotEmpty) _InfoRow(Icons.place_rounded, l.t('address'), h.address!),
                            if (h.distanceKm != null)
                              _InfoRow(Icons.stadium_rounded, l.t('near_stadium'),
                                  '${h.nearStadium ?? ''} · ${l.t('km_stadium', a: {'n': h.distanceKm!.toStringAsFixed(1)})}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      HSectionTitle(title: l.t('tips_title')),
                      const SizedBox(height: 10),
                      HGlass(
                        radius: 20,
                        tint: const Color(0xCCFFF9DB),
                        border: HC.yellow.withOpacity(0.7),
                        child: Column(
                          children: [
                            for (final k in ['tip1', 'tip2', 'tip3'])
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.lightbulb_rounded, color: HC.orange, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(l.t(k), style: hT(11.5, w: FontWeight.w600, c: HC.muted, h: 1.4))),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if ((h.policies ?? '').isNotEmpty) ...[
                        const SizedBox(height: 20),
                        HSectionTitle(title: l.t('policies')),
                        const SizedBox(height: 8),
                        Text(h.policies!, style: hT(12, w: FontWeight.w500, c: HC.muted, h: 1.5)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: HC.green, size: 18),
          const SizedBox(width: 10),
          SizedBox(width: 82, child: Text(label, style: hT(11.5, c: HC.muted))),
          Expanded(child: Text(value, style: hT(12, w: FontWeight.w700))),
        ],
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  final HotelOffer offer;
  final String currency;
  final HL l;
  final VoidCallback onBook;
  const _OfferTile({required this.offer, required this.currency, required this.l, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final incl = offer.includes.map(hAmenity).whereType<HAmenity>().toList();
    return HGlass(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((offer.imageUrl ?? '').isNotEmpty)
            SizedBox(
              height: 130,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                    child: HImage(offer.imageUrl),
                  ),
                  if (offer.discountPercent > 0)
                    PositionedDirectional(top: 10, start: 10, child: HPill(text: '-${offer.discountPercent}%', color: HC.red, filled: true)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(offer.title, style: hT(14, w: FontWeight.w900))),
                    if ((offer.imageUrl ?? '').isEmpty && offer.discountPercent > 0)
                      HPill(text: '-${offer.discountPercent}%', color: HC.red, filled: true),
                  ],
                ),
                if ((offer.roomType ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(offer.roomType!, style: hT(11, w: FontWeight.w600, c: HC.muted)),
                ],
                if ((offer.description ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(offer.description!, style: hT(11.5, w: FontWeight.w500, c: HC.muted, h: 1.4)),
                ],
                if (incl.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final a in incl) HPill(icon: a.icon, text: l.amenity(a), color: HC.green)],
                  ),
                ],
                if (offer.validTo != null) ...[
                  const SizedBox(height: 8),
                  Text(l.t('valid_until', a: {'d': l.date(offer.validTo!)}), style: hT(10.5, w: FontWeight.w600, c: HC.orange)),
                ],
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(hMoney(offer.finalPrice, currency), style: hT(18, c: HC.green, w: FontWeight.w900)),
                    Text(l.t('per_night'), style: hT(10.5, w: FontWeight.w600, c: HC.faint)),
                    const SizedBox(width: 8),
                    if (offer.discountPercent > 0)
                      Text(hMoney(offer.pricePerNight, currency),
                          style: hT(11.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
                    const Spacer(),
                    FilledButton(
                      onPressed: onBook,
                      style: FilledButton.styleFrom(
                        backgroundColor: HC.green,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l.t('book_offer'), style: hT(11, c: Colors.white)),
                    ),
                  ],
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
// 🧾 FEUILLE DE RÉSERVATION
// ═══════════════════════════════════════════════════════════════════════════

class _BookingSheet extends ConsumerStatefulWidget {
  final AfconHotel hotel;
  final List<HotelOffer> offers;
  final HotelOffer? initial;
  const _BookingSheet({required this.hotel, required this.offers, required this.initial});
  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController(text: hotelUserEmail ?? '');
  final _notes = TextEditingController();
  HotelOffer? _offer;
  DateTimeRange? _range;
  int _guests = 2;
  int _rooms = 1;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _offer = widget.initial;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  double get _rate => _offer?.finalPrice ?? widget.hotel.priceFrom;
  int get _nights => _range == null ? 0 : _range!.end.difference(_range!.start).inDays;
  double get _total => _rate * _nights * _rooms;

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final afcon = DateTime(2027, 6, 19);
    final defStart = afcon.isBefore(today) ? today : afcon;
    final r = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(2027, 12, 31),
      initialDateRange: _range ?? DateTimeRange(start: defStart, end: defStart.add(const Duration(days: 3))),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(primary: HC.green, onPrimary: Colors.white, onSurface: HC.text),
        ),
        child: child!,
      ),
    );
    if (r != null) setState(() => _range = r);
  }

  Future<void> _submit() async {
    final l = HL.of(context);
    if (hotelUid == null) {
      hSnack(context, l.t('login_required'));
      return;
    }
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || _range == null) {
      hSnack(context, l.t('fill_required'));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final fmt = DateFormat('yyyy-MM-dd');
    setState(() => _sending = true);
    try {
      await HotelRepo.createBooking({
        'hotel_id': widget.hotel.id,
        'offer_id': _offer?.id,
        'guest_name': _name.text.trim(),
        'guest_phone': _phone.text.trim(),
        'guest_email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'check_in': fmt.format(_range!.start),
        'check_out': fmt.format(_range!.end),
        'guests': _guests,
        'rooms': _rooms,
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        'total_price': _total,
        'currency': widget.hotel.currency,
      });
      ref.invalidate(myBookingsProvider);
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.t('book_sent'))));
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      hSnack(context, l.t('err_generic', a: {'e': '$e'}));
    }
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: hT(12, w: FontWeight.w600, c: HC.muted),
        prefixIcon: Icon(icon, color: HC.green, size: 19),
        filled: true,
        fillColor: HC.green.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final h = widget.hotel;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.t('book_title'), style: hT(17, w: FontWeight.w900)),
              Text(h.name, style: hT(12, w: FontWeight.w600, c: HC.muted)),
              if (widget.offers.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(l.t('rate'), style: hT(12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: Text(l.t('standard_rate'), style: hT(11)),
                      selected: _offer == null,
                      selectedColor: HC.green.withOpacity(0.18),
                      onSelected: (_) => setState(() => _offer = null),
                    ),
                    for (final o in widget.offers)
                      ChoiceChip(
                        label: Text('${o.title} · ${hMoney(o.finalPrice, h.currency)}', style: hT(11)),
                        selected: _offer?.id == o.id,
                        selectedColor: HC.green.withOpacity(0.18),
                        onSelected: (_) => setState(() => _offer = o),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDates,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(color: HC.green.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range_rounded, color: HC.green, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _range == null ? l.t('select_dates') : '${l.date(_range!.start)}  →  ${l.date(_range!.end)}',
                          style: hT(12.5, w: FontWeight.w700, c: _range == null ? HC.muted : HC.text),
                        ),
                      ),
                      if (_range != null) HPill(text: l.t('nights', a: {'n': '$_nights'}), color: HC.green),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              HCounter(label: l.t('guests'), value: _guests, max: 20, onChanged: (v) => setState(() => _guests = v)),
              HCounter(label: l.t('rooms'), value: _rooms, max: 10, onChanged: (v) => setState(() => _rooms = v)),
              const SizedBox(height: 6),
              TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: _dec(l.t('full_name'), Icons.person_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: _dec(l.t('phone'), Icons.phone_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: _dec(l.t('email_opt'), Icons.mail_rounded)),
              const SizedBox(height: 10),
              TextField(controller: _notes, maxLines: 2, decoration: _dec(l.t('notes_opt'), Icons.edit_note_rounded)),
              const SizedBox(height: 14),
              HGlass(
                radius: 18,
                tint: HC.green.withOpacity(0.07),
                border: HC.green.withOpacity(0.2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.t('total'), style: hT(11, w: FontWeight.w600, c: HC.muted)),
                          if (_range != null)
                            Text('${hMoney(_rate, h.currency)} × ${l.t('nights', a: {'n': '$_nights'})} × $_rooms',
                                style: hT(10, w: FontWeight.w500, c: HC.faint)),
                        ],
                      ),
                    ),
                    Text(_range == null ? '—' : hMoney(_total, h.currency), style: hT(20, c: HC.green, w: FontWeight.w900)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(l.t('pay_note'), style: hT(10, w: FontWeight.w500, c: HC.faint, h: 1.4)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _sending
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          _submit();
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: HC.green,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _sending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(l.t('confirm_booking'), style: hT(13.5, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
