// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_detail_page.dart
// 🔎 Détail Site / Circuit / Activité / Guide / Agence + réservation
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_ui.dart';
import 'tourism_models.dart';
import 'tourism_repository.dart';
import 'tourism_ui.dart';

class TourismDetailPage extends ConsumerStatefulWidget {
  final TKind kind;
  final String id;
  const TourismDetailPage({super.key, required this.kind, required this.id});
  @override
  ConsumerState<TourismDetailPage> createState() => _TourismDetailPageState();
}

class _TourismDetailPageState extends ConsumerState<TourismDetailPage> {
  final _pc = PageController();
  int _page = 0;
  
  // ✅ Remplacé Row par TRow
  TRow? _guide; // guide choisi pour la réservation

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _push(Widget p) => Navigator.push(context, MaterialPageRoute(builder: (_) => p));

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final async = ref.watch(tourismRowProvider((widget.kind, widget.id)));
    return Scaffold(
      backgroundColor: Colors.white,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
        error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('$e', textAlign: TextAlign.center, style: hT(12, c: HC.red)))),
        data: (m) => _body(context, m, l),
      ),
    );
  }

  // ✅ Remplacé Row par TRow
  Widget _body(BuildContext context, TRow m, TL l) {
    final k = widget.kind;
    final title = tS(m, k.nameCol);
    final gallery = <String>[
      if (tS(m, k.imageCol).isNotEmpty) tS(m, k.imageCol),
      if (k == TKind.agency && tS(m, 'cover_url').isNotEmpty) tS(m, 'cover_url'),
      ...tList(m, 'gallery'),
    ];
    final price = switch (k) {
      TKind.guide => tD(m, 'price_per_day'),
      TKind.agency || TKind.video => 0.0,
      _ => tD(m, 'price_usd'),
    };
    final disc = tI(m, 'discount');
    final old = disc > 0 && disc < 100 && price > 0 ? price * 100 / (100 - disc) : null;
    final video = k == TKind.video ? tS(m, 'url') : tS(m, 'video_url');
    final cat = ref.watch(tourismCatalogProvider).valueOrNull;
    final bookable = k != TKind.agency && k != TKind.video;

    // Guides proposés (même ville)
    final cities = switch (k) {
      TKind.circuit => tList(m, 'cities'),
      _ => [tS(m, 'city')].where((e) => e.isNotEmpty).toList(),
    };
    final guides = (k == TKind.site || k == TKind.circuit || k == TKind.activity) && cat != null
        ? cat.guides.where((g) => g.cities.any((c) => cities.map((x) => x.toLowerCase()).contains(c.toLowerCase()))).toList()
        : <TItem>[];

    // Circuits d'une agence
    final agencyCircuits = k == TKind.agency && cat != null
        ? cat.circuits.where((c) => tS(c.raw, 'agency_name').toLowerCase() == title.toLowerCase()).toList()
        : <TItem>[];

    final phone = tS(m, 'phone');
    final wa = tS(m, 'whatsapp').isNotEmpty ? tS(m, 'whatsapp') : phone;

    return Stack(children: [
      CustomScrollView(
        slivers: [
          // ─── Galerie ───
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            backgroundColor: HC.green,
            automaticallyImplyLeading: false,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: GestureDetector(
                onTap: () => Navigator.maybePop(context),
                child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new_rounded, color: HC.text, size: 18)),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                gallery.isEmpty
                    ? Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [tKindColor(k).withOpacity(0.6), HC.greenDeep])), child: Icon(tKindIcon(k), color: Colors.white54, size: 90))
                    : PageView.builder(
                        controller: _pc,
                        itemCount: gallery.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (_, i) => HImage(gallery[i], icon: tKindIcon(k)),
                      ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.5, 1.0], colors: [Color(0x00000000), Color(0xCC0B4D33)])),
                  ),
                ),
                if (gallery.length > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < gallery.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == _page ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(color: i == _page ? HC.yellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3)),
                        ),
                    ]),
                  ),
                if (video.isNotEmpty)
                  PositionedDirectional(
                    end: 14,
                    bottom: 34,
                    child: GestureDetector(
                      onTap: () => tOpenUrl(context, video),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: HC.red, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: HC.red.withOpacity(0.4), blurRadius: 14)]),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 4),
                          Text(l.t('d_video'), style: hT(11, c: Colors.white)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, bookable ? 120 : 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Titre + note
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (k == TKind.guide || k == TKind.agency)
                    Padding(padding: const EdgeInsets.only(right: 6, top: 2), child: tB(m, 'verified') ? const Icon(Icons.verified_rounded, color: HC.cyan, size: 22) : const SizedBox.shrink()),
                  Expanded(child: Text(title, style: hT(22, w: FontWeight.w900, h: 1.1))),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  TStars(rating: tD(m, 'rating'), reviews: tI(m, 'reviews_count')),
                  HPill(icon: tKindIcon(k), text: l.t('k_${k.name}'), color: tKindColor(k), filled: true),
                  if (tS(m, 'category').isNotEmpty) HPill(text: l.label(tS(m, 'category')), color: HC.green),
                  if (tS(m, 'city').isNotEmpty) HPill(icon: Icons.place_rounded, text: [tS(m, 'city'), tS(m, 'country')].where((e) => e.isNotEmpty).join(', '), color: HC.orange),
                  if (k == TKind.circuit && tI(m, 'days') > 0) HPill(icon: Icons.calendar_month_rounded, text: l.t('days_short', a: {'n': '${tI(m, 'days')}'}), color: HC.orange),
                  if (tD(m, 'duration_h') > 0) HPill(icon: Icons.schedule_rounded, text: l.t('hours_short', a: {'n': tD(m, 'duration_h').toStringAsFixed(tD(m, 'duration_h') % 1 == 0 ? 0 : 1)}), color: HC.cyan),
                  if (k == TKind.circuit && tI(m, 'max_people') > 0) HPill(icon: Icons.groups_rounded, text: l.t('d_max', a: {'n': '${tI(m, 'max_people')}'}), color: HC.greenDeep),
                  if (k == TKind.guide && tI(m, 'experience_years') > 0) HPill(icon: Icons.workspace_premium_rounded, text: l.t('d_exp', a: {'n': '${tI(m, 'experience_years')}'}), color: HC.orange),
                ]),

                // Prix
                if (price > 0) ...[
                  const SizedBox(height: 14),
                  HGlass(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Text(l.t('from'), style: hT(11, w: FontWeight.w600, c: HC.faint)),
                      const SizedBox(width: 8),
                      if (old != null) ...[Text(hMoney(old, 'USD'), style: hT(12, w: FontWeight.w600, c: HC.faint, d: TextDecoration.lineThrough)), const SizedBox(width: 8)],
                      Text(hMoney(price, 'USD'), style: hT(22, c: HC.green, w: FontWeight.w900)),
                      Text(l.t(k == TKind.guide ? 'per_day' : 'per_pers'), style: hT(11, w: FontWeight.w600, c: HC.faint)),
                      const Spacer(),
                      if (disc > 0) HPill(text: '-$disc%', color: HC.red, filled: true),
                    ]),
                  ),
                ],

                // Description
                if (tS(m, k == TKind.guide ? 'bio' : 'description').isNotEmpty) ...[
                  _h(l.t('d_about')),
                  Text(tS(m, k == TKind.guide ? 'bio' : 'description'), style: hT(12.5, w: FontWeight.w500, c: HC.muted, h: 1.55)),
                ],

                // Guide : langues / spécialités / villes
                if (k == TKind.guide) ...[
                  _chipsBlock(l.t('d_langs'), tList(m, 'languages'), HC.cyan, raw: true),
                  _chipsBlock(l.t('d_specs'), tList(m, 'specialties'), HC.green, l: l),
                  _chipsBlock(l.t('d_cities'), tList(m, 'cities'), HC.orange, raw: true),
                ],

                // Circuit : étapes + inclus
                if (k == TKind.circuit && tList(m, 'stops').isNotEmpty) ...[
                  _h(l.t('d_stops')),
                  for (var i = 0; i < tList(m, 'stops').length; i++) _stop(i, tList(m, 'stops')[i], i == tList(m, 'stops').length - 1),
                ],
                if (k == TKind.circuit && tList(m, 'includes').isNotEmpty) ...[
                  _h(l.t('d_includes')),
                  for (final s in tList(m, 'includes'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [const Icon(Icons.check_circle_rounded, color: HC.green, size: 17), const SizedBox(width: 8), Expanded(child: Text(s, style: hT(12, w: FontWeight.w600, c: HC.muted)))]),
                    ),
                ],

                // Site : conseils + carte
                if (tS(m, 'tips').isNotEmpty) ...[
                  _h(l.t('d_tips')),
                  HGlass(
                    radius: 16,
                    tint: const Color(0xCCFFF9DB),
                    border: HC.yellow.withOpacity(0.7),
                    padding: const EdgeInsets.all(12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.lightbulb_rounded, color: HC.orange, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(tS(m, 'tips'), style: hT(11.5, w: FontWeight.w600, c: HC.muted, h: 1.5))),
                    ]),
                  ),
                ],
                if (m['lat'] != null && m['lng'] != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => tOpenUrl(context, 'https://www.google.com/maps/search/?api=1&query=${m['lat']},${m['lng']}'),
                    style: OutlinedButton.styleFrom(foregroundColor: HC.green, side: BorderSide(color: HC.green.withOpacity(0.45)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    icon: const Icon(Icons.map_rounded, size: 18),
                    label: Text(l.t('d_map'), style: hT(12, c: HC.green)),
                  ),
                ],

                // Guides disponibles
                if (guides.isNotEmpty) ...[
                  _h(l.t('d_guides')),
                  Text(l.t('d_guides_sub'), style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: guides.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return _guidePick(null, l.t('d_no_guide'), '', _guide == null, () => setState(() => _guide = null), onOpen: null);
                        }
                        final g = guides[i - 1];
                        return _guidePick(g, g.title, '${hMoney(g.price, 'USD')}${l.t('per_day')}', _guide?['id'] == g.id, () => setState(() => _guide = g.raw),
                            onOpen: () => _push(TourismDetailPage(kind: TKind.guide, id: g.id)));
                      },
                    ),
                  ),
                ],

                // Contact
                if (phone.isNotEmpty || tS(m, 'email').isNotEmpty || tS(m, 'website').isNotEmpty) ...[
                  _h(l.t('d_contact')),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (wa.isNotEmpty) _contactBtn(Icons.chat_rounded, l.t('d_whatsapp'), const Color(0xFF25D366), () => tWhatsApp(context, wa)),
                    if (phone.isNotEmpty) _contactBtn(Icons.call_rounded, l.t('d_call'), HC.green, () => tCall(phone)),
                    if (tS(m, 'website').isNotEmpty) _contactBtn(Icons.language_rounded, l.t('d_website'), HC.cyan, () => tOpenUrl(context, tS(m, 'website'))),
                    if (tS(m, 'email').isNotEmpty) _contactBtn(Icons.mail_rounded, 'Email', HC.orange, () => tOpenUrl(context, 'mailto:${tS(m, 'email')}')),
                  ]),
                ],

                // Circuits de l'agence
                if (agencyCircuits.isNotEmpty) ...[
                  _h(l.t('d_circuits')),
                  for (final c in agencyCircuits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: () => _push(TourismDetailPage(kind: TKind.circuit, id: c.id)),
                        child: HGlass(
                          radius: 18,
                          padding: const EdgeInsets.all(10),
                          child: Row(children: [
                            ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 64, height: 64, child: HImage(c.image, icon: Icons.route_rounded))),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900)),
                              Text(c.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: HC.muted)),
                              Text(hMoney(c.price, 'USD'), style: hT(12.5, c: HC.green, w: FontWeight.w900)),
                            ])),
                            const Icon(Icons.chevron_right_rounded, color: HC.faint),
                          ]),
                        ),
                      ),
                    ),
                ],
              ]),
            ),
          ),
        ],
      ),

      // ─── Barre de réservation ───
      if (bookable)
        Positioned(
          left: 14,
          right: 14,
          bottom: 0,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 10),
            child: HGlass(
              radius: 24,
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    if (_guide != null) Text('${l.t('d_selected')} : ${tS(_guide!, 'name')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(9.5, w: FontWeight.w700, c: HC.cyan)),
                    Text.rich(TextSpan(children: [
                      TextSpan(text: hMoney(price, 'USD'), style: hT(18, c: HC.green, w: FontWeight.w900)),
                      TextSpan(text: l.t(k == TKind.guide ? 'per_day' : 'per_pers'), style: hT(10, w: FontWeight.w600, c: HC.faint)),
                    ])),
                  ]),
                ),
                FilledButton(
                  onPressed: () => _openBooking(m, l),
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                  child: Text(l.t(k == TKind.guide ? 'd_book_guide' : 'd_book'), style: hT(12.5, c: Colors.white)),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }

  // ─── Petits blocs ───
  Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 20, bottom: 8), child: Text(t, style: hT(15, w: FontWeight.w900)));

  Widget _chipsBlock(String title, List<String> items, Color c, {bool raw = false, TL? l}) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _h(title),
      Wrap(spacing: 6, runSpacing: 6, children: [for (final s in items) HPill(text: raw ? s : (l?.label(s) ?? s), color: c)]),
    ]);
  }

  Widget _stop(int i, String text, bool last) {
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 30,
          child: Column(children: [
            Container(width: 26, height: 26, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [HC.lime, HC.green])), child: Center(child: Text('${i + 1}', style: hT(11, c: Colors.white)))),
            if (!last) Expanded(child: Container(width: 2, color: HC.green.withOpacity(0.25))),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 3, bottom: 14), child: Text(text, style: hT(12.5, w: FontWeight.w700, h: 1.35)))),
      ]),
    );
  }

  Widget _contactBtn(IconData icon, String label, Color c, VoidCallback onTap) {
    return Material(
      color: c,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: Colors.white, size: 17), const SizedBox(width: 6), Text(label, style: hT(11.5, c: Colors.white))]),
        ),
      ),
    );
  }

  Widget _guidePick(TItem? g, String name, String price, bool selected, VoidCallback onSelect, {VoidCallback? onOpen}) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onSelect();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 116,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? HC.cyan.withOpacity(0.12) : Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? HC.cyan : HC.green.withOpacity(0.2), width: selected ? 2 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          GestureDetector(
            onTap: onOpen,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(shape: BoxShape.circle, color: HC.green.withOpacity(0.08)),
              child: g == null ? const Icon(Icons.person_off_rounded, color: HC.faint) : ClipOval(child: HImage(g.image, icon: Icons.person_rounded)),
            ),
          ),
          const SizedBox(height: 6),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: hT(11, w: FontWeight.w900)),
          if (price.isNotEmpty) Text(price, maxLines: 1, style: hT(10, c: HC.green, w: FontWeight.w800)),
          if (selected) const Icon(Icons.check_circle_rounded, color: HC.cyan, size: 16),
        ]),
      ),
    );
  }

  // ✅ Remplacé Row par TRow
  void _openBooking(TRow m, TL l) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(kind: widget.kind, row: m, guide: widget.kind == TKind.guide ? null : _guide),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧾 FEUILLE DE RÉSERVATION
