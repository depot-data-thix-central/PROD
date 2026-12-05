// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/tourism/tourism_manager_page.dart
// 🧑‍🏫 Espace gestion
//    Tous : profil guide, agence, circuits, activités, réservations reçues
//    ADMIN UNIQUEMENT : Sites (merveilles), Vidéos, onglet Admin (validation,
//    mises en avant, hero)
//    + TourismMyBookingsPage
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_repository.dart' show isAdminProvider;
import '../hotels/hotel_ui.dart';
import 'tourism_hero_sheet.dart';
import 'tourism_models.dart';
import 'tourism_repository.dart';
import 'tourism_ui.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 MOTEUR DE FORMULAIRE
// ═══════════════════════════════════════════════════════════════════════════

enum TF { text, long, num, int_, bool_, choice, chips, image, gallery, video, lines }

class TField {
  final String key, labelKey;
  final TF type;
  final List<String> options;
  final bool required, adminOnly, raw;
  const TField(this.key, this.labelKey, this.type, {this.options = const [], this.required = false, this.adminOnly = false, this.raw = false});
}

final Map<TKind, List<TField>> kTFields = {
  TKind.guide: [
    const TField('name', 'f_name', TF.text, required: true),
    const TField('photo_url', 'f_photo', TF.image),
    const TField('bio', 'f_bio', TF.long),
    TField('languages', 'f_langs', TF.chips, options: kTLangs, raw: true),
    TField('cities', 'f_cities', TF.chips, options: kTCityNames, raw: true),
    const TField('specialties', 'f_specs', TF.chips, options: kTSpecs),
    const TField('price_per_day', 'f_price_day', TF.num),
    const TField('experience_years', 'f_exp', TF.int_),
    const TField('phone', 'f_phone', TF.text),
    const TField('whatsapp', 'f_whatsapp', TF.text),
    const TField('verified', 'f_verified', TF.bool_, adminOnly: true),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
    const TField('is_popular', 'f_popular', TF.bool_, adminOnly: true),
    const TField('rating', 'f_rating', TF.num, adminOnly: true),
  ],
  TKind.agency: [
    const TField('name', 'f_name', TF.text, required: true),
    const TField('logo_url', 'f_logo', TF.image),
    const TField('cover_url', 'f_cover', TF.image),
    const TField('description', 'f_desc', TF.long),
    TField('city', 'f_city', TF.choice, options: kTCityNames, raw: true),
    const TField('country', 'f_country', TF.choice, options: kTCountries, raw: true),
    const TField('phone', 'f_phone', TF.text),
    const TField('email', 'f_email', TF.text),
    const TField('website', 'f_website', TF.text),
    const TField('license_no', 'f_license', TF.text),
    const TField('verified', 'f_verified', TF.bool_, adminOnly: true),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
    const TField('rating', 'f_rating', TF.num, adminOnly: true),
  ],
  TKind.circuit: [
    const TField('title', 'f_title', TF.text, required: true),
    const TField('description', 'f_desc', TF.long),
    const TField('image_url', 'f_image', TF.image),
    const TField('gallery', 'f_gallery', TF.gallery),
    const TField('video_url', 'f_video', TF.video),
    const TField('days', 'f_days', TF.int_),
    const TField('price_usd', 'f_price', TF.num),
    const TField('discount', 'f_discount', TF.int_),
    TField('cities', 'f_cities', TF.chips, options: kTCityNames, raw: true),
    const TField('stops', 'f_stops', TF.lines),
    const TField('includes', 'f_includes', TF.lines),
    const TField('max_people', 'f_maxp', TF.int_),
    const TField('agency_name', 'f_agency', TF.text),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
    const TField('is_popular', 'f_popular', TF.bool_, adminOnly: true),
  ],
  TKind.site: [
    const TField('name', 'f_name', TF.text, required: true),
    const TField('category', 'f_category', TF.choice, options: kTSiteCats),
    TField('city', 'f_city', TF.choice, options: kTCityNames, raw: true),
    const TField('country', 'f_country', TF.choice, options: kTCountries, raw: true),
    const TField('description', 'f_desc', TF.long),
    const TField('image_url', 'f_image', TF.image),
    const TField('gallery', 'f_gallery', TF.gallery),
    const TField('video_url', 'f_video', TF.video),
    const TField('price_usd', 'f_price', TF.num),
    const TField('discount', 'f_discount', TF.int_),
    const TField('duration_h', 'f_duration', TF.num),
    const TField('tips', 'f_tips', TF.long),
    const TField('lat', 'f_lat', TF.num),
    const TField('lng', 'f_lng', TF.num),
    const TField('is_wonder', 'f_wonder', TF.bool_, adminOnly: true),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
    const TField('is_popular', 'f_popular', TF.bool_, adminOnly: true),
    const TField('rating', 'f_rating', TF.num, adminOnly: true),
  ],
  TKind.activity: [
    const TField('title', 'f_title', TF.text, required: true),
    const TField('category', 'f_category', TF.choice, options: kTActCats),
    TField('city', 'f_city', TF.choice, options: kTCityNames, raw: true),
    const TField('country', 'f_country', TF.choice, options: kTCountries, raw: true),
    const TField('description', 'f_desc', TF.long),
    const TField('image_url', 'f_image', TF.image),
    const TField('gallery', 'f_gallery', TF.gallery),
    const TField('price_usd', 'f_price', TF.num),
    const TField('discount', 'f_discount', TF.int_),
    const TField('duration_h', 'f_duration', TF.num),
    const TField('provider_name', 'f_provider', TF.text),
    const TField('phone', 'f_phone', TF.text),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
    const TField('is_popular', 'f_popular', TF.bool_, adminOnly: true),
  ],
  TKind.video: [
    const TField('title', 'f_title', TF.text, required: true),
    const TField('url', 'f_url', TF.video, required: true),
    const TField('thumbnail', 'f_thumb', TF.image),
    TField('city', 'f_city', TF.choice, options: kTCityNames, raw: true),
    const TField('is_spotlight', 'f_spot', TF.bool_, adminOnly: true),
  ],
};

