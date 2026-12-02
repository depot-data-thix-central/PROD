// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/hotels/hotel_detail_page.dart  (v2)
// 🏨 Détail hôtel · CHAMBRES (photos, promo) · offres · infos · réservation
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'hotel_extra.dart';
import 'hotel_models.dart';
import 'hotel_repository.dart';
import 'hotel_ui.dart';

class HotelDetailPage extends ConsumerStatefulWidget {
  final String hotelId;
  final String? focusRoomId;
  const HotelDetailPage({super.key, required this.hotelId, this.focusRoomId});
  @override
  ConsumerState<HotelDetailPage> createState() => _HotelDetailPageState();
}

class _HotelDetailPageState extends ConsumerState<HotelDetailPage> {
  final _pc = PageController();
  final _focusKey = GlobalKey();
  int _img = 0;
  bool _scrolled = false;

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

  void _book(AfconHotel h, List<HotelRoom> rooms, List<HotelOffer> offers, {HotelRoom? room, HotelOffer? offer}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(hotel: h, rooms: rooms, offers: offers, initialRoom: room, initialOffer: offer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = HL.of(context);
    final async = ref.watch(hotelProvider(widget.hotelId));
    final offers = (ref.watch(hotelOffersProvider(widget.hotelId)).valueOrNull ?? <HotelOffer>[]).where((o) => o.isValidNow).toList();
    final rooms = (ref.watch(hotelRoomsProvider(widget.hotelId)).valueOrNull ?? <HotelRoom>[]).where((r) => r.isActive).toList()
      ..sort((a, b) => a.finalPrice.compareTo(b.finalPrice));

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
        return _content(context, l, h, rooms, offers);
      },
    );
  }

  Widget _content(BuildContext context, HL l, AfconHotel h, List<HotelRoom> rooms, List<HotelOffer> offers) {
    final images = h.allImages;
    final amen = h.amenities.map(hAmenityX).whereType<HAmenity>().toList();
    final mapUrl = (h.lat != null && h.lng != null)
        ? 'https://www.google.com/maps/search/?api=1&query=${h.lat},${h.lng}'
        : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${h.name} ${h.city}')}';

    if (!_scrolled && widget.focusRoomId != null && rooms.any((r) => r.id == widget.focusRoomId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _focusKey.currentContext;
        if (c != null && mounted && !_scrolled) {
          _scrolled = true;
          Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic, alignment: 0.15);
        }
      });
    }

    Widget action(IconData i, String label, Color c, String? url) => Expanded(
          child: Opacity(
            opacity: url == null ? 0.4 : 1,
            child: HPress(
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
                  onPressed: () => _book(h, rooms, offers),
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
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Center(child: HAdminFlags(isRoom: false, id: h.id, spotlight: h.isSpotlight, topBooked: h.isTopBooked)),
                  ),
                ],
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
                                  duration: const Duration(milliseconds: 220),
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
                          if (h.isTopBooked) ...[
                            HPill(icon: Icons.local_fire_department_rounded, text: l.tx('cat_top'), color: HC.orange, filled: true),
                            const SizedBox(width: 6),
                          ],
                          if (h.isSpotlight) HPill(icon: Icons.star_rounded, text: l.tx('cat_spot'), color: HC.red, filled: true),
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
                            HPill(icon: Icons.star_rounded, color: HC.green, text: '${h.rating.toStringAsFixed(1)} · ${l.t('reviews', a: {'n': '${h.reviewsCount}'})}'),
                          if (h.distanceKm != null)
                            HPill(icon: Icons.stadium_rounded, color: HC.orange, text: l.t('km_stadium', a: {'n': h.distanceKm!.toStringAsFixed(1)})),
                          if ((h.nearStadium ?? '').isNotEmpty) HPill(icon: Icons.sports_soccer_rounded, color: HC.cyan, text: h.nearStadium!),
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
                                  decoration: BoxDecoration(color: HC.green.withOpacity(0.07), borderRadius: BorderRadius.circular(14)),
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
                      HSectionTitle(title: l.tx('rooms_title')),
                      const SizedBox(height: 10),
                      if (rooms.isEmpty)
                        HGlass(child: SizedBox(width: double.infinity, child: Text(l.tx('no_rooms_hotel'), style: hT(12, w: FontWeight.w600, c: HC.faint))))
                      else
                        for (var i = 0; i < rooms.length; i++)
                          HReveal(
                            index: i,
                            child: Padding(
                              key: rooms[i].id == widget.focusRoomId ? _focusKey : null,
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _RoomTile(
                                room: rooms[i],
                                hotel: h,
                                l: l,
                                focused: rooms[i].id == widget.focusRoomId,
                                onBook: () => _book(h, rooms, offers, room: rooms[i]),
                              ),
                            ),
                          ),
                      if (offers.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        HSectionTitle(title: l.t('offers_title')),
                        const SizedBox(height: 10),
                        for (final o in offers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OfferTile(offer: o, currency: h.currency, l: l, onBook: () => _book(h, rooms, offers, offer: o)),
                          ),
                      ],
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
                              _InfoRow(Icons.stadium_rounded, l.t('near_stadium'), '${h.nearStadium ?? ''} · ${l.t('km_stadium', a: {'n': h.distanceKm!.toStringAsFixed(1)})}'),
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

// ═══════════════════════════════════════════════════════════════════════════
// 🛏️ CARTE CHAMBRE
// ═══════════════════════════════════════════════════════════════════════════

class _RoomTile extends StatefulWidget {
  final HotelRoom room;
  final AfconHotel hotel;
  final HL l;
  final bool focused;
  final VoidCallback onBook;
  const _RoomTile({required this.room, required this.hotel, required this.l, required this.focused, required this.onBook});
  @override
  State<_RoomTile> createState() => _RoomTileState();
}

class _RoomTileState extends State<_RoomTile> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    final l = widget.l;
    final cur = widget.hotel.currency;
    final amen = r.amenities.map(hAmenityX).whereType<HAmenity>().toList();
    final left = r.promoDaysLeft;

    return HGlass(
      padding: EdgeInsets.zero,
      border: widget.focused ? HC.green : HC.glassBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 176,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                  child: r.images.isEmpty
                      ? HImage(widget.hotel.coverUrl, icon: Icons.bed_rounded)
                      : PageView.builder(
                          controller: _pc,
                          itemCount: r.images.length,
                          onPageChanged: (i) => setState(() => _i = i),
                          itemBuilder: (_, i) => HImage(r.images[i], icon: Icons.bed_rounded),
                        ),
                ),
                if (r.isPromo)
                  PositionedDirectional(top: 10, start: 10, child: HPulse(child: HPill(text: '-${r.discountPercent}%', color: HC.red, filled: true))),
                if (r.isTopBooked)
                  PositionedDirectional(top: 10, end: 10, child: HPill(icon: Icons.local_fire_department_rounded, text: l.tx('cat_top'), color: HC.orange, filled: true)),
                if (r.images.length > 1)
                  PositionedDirectional(
                    bottom: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), borderRadius: BorderRadius.circular(10)),
                      child: Text('${_i + 1}/${r.images.length}', style: hT(10, c: Colors.white)),
                    ),
                  ),
                PositionedDirectional(
                  bottom: 8,
                  end: 8,
                  child: HAdminFlags(isRoom: true, id: r.id, spotlight: r.isSpotlight, topBooked: r.isTopBooked, size: 30),
                ),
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
                    Expanded(child: Text(r.name, style: hT(15, w: FontWeight.w900))),
                    if (widget.focused) HPill(icon: Icons.check_circle_rounded, text: l.tx('room_selected'), color: HC.green),
                  ],
                ),
                if ((r.roomType ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(r.roomType!, style: hT(11, w: FontWeight.w600, c: HC.muted)),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    HPill(icon: Icons.person_rounded, text: l.tx('sleeps', a: {'n': '${r.capacity}'}), color: HC.cyan),
                    if ((r.beds ?? '').isNotEmpty) HPill(icon: Icons.bed_rounded, text: r.beds!, color: HC.green),
                    if (r.sizeM2 != null) HPill(icon: Icons.square_foot_rounded, text: l.tx('sqm', a: {'n': '${r.sizeM2}'}), color: HC.orange),
                  ],
                ),
                if ((r.description ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(r.description!, style: hT(11.5, w: FontWeight.w500, c: HC.muted, h: 1.4)),
                ],
                if (amen.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final a in amen) HPill(icon: a.icon, text: l.amenity(a), color: HC.green)],
                  ),
                ],
                if (left != null) ...[
                  const SizedBox(height: 8),
                  Text(left <= 0 ? l.tx('promo_last') : l.tx('promo_left', a: {'n': '$left'}), style: hT(10.5, w: FontWeight.w700, c: HC.red)),
                ],
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(hMoney(r.finalPrice, cur), style: hT(19, c: HC.green, w: FontWeight.w900)),
                    Text(l.t('per_night'), style: hT(10.5, w: FontWeight.w600, c: HC.faint)),
                    const SizedBox(width: 8),
                    if (r.isPromo) Text(hMoney(r.pricePerNight, cur), style: hT(11.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
                    const Spacer(),
                    FilledButton(
                      onPressed: widget.onBook,
                      style: FilledButton.styleFrom(
                        backgroundColor: HC.green,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l.t('book_now'), style: hT(11.5, c: Colors.white)),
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

class _OfferTile extends StatelessWidget {
  final HotelOffer offer;
  final String currency;
  final HL l;
  final VoidCallback onBook;
  const _OfferTile({required this.offer, required this.currency, required this.l, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final incl = offer.includes.map(hAmenityX).whereType<HAmenity>().toList();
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
                  ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(21)), child: HImage(offer.imageUrl)),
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
                    if ((offer.imageUrl ?? '').isEmpty && offer.discountPercent > 0) HPill(text: '-${offer.discountPercent}%', color: HC.red, filled: true),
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
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final a in incl) HPill(icon: a.icon, text: l.amenity(a), color: HC.green)]),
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
                      Text(hMoney(offer.pricePerNight, currency), style: hT(11.5, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)),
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
// 🧾 FEUILLE DE RÉSERVATION (chambre ou offre)
// ═══════════════════════════════════════════════════════════════════════════

class _BookingSheet extends ConsumerStatefulWidget {
  final AfconHotel hotel;
  final List<HotelRoom> rooms;
  final List<HotelOffer> offers;
  final HotelRoom? initialRoom;
  final HotelOffer? initialOffer;
  const _BookingSheet({required this.hotel, required this.rooms, required this.offers, this.initialRoom, this.initialOffer});
  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController(text: hotelUserEmail ?? '');
  final _notes = TextEditingController();
  HotelRoom? _room;
  HotelOffer? _offer;
  DateTimeRange? _range;
  int _guests = 2;
  int _rooms = 1;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom ?? (widget.initialOffer == null && widget.rooms.isNotEmpty ? widget.rooms.first : null);
    _offer = widget.initialRoom == null ? widget.initialOffer : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  double get _rate => _room?.finalPrice ?? _offer?.finalPrice ?? widget.hotel.priceFrom;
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
        data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: HC.green, onPrimary: Colors.white, onSurface: HC.text)),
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
    if (_room != null && _guests > _room!.capacity * _rooms) {
      hSnack(context, l.tx('too_many_guests', a: {'n': '${_room!.capacity}'}));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final fmt = DateFormat('yyyy-MM-dd');
    setState(() => _sending = true);
    try {
      await HotelRepo.createBooking({
        'hotel_id': widget.hotel.id,
        'room_id': _room?.id,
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
              if (widget.rooms.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(l.tx('choose_room'), style: hT(12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final r in widget.rooms)
                      ChoiceChip(
                        avatar: Icon(Icons.bed_rounded, size: 15, color: _room?.id == r.id ? HC.green : HC.muted),
                        label: Text('${r.name} · ${hMoney(r.finalPrice, h.currency)}', style: hT(11)),
                        selected: _room?.id == r.id,
                        selectedColor: HC.green.withOpacity(0.18),
                        onSelected: (_) => setState(() {
                          _room = r;
                          _offer = null;
                        }),
                      ),
                  ],
                ),
              ],
              if (widget.offers.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(l.t('offers_title'), style: hT(12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (widget.rooms.isEmpty)
                      ChoiceChip(
                        label: Text(l.t('standard_rate'), style: hT(11)),
                        selected: _offer == null && _room == null,
                        selectedColor: HC.green.withOpacity(0.18),
                        onSelected: (_) => setState(() {
                          _offer = null;
                          _room = null;
                        }),
                      ),
                    for (final o in widget.offers)
                      ChoiceChip(
                        label: Text('${o.title} · ${hMoney(o.finalPrice, h.currency)}', style: hT(11)),
                        selected: _offer?.id == o.id,
                        selectedColor: HC.green.withOpacity(0.18),
                        onSelected: (_) => setState(() {
                          _offer = o;
                          _room = null;
                        }),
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
              HCounter(label: l.t('guests'), value: _guests, max: 40, onChanged: (v) => setState(() => _guests = v)),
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
                            Text('${hMoney(_rate, h.currency)} × ${l.t('nights', a: {'n': '$_nights'})} × $_rooms', style: hT(10, w: FontWeight.w500, c: HC.faint)),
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