// ═══════════════════════════════════════════════════════════════════════════

class _BookingSheet extends ConsumerStatefulWidget {
  final TKind kind;
  // ✅ Remplacé Row par TRow
  final TRow row;
  final TRow? guide;
  const _BookingSheet({required this.kind, required this.row, required this.guide});
  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  int _qty = 1;
  bool _busy = false;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  double get _unit => switch (widget.kind) {
        TKind.guide => tD(widget.row, 'price_per_day'),
        _ => tD(widget.row, 'price_usd'),
      };
  int get _tourDays => widget.kind == TKind.circuit ? (tI(widget.row, 'days') <= 0 ? 1 : tI(widget.row, 'days')) : 1;
  double get _guideCost => widget.guide == null ? 0 : tD(widget.guide!, 'price_per_day') * _tourDays;
  double get _total => _unit * _qty + _guideCost;

  Future<void> _submit() async {
    final l = TL.of(context);
    if (tUid == null) {
      hSnack(context, l.t('b_login'));
      return;
    }
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      hSnack(context, l.t('b_need'));
      return;
    }
    setState(() => _busy = true);
    try {
      await tourismBook(
        kind: widget.kind,
        row: widget.row,
        guide: widget.guide,
        date: _date,
        qty: _qty,
        total: _total,
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        notes: _notes.text.trim(),
      );
      ref.invalidate(tourismMyBookingsProvider);
      if (!mounted) return;
      Navigator.pop(context);
      hSnack(context, l.t('b_ok'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      hSnack(context, l.t('b_err', a: {'e': '$e'}));
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: hT(12, w: FontWeight.w600, c: HC.faint),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: HC.green.withOpacity(0.25))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: HC.green.withOpacity(0.25))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: HC.green, width: 1.6)),
      );

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final isGuide = widget.kind == TKind.guide;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('b_title'), style: hT(16, w: FontWeight.w900)),
            Text(tS(widget.row, widget.kind.nameCol), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(11.5, w: FontWeight.w600, c: HC.muted)),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now(), lastDate: DateTime(2028, 12, 31));
                if (d != null) setState(() => _date = d);
              },
              child: InputDecorator(
                decoration: _dec(l.t('b_date')),
                child: Row(children: [
                  const Icon(Icons.calendar_month_rounded, color: HC.green, size: 18),
                  const SizedBox(width: 8),
                  Text('${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}', style: hT(13, w: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(l.t(isGuide ? 'b_days' : 'b_people'), style: hT(12.5, w: FontWeight.w800))),
              IconButton(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove_circle_outline_rounded), color: HC.green),
              Text('$_qty', style: hT(18, w: FontWeight.w900)),
              IconButton(onPressed: _qty < 30 ? () => setState(() => _qty++) : null, icon: const Icon(Icons.add_circle_outline_rounded), color: HC.green),
            ]),
            const SizedBox(height: 4),
            TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: _dec(l.t('b_name'))),
            const SizedBox(height: 10),
            TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: _dec(l.t('b_phone'))),
            const SizedBox(height: 10),
            TextField(controller: _notes, maxLines: 2, decoration: _dec(l.t('b_notes'))),
            const SizedBox(height: 14),
            HGlass(
              radius: 16,
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                if (widget.guide != null)
                  Row(children: [
                    Expanded(child: Text('${l.t('b_guide_cost', a: {'n': '$_tourDays'})} — ${tS(widget.guide!, 'name')}', style: hT(11, w: FontWeight.w600, c: HC.muted))),
                    Text(hMoney(_guideCost, 'USD'), style: hT(11.5, w: FontWeight.w800)),
                  ]),
                if (widget.guide != null) const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: Text(l.t('b_total'), style: hT(13, w: FontWeight.w900))),
                  Text(hMoney(_total, 'USD'), style: hT(18, c: HC.green, w: FontWeight.w900)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(l.t('b_confirm'), style: hT(13, c: Colors.white)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