InputDecoration _dec(String label) => InputDecoration(
      labelText: label,
      labelStyle: hT(12, w: FontWeight.w600, c: HC.faint),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: HC.green.withOpacity(0.25))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: HC.green.withOpacity(0.25))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: HC.green, width: 1.6)),
    );

// ═══════════════════════════════════════════════════════════════════════════
// ✏️ ÉDITEUR
// ═══════════════════════════════════════════════════════════════════════════

class _EditorSheet extends ConsumerStatefulWidget {
  final TKind kind;
  final TRow? row;
  final bool admin;
  const _EditorSheet({required this.kind, required this.row, required this.admin});
  @override
  ConsumerState<_EditorSheet> createState() => _EditorSheetState();
}

class _EditorSheetState extends ConsumerState<_EditorSheet> {
  late final List<TField> _fields = kTFields[widget.kind]!.where((f) => widget.admin || !f.adminOnly).toList();
  final Map<String, TextEditingController> _c = {};
  final Map<String, dynamic> _v = {};
  bool _busy = false;
  String? _uploading;

  @override
  void initState() {
    super.initState();
    final r = widget.row ?? {};
    for (final f in _fields) {
      final val = r[f.key];
      switch (f.type) {
        case TF.text:
        case TF.long:
          _c[f.key] = TextEditingController(text: val == null ? '' : '$val');
        case TF.num:
        case TF.int_:
          final n = val is num ? val : num.tryParse('$val');
          _c[f.key] = TextEditingController(text: (n == null || n == 0) ? '' : (n % 1 == 0 ? '${n.toInt()}' : '$n'));
        case TF.lines:
          _c[f.key] = TextEditingController(text: tList(r, f.key).join('\n'));
        case TF.chips:
        case TF.gallery:
          _v[f.key] = tList(r, f.key);
        case TF.bool_:
          _v[f.key] = val == true;
        case TF.choice:
        case TF.image:
        case TF.video:
          _v[f.key] = val == null || '$val'.isEmpty ? null : '$val';
      }
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickOne(String key) async {
    setState(() => _uploading = key);
    try {
      final url = await tourismPickUpload(folder: widget.kind.name);
      if (url != null) setState(() => _v[key] = url);
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
    if (mounted) setState(() => _uploading = null);
  }

  Future<void> _pickMany(String key) async {
    setState(() => _uploading = key);
    try {
      final urls = await tourismPickUploadMany(folder: widget.kind.name);
      if (urls.isNotEmpty) setState(() => _v[key] = [...(_v[key] as List<String>), ...urls]);
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
    if (mounted) setState(() => _uploading = null);
  }

  Future<void> _pickVideo(String key) async {
    setState(() => _uploading = key);
    try {
      final url = await tourismPickUploadVideo(folder: widget.kind.name);
      if (url != null) setState(() => _v[key] = url);
    } on TUploadTooBig catch (e) {
      if (mounted) hSnack(context, TL.of(context).t('v_too_big', a: {'n': '${e.maxMb}'}));
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
    if (mounted) setState(() => _uploading = null);
  }

  Future<void> _save() async {
    final l = TL.of(context);
    final data = <String, dynamic>{};
    for (final f in _fields) {
      dynamic value;
      switch (f.type) {
        case TF.text:
        case TF.long:
          value = _c[f.key]!.text.trim();
        case TF.num:
          final t = _c[f.key]!.text.trim().replaceAll(',', '.');
          value = t.isEmpty ? (f.key.startsWith('price') || f.key == 'rating' ? 0 : null) : double.tryParse(t);
        case TF.int_:
          value = int.tryParse(_c[f.key]!.text.trim()) ?? 0;
        case TF.lines:
          value = _c[f.key]!.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        case TF.chips:
        case TF.gallery:
        case TF.bool_:
        case TF.choice:
        case TF.image:
        case TF.video:
          value = _v[f.key];
      }
      if (f.required && (value == null || '$value'.trim().isEmpty)) {
        hSnack(context, l.t('m_required', a: {'f': l.t(f.labelKey)}));
        return;
      }
      data[f.key] = value;
    }
    if (widget.admin && widget.row != null) data['status'] = widget.row!['status'];
    setState(() => _busy = true);
    try {
      await tourismSave(widget.kind, widget.row?['id'] as String?, data, admin: widget.admin);
      tourismRefresh(ref);
      if (!mounted) return;
      Navigator.pop(context);
      hSnack(context, l.t('m_saved'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      hSnack(context, '$e');
    }
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(t, style: hT(12, w: FontWeight.w900)));

  Widget _imageBox(String? url, VoidCallback onTap, bool loading, {VoidCallback? onClear}) {
    return Stack(clipBehavior: Clip.none, children: [
      GestureDetector(
        onTap: loading ? null : onTap,
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: HC.green.withOpacity(0.07), border: Border.all(color: HC.green.withOpacity(0.25))),
          child: loading
              ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: HC.green)))
              : url == null
                  ? const Icon(Icons.add_photo_alternate_rounded, color: HC.green, size: 26)
                  : ClipRRect(borderRadius: BorderRadius.circular(14), child: HImage(url)),
        ),
      ),
      if (url != null && onClear != null)
        PositionedDirectional(
          top: -6,
          end: -6,
          child: GestureDetector(
            onTap: onClear,
            child: Container(width: 22, height: 22, decoration: const BoxDecoration(color: HC.red, shape: BoxShape.circle), child: const Icon(Icons.close_rounded, color: Colors.white, size: 14)),
          ),
        ),
    ]);
  }

  Widget _videoBox(String? url, TL l, bool loading, VoidCallback onPick, VoidCallback onClear) {
    final has = url != null && url.isNotEmpty;
    final c = has ? HC.green : HC.red;
    return Material(
      color: c.withOpacity(0.06),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.withOpacity(0.30))),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: loading ? null : onPick,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
              child: loading
                  ? Padding(padding: const EdgeInsets.all(11), child: CircularProgressIndicator(strokeWidth: 2, color: c))
                  : Icon(has ? Icons.check_circle_rounded : Icons.video_call_rounded, color: c, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(loading ? l.t('up_busy') : (has ? l.t('v_ready') : l.t('v_add')), style: hT(12.5, w: FontWeight.w900)),
                Text(l.t('v_hint'), style: hT(10, w: FontWeight.w500, c: HC.faint)),
              ]),
            ),
            if (has && !loading) ...[
              TextButton(onPressed: onPick, child: Text(l.t('v_replace'), style: hT(11, c: HC.green))),
              IconButton(onPressed: onClear, icon: const Icon(Icons.close_rounded, color: HC.red, size: 18)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _field(TField f, TL l) {
    final label = l.t(f.labelKey) + (f.required ? ' *' : '');
    switch (f.type) {
      case TF.text:
        return Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: _c[f.key], decoration: _dec(label)));
      case TF.long:
      case TF.lines:
        return Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: _c[f.key], minLines: 3, maxLines: 8, decoration: _dec(label)));
      case TF.num:
      case TF.int_:
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TextField(controller: _c[f.key], keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: false), decoration: _dec(label)),
        );
      case TF.bool_:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: HC.green,
          title: Text(label, style: hT(12.5, w: FontWeight.w700)),
          value: _v[f.key] == true,
          onChanged: (v) => setState(() => _v[f.key] = v),
        );
      case TF.choice:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final o in f.options)
              ChoiceChip(
                label: Text(f.raw ? o : l.label(o), style: hT(11.5)),
                selected: _v[f.key] == o,
                selectedColor: HC.green.withOpacity(0.18),
                onSelected: (s) => setState(() => _v[f.key] = s ? o : null),
              ),
          ]),
        ]);
      case TF.chips:
        final sel = (_v[f.key] as List<String>);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final o in f.options)
              FilterChip(
                label: Text(f.raw ? o : l.label(o), style: hT(11)),
                selected: sel.contains(o),
                selectedColor: HC.green.withOpacity(0.18),
                onSelected: (s) => setState(() => _v[f.key] = s ? [...sel, o] : sel.where((e) => e != o).toList()),
              ),
          ]),
        ]);
      case TF.image:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label),
          _imageBox(_v[f.key] as String?, () => _pickOne(f.key), _uploading == f.key, onClear: () => setState(() => _v[f.key] = null)),
        ]);
      case TF.video:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label),
          _videoBox(_v[f.key] as String?, l, _uploading == f.key, () => _pickVideo(f.key), () => setState(() => _v[f.key] = null)),
        ]);
      case TF.gallery:
        final list = (_v[f.key] as List<String>);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(list.isEmpty ? label : '$label · ${l.t('p_count', a: {'n': '${list.length}'})}'),
          SizedBox(
            height: 96,
            child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
              for (var i = 0; i < list.length; i++)
                Padding(padding: const EdgeInsets.only(right: 10, top: 6), child: _imageBox(list[i], () {}, false, onClear: () => setState(() => _v[f.key] = [...list]..removeAt(i)))),
              Padding(padding: const EdgeInsets.only(top: 6), child: _imageBox(null, () => _pickMany(f.key), _uploading == f.key)),
            ]),
          ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: HSheet(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: tKindColor(widget.kind).withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
                      child: Icon(tKindIcon(widget.kind), color: tKindColor(widget.kind), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Text('${widget.row == null ? l.t('m_add') : l.t('m_edit')} · ${l.t('k_${widget.kind.name}')}', style: hT(15, w: FontWeight.w900)),
                  ]),
                  if (!widget.admin) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.t('m_note'), style: hT(10.5, w: FontWeight.w500, c: HC.faint, h: 1.4))),
                  for (final f in _fields) _field(f, l),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: (_busy || _uploading != null) ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: HC.green, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(l.t('m_save'), style: hT(13, c: Colors.white)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

Future<void> _openEditor(BuildContext context, TKind k, TRow? row, bool admin) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditorSheet(kind: k, row: row, admin: admin),
    );

// ═══════════════════════════════════════════════════════════════════════════
// 🧑‍🏫 PAGE ESPACE GESTION
// ═══════════════════════════════════════════════════════════════════════════

class TourismManagerPage extends ConsumerWidget {
  const TourismManagerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = TL.of(context);
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;

    final tabs = <(String, Widget)>[
      (l.t('tab_guide'), const _KindTab(kind: TKind.guide, single: true)),
      (l.t('tab_agency'), const _KindTab(kind: TKind.agency, single: true)),
      (l.t('tab_circuit'), const _KindTab(kind: TKind.circuit)),
      (l.t('tab_act'), const _KindTab(kind: TKind.activity)),
      (l.t('tab_book'), const _BookingList(incoming: true)),
      // 🔒 Réservés aux admins
      if (isAdmin) (l.t('tab_site'), const _KindTab(kind: TKind.site)),
      if (isAdmin) (l.t('tab_video'), const _KindTab(kind: TKind.video)),
      if (isAdmin) (l.t('tab_admin'), const _AdminTab()),
    ];

    return DefaultTabController(
      key: ValueKey(tabs.length),
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: const IconThemeData(color: HC.text),
          title: Text(l.t('m_title'), style: hT(15, w: FontWeight.w900)),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: HC.green,
            unselectedLabelColor: HC.muted,
            indicatorColor: HC.green,
            labelStyle: hT(12, w: FontWeight.w900),
            unselectedLabelStyle: hT(12, w: FontWeight.w600),
            tabs: [for (final t in tabs) Tab(text: t.$1)],
          ),
        ),
        body: tUid == null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.t('m_login'), textAlign: TextAlign.center, style: hT(13, c: HC.muted))))
            : TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}

// ─── Liste de mes offres par type ───
class _KindTab extends ConsumerWidget {
  final TKind kind;
  final bool single;
  const _KindTab({required this.kind, this.single = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = TL.of(context);
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    // 🔒 Sites et vidéos : jamais pour un non-admin
    if ((kind == TKind.site || kind == TKind.video) && !isAdmin) return const SizedBox.shrink();

    final async = ref.watch(tourismMineProvider(kind));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
      error: (e, _) => Center(child: Text('$e', style: hT(12, c: HC.red))),
      data: (rows) => ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        children: [
          if (!isAdmin) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(l.t('m_note'), style: hT(10.5, w: FontWeight.w500, c: HC.faint, h: 1.4))),
          if (!(single && rows.isNotEmpty))
            FilledButton.icon(
              onPressed: () => _openEditor(context, kind, null, isAdmin),
              style: FilledButton.styleFrom(backgroundColor: tKindColor(kind), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text('${l.t('m_add')} · ${l.t('k_${kind.name}')}', style: hT(12.5, c: Colors.white)),
            ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: Text(l.t('m_empty'), style: hT(12, w: FontWeight.w500, c: HC.faint))))
          else
            for (final r in rows) _RowCard(kind: kind, row: r, admin: isAdmin),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip(this.status);
  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final (c, k) = switch (status) {
      'approved' => (HC.green, 'ms_approved'),
      'rejected' => (HC.red, 'ms_rejected'),
      _ => (HC.orange, 'ms_pending'),
    };
    return HPill(text: l.t(k), color: c, filled: true);
  }
}

class _RowCard extends ConsumerWidget {
  final TKind kind;
  final TRow row;
  final bool admin;
  final Widget? extra;
  const _RowCard({required this.kind, required this.row, required this.admin, this.extra});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = TL.of(context);
    final it = TItem.fromMap(kind, row);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HGlass(
        radius: 16,
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 54, height: 54, child: HImage(it.image, icon: tKindIcon(kind)))),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900)),
                if (it.subtitle.isNotEmpty) Text(it.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(10, w: FontWeight.w600, c: HC.muted)),
                const SizedBox(height: 4),
                _StatusChip(tS(row, 'status')),
              ]),
            ),
            IconButton(tooltip: l.t('m_edit'), icon: const Icon(Icons.edit_rounded, color: HC.green, size: 19), onPressed: () => _openEditor(context, kind, row, admin)),
            IconButton(
              tooltip: l.t('m_delete'),
              icon: const Icon(Icons.delete_outline_rounded, color: HC.red, size: 20),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(l.t('m_delete_q'), style: hT(14, w: FontWeight.w900)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.t('m_cancel'))),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.t('m_delete'), style: const TextStyle(color: HC.red))),
                    ],
                  ),
                );
                if (ok == true) {
                  try {
                    await tourismDelete(kind, tS(row, 'id'));
                    tourismRefresh(ref);
                  } catch (e) {
                    if (context.mounted) hSnack(context, '$e');
                  }
                }
              },
            ),
          ]),
          if (extra != null) extra!,
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ ONGLET ADMIN : validation · mises en avant · hero
// ═══════════════════════════════════════════════════════════════════════════

class _AdminTab extends ConsumerStatefulWidget {
  const _AdminTab();
  @override
  ConsumerState<_AdminTab> createState() => _AdminTabState();
}

class _AdminTabState extends ConsumerState<_AdminTab> {
  TKind _kind = TKind.site;
  String _status = 'pending';

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    if (!isAdmin) return const SizedBox.shrink(); // 🔒

    final l = TL.of(context);
    final async = ref.watch(tourismByStatusProvider((_kind, _status)));
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => TourismHeroSheet.show(context),
          child: HGlass(
            radius: 16,
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Icon(Icons.add_photo_alternate_rounded, color: HC.green, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(l.t('a_hero'), style: hT(12.5, w: FontWeight.w900))),
              const Icon(Icons.chevron_right_rounded, color: HC.faint),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final k in TKind.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Icon(tKindIcon(k), size: 14, color: _kind == k ? Colors.white : tKindColor(k)),
                  label: Text(l.t('k_${k.name}'), style: hT(11, c: _kind == k ? Colors.white : HC.text)),
                  selected: _kind == k,
                  selectedColor: tKindColor(k),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _kind = k),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (final s in const ['pending', 'approved'])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(l.t(s == 'pending' ? 'a_pending' : 'a_approved'), style: hT(11.5)),
                selected: _status == s,
                selectedColor: HC.green.withOpacity(0.18),
                onSelected: (_) => setState(() => _status = s),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: HC.green))),
          error: (e, _) => Text('$e', style: hT(12, c: HC.red)),
          data: (rows) => rows.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: Text(l.t('m_empty'), style: hT(12, w: FontWeight.w500, c: HC.faint))))
              : Column(children: [
                  for (final r in rows)
                    _RowCard(
                      kind: _kind,
                      row: r,
                      admin: true,
                      extra: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _status == 'pending'
                            ? Row(children: [
                                Expanded(child: OutlinedButton(onPressed: () => _set(r, 'rejected'), style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: BorderSide(color: HC.red.withOpacity(0.5))), child: Text(l.t('a_reject'), style: hT(11.5, c: HC.red)))),
                                const SizedBox(width: 10),
                                Expanded(child: FilledButton(onPressed: () => _set(r, 'approved'), style: FilledButton.styleFrom(backgroundColor: HC.green), child: Text(l.t('a_approve'), style: hT(11.5, c: Colors.white)))),
                              ])
                            : _flags(r, l),
                      ),
                    ),
                ]),
        ),
      ],
    );
  }

  Future<void> _set(TRow r, String status) async {
    try {
      await tourismSetField(_kind, tS(r, 'id'), 'status', status);
      tourismRefresh(ref);
    } catch (e) {
      if (mounted) hSnack(context, '$e');
    }
  }

  Widget _flags(TRow r, TL l) {
    final flags = <(String, String)>[
      ('is_spotlight', 'f_spot'),
      ('is_popular', 'f_popular'),
      if (_kind == TKind.site) ('is_wonder', 'f_wonder'),
      if (_kind == TKind.guide || _kind == TKind.agency) ('verified', 'f_verified'),
    ];
    return Wrap(spacing: 8, runSpacing: 2, children: [
      for (final f in flags)
        FilterChip(
          label: Text(l.t(f.$2), style: hT(10.5)),
          selected: tB(r, f.$1),
          selectedColor: HC.orange.withOpacity(0.22),
          onSelected: (v) async {
            try {
              await tourismSetField(_kind, tS(r, 'id'), f.$1, v);
              tourismRefresh(ref);
            } catch (e) {
              if (mounted) hSnack(context, '$e');
            }
          },
        ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧾 RÉSERVATIONS (reçues + mes demandes)
// ═══════════════════════════════════════════════════════════════════════════

class TourismMyBookingsPage extends StatelessWidget {
  const TourismMyBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: const IconThemeData(color: HC.text),
          title: Text(l.t('mb_title'), style: hT(15, w: FontWeight.w900)),
          bottom: TabBar(
            labelColor: HC.green,
            unselectedLabelColor: HC.muted,
            indicatorColor: HC.green,
            labelStyle: hT(12, w: FontWeight.w900),
            tabs: [Tab(text: l.t('mb_mine')), Tab(text: l.t('mb_in'))],
          ),
        ),
        body: tUid == null
            ? Center(child: Text(l.t('b_login'), style: hT(13, c: HC.muted)))
            : const TabBarView(children: [_BookingList(incoming: false), _BookingList(incoming: true)]),
      ),
    );
  }
}

class _BookingList extends ConsumerWidget {
  final bool incoming;
  const _BookingList({required this.incoming});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = TL.of(context);
    final async = incoming ? ref.watch(tourismIncomingProvider) : ref.watch(tourismMyBookingsProvider);

    Future<void> setStatus(String id, String s) async {
      try {
        await tourismBookingStatus(id, s);
        ref.invalidate(tourismIncomingProvider);
        ref.invalidate(tourismMyBookingsProvider);
      } catch (e) {
        if (context.mounted) hSnack(context, '$e');
      }
    }

    return RefreshIndicator(
      color: HC.green,
      onRefresh: () async {
        ref.invalidate(tourismIncomingProvider);
        ref.invalidate(tourismMyBookingsProvider);
      },
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: HC.green)),
        error: (e, _) => Center(child: Text('$e', style: hT(12, c: HC.red))),
        data: (rows) => rows.isEmpty
            ? ListView(children: [Padding(padding: const EdgeInsets.only(top: 80), child: Center(child: Text(l.t('mb_empty'), style: hT(12.5, w: FontWeight.w500, c: HC.faint))))])
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
                children: [
                  for (final b in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: HGlass(
                        radius: 16,
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Icon(tKindIcon(TKind.values.firstWhere((k) => k.name == tS(b, 'kind'), orElse: () => TKind.site)), color: HC.green, size: 17),
                            const SizedBox(width: 8),
                            Expanded(child: Text(tS(b, 'title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: hT(12.5, w: FontWeight.w900))),
                            _BStatus(tS(b, 'status')),
                          ]),
                          const SizedBox(height: 6),
                          Text('📅 ${tS(b, 'visit_date')}  ·  👥 ${tI(b, 'people', 1)}  ·  ${hMoney(tD(b, 'total'), tS(b, 'currency', 'USD'))}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                          if (tS(b, 'guide_name').isNotEmpty) Text('🧑‍🏫 ${tS(b, 'guide_name')}', style: hT(11, w: FontWeight.w600, c: HC.muted)),
                          if (incoming) ...[
                            Text('👤 ${tS(b, 'contact_name')}  ·  📞 ${tS(b, 'contact_phone')}', style: hT(11, w: FontWeight.w700)),
                            if (tS(b, 'notes').isNotEmpty) Text(tS(b, 'notes'), style: hT(10.5, w: FontWeight.w500, c: HC.faint)),
                          ],
                          const SizedBox(height: 8),
                          if (incoming && tS(b, 'status') == 'pending')
                            Row(children: [
                              Expanded(child: OutlinedButton(onPressed: () => setStatus(tS(b, 'id'), 'declined'), style: OutlinedButton.styleFrom(foregroundColor: HC.red, side: BorderSide(color: HC.red.withOpacity(0.5))), child: Text(l.t('act_decline'), style: hT(11.5, c: HC.red)))),
                              const SizedBox(width: 8),
                              Expanded(child: FilledButton(onPressed: () => setStatus(tS(b, 'id'), 'confirmed'), style: FilledButton.styleFrom(backgroundColor: HC.green), child: Text(l.t('act_confirm'), style: hT(11.5, c: Colors.white)))),
                            ])
                          else if (!incoming && (tS(b, 'status') == 'pending' || tS(b, 'status') == 'confirmed'))
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(onPressed: () => setStatus(tS(b, 'id'), 'cancelled'), child: Text(l.t('act_cancel'), style: hT(11.5, c: HC.red))),
                            ),
                          if (incoming && tS(b, 'contact_phone').isNotEmpty)
                            Row(children: [
                              TextButton.icon(onPressed: () => tWhatsApp(context, tS(b, 'contact_phone')), icon: const Icon(Icons.chat_rounded, size: 15, color: Color(0xFF25D366)), label: Text(l.t('d_whatsapp'), style: hT(11, c: HC.text))),
                              TextButton.icon(onPressed: () => tCall(tS(b, 'contact_phone')), icon: const Icon(Icons.call_rounded, size: 15, color: HC.green), label: Text(l.t('d_call'), style: hT(11, c: HC.text))),
                            ]),
                        ]),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _BStatus extends StatelessWidget {
  final String s;
  const _BStatus(this.s);
  @override
  Widget build(BuildContext context) {
    final l = TL.of(context);
    final (c, k) = switch (s) {
      'confirmed' => (HC.green, 'st_confirmed'),
      'declined' => (HC.red, 'st_declined'),
      'cancelled' => (HC.faint, 'st_cancelled'),
      _ => (HC.orange, 'st_pending'),
    };
    return HPill(text: l.t(k), color: c, filled: true);
  }
}
