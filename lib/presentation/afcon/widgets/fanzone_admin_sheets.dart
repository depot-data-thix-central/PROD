// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_admin_sheets.dart
// ⛔ Feuilles de création ADMIN v2 : sondage (photo) · pronostic (photo) ·
// défi (photo) · événement (photo) · « À ne pas manquer » (photo) · espace
// + raccourcis de saisie. Le provider rejette de toute façon les non-admins.
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_cards.dart' show fanT;
import 'fanzone_media_picker.dart';
import 'fanzone_strings.dart';

class _Shell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;
  const _Shell({required this.title, required this.icon, required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return Directionality(
      textDirection: l.dir,
      child: DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scroll) => Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24)), border: Border(top: BorderSide(color: AfcColors.line))),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Column(children: [
              Container(height: 4, decoration: BoxDecoration(gradient: LinearGradient(colors: [color, AfcColors.yellow]))),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: EdgeInsets.fromLTRB(18, 6, 18, MediaQuery.of(context).viewInsets.bottom + 24),
                  children: [
                    const AfcSheetHandle(),
                    Row(children: [
                      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 18)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(title, style: const TextStyle(color: AfcColors.text, fontSize: 15, fontWeight: FontWeight.w900))),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)), child: Text(l.f('admin_only'), style: const TextStyle(color: AfcColors.red, fontSize: 8, fontWeight: FontWeight.w900))),
                    ]),
                    const SizedBox(height: 14),
                    child,
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final int maxLines;
  final TextInputType? kb;
  final String? hint;
  const _Field({required this.ctrl, required this.label, this.maxLines = 1, this.kb, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: kb,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(color: AfcColors.muted, fontSize: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AfcColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AfcColors.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AfcColors.green, width: 1.6)),
        ),
      ),
    );
  }
}

/// Raccourcis de saisie (remplissent un champ en un tap)
class _Quick extends StatelessWidget {
  final List<(String, VoidCallback)> items;
  const _Quick({required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(spacing: 6, runSpacing: 4, children: [
        for (final q in items)
          ActionChip(
            label: Text(q.$1, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
            onPressed: q.$2,
            visualDensity: VisualDensity.compact,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AfcColors.line),
          ),
      ]),
    );
  }
}

/// Champ photo : envoi vers le stockage + aperçu + retrait. Le contrôleur reçoit l'URL publique.
class _PhotoField extends StatefulWidget {
  final TextEditingController ctrl;
  final String label;
  const _PhotoField({required this.ctrl, required this.label});

  @override
  State<_PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends State<_PhotoField> {
  Future<void> _pick() async {
    final m = await FanZoneMediaPicker.pick(context, video: false);
    if (m != null && mounted) setState(() => widget.ctrl.text = m.url);
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final url = widget.ctrl.text.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.label, style: const TextStyle(color: AfcColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: url.isEmpty
              ? InkWell(
                  onTap: _pick,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 74,
                    decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: AfcColors.green.withOpacity(0.35), width: 1.3)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_photo_alternate_rounded, color: AfcColors.green, size: 22),
                      const SizedBox(width: 8),
                      Text(l.f('f_pick_photo'), style: const TextStyle(color: AfcColors.green, fontSize: 12, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                )
              : Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(14), child: AspectRatio(aspectRatio: 16 / 8, child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover))),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Row(children: [
                      _Round(icon: Icons.swap_horiz_rounded, onTap: _pick),
                      const SizedBox(width: 6),
                      _Round(icon: Icons.close_rounded, color: AfcColors.red, onTap: () => setState(() => widget.ctrl.clear())),
                    ]),
                  ),
                ]),
        ),
      ]),
    );
  }
}

class _Round extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _Round({required this.icon, required this.onTap, this.color = AfcColors.green});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), shape: BoxShape.circle), child: Icon(icon, size: 16, color: color)),
      );
}

class _Save extends StatelessWidget {
  final bool saving;
  final Color color;
  final VoidCallback onPressed;
  const _Save({required this.saving, required this.color, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        onPressed: saving ? null : onPressed,
        style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check_rounded, size: 18),
        label: Text(saving ? '…' : l.f('save'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ),
    );
  }
}

/// Exécute l'action, ferme la feuille si succès, sinon affiche la VRAIE cause.
Future<void> _run(BuildContext context, WidgetRef ref, void Function(bool) setSaving, Future<Object?> Function() action) async {
  final l = AfcLang.of(context);
  setSaving(true);
  Object? res;
  try {
    res = await action();
  } catch (_) {
    res = null;
  }
  if (!context.mounted) return;
  setSaving(false);
  if (res != null) {
    Navigator.pop(context);
    fanSnack(context, l.f('publish_success'));
  } else {
    fanSnack(context, ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic'), error: true);
  }
}

List<String> _lines(String s) => s.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

// ─── Création avec photo : utilise `imageUrl` si le provider l'accepte, sinon sans photo ───

Future<Object?> _createPoll(WidgetRef ref, {required String question, required List<String> options, DateTime? endsAt, String? imageUrl}) async {
  final n = ref.read(fanZoneProvider.notifier);
  if (imageUrl != null) {
    try {
      return (await (n as dynamic).adminCreatePoll(question: question, optionLabels: options, endsAt: endsAt, imageUrl: imageUrl)) as Object?;
    } on NoSuchMethodError {
      debugPrint('[FanZone] adminCreatePoll sans imageUrl : création sans photo');
    }
  }
  return n.adminCreatePoll(question: question, optionLabels: options, endsAt: endsAt);
}

Future<Object?> _createPrediction(
  WidgetRef ref, {
  required String title,
  required String homeLabel,
  required String homeFlag,
  required String awayLabel,
  required String awayFlag,
  required List<String> scores,
  DateTime? endsAt,
  String? imageUrl,
}) async {
  final n = ref.read(fanZoneProvider.notifier);
  if (imageUrl != null) {
    try {
      return (await (n as dynamic).adminCreatePrediction(title: title, homeLabel: homeLabel, homeFlag: homeFlag, awayLabel: awayLabel, awayFlag: awayFlag, scoreOptions: scores, endsAt: endsAt, imageUrl: imageUrl)) as Object?;
    } on NoSuchMethodError {
      debugPrint('[FanZone] adminCreatePrediction sans imageUrl : création sans photo');
    }
  }
  return n.adminCreatePrediction(title: title, homeLabel: homeLabel, homeFlag: homeFlag, awayLabel: awayLabel, awayFlag: awayFlag, scoreOptions: scores, endsAt: endsAt);
}

// ─── SONDAGE ───
class FanAdminPollSheet extends ConsumerStatefulWidget {
  const FanAdminPollSheet({super.key});
  @override
  ConsumerState<FanAdminPollSheet> createState() => _PollState();
}

class _PollState extends ConsumerState<FanAdminPollSheet> {
  final _q = TextEditingController(), _opts = TextEditingController(), _ends = TextEditingController(), _image = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_q, _opts, _ends, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return _Shell(
      title: l.f('btn_poll'),
      icon: Icons.poll_rounded,
      color: AfcColors.orange,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PhotoField(ctrl: _image, label: fanT(l, 'photo_optional')),
        _Field(ctrl: _q, label: l.f('f_question')),
        _Quick(items: [
          ('Oui / Non', () => setState(() => _opts.text = 'Oui\nNon')),
          ('Pour / Contre', () => setState(() => _opts.text = 'Pour\nContre')),
          ('1 · 2 · 3', () => setState(() => _opts.text = '1\n2\n3')),
        ]),
        _Field(ctrl: _opts, label: l.f('f_options'), maxLines: 5, hint: 'Option 1\nOption 2'),
        _Field(ctrl: _ends, label: l.f('f_ends'), hint: '2027-06-20 18:00', kb: TextInputType.datetime),
        _Save(
          saving: _saving,
          color: AfcColors.orange,
          onPressed: () {
            final opts = _lines(_opts.text);
            if (_q.text.trim().isEmpty || opts.length < 2) return fanSnack(context, l.f('error_generic'), error: true);
            _run(context, ref, (v) => setState(() => _saving = v), () => _createPoll(ref, question: _q.text.trim(), options: opts, endsAt: DateTime.tryParse(_ends.text.trim()), imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim()));
          },
        ),
      ]),
    );
  }
}

// ─── PRONOSTIC ───
class FanAdminPredictionSheet extends ConsumerStatefulWidget {
  const FanAdminPredictionSheet({super.key});
  @override
  ConsumerState<FanAdminPredictionSheet> createState() => _PredState();
}

class _PredState extends ConsumerState<FanAdminPredictionSheet> {
  final _title = TextEditingController(), _home = TextEditingController(), _hf = TextEditingController(text: '🏳️'), _away = TextEditingController(), _af = TextEditingController(text: '🏳️'), _scores = TextEditingController(), _ends = TextEditingController(), _image = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _home, _hf, _away, _af, _scores, _ends, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return _Shell(
      title: l.f('btn_prediction'),
      icon: Icons.emoji_events_rounded,
      color: AfcColors.red,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PhotoField(ctrl: _image, label: fanT(l, 'photo_optional')),
        _Field(ctrl: _title, label: l.f('f_title')),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _Field(ctrl: _home, label: l.f('f_home'))), const SizedBox(width: 8), SizedBox(width: 72, child: _Field(ctrl: _hf, label: l.f('f_flag')))]),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _Field(ctrl: _away, label: l.f('f_away'))), const SizedBox(width: 8), SizedBox(width: 72, child: _Field(ctrl: _af, label: l.f('f_flag')))]),
        _Quick(items: [
          ('1-0 · 2-1 · 1-1 · 0-0 · 0-1 · 1-2', () => setState(() => _scores.text = '1-0\n2-1\n1-1\n0-0\n0-1\n1-2')),
          ('V / N / D', () => setState(() => _scores.text = 'Victoire domicile\nMatch nul\nVictoire extérieur')),
        ]),
        _Field(ctrl: _scores, label: l.f('f_scores'), maxLines: 4, hint: '2-1\n1-1\n0-2'),
        _Field(ctrl: _ends, label: l.f('f_ends'), hint: '2027-06-20 18:00', kb: TextInputType.datetime),
        _Save(
          saving: _saving,
          color: AfcColors.red,
          onPressed: () {
            final scores = _lines(_scores.text);
            if (_title.text.trim().isEmpty || _home.text.trim().isEmpty || _away.text.trim().isEmpty || scores.isEmpty) return fanSnack(context, l.f('error_generic'), error: true);
            _run(
              context,
              ref,
              (v) => setState(() => _saving = v),
              () => _createPrediction(ref, title: _title.text.trim(), homeLabel: _home.text.trim(), homeFlag: _hf.text.trim(), awayLabel: _away.text.trim(), awayFlag: _af.text.trim(), scores: scores, endsAt: DateTime.tryParse(_ends.text.trim()), imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim()),
            );
          },
        ),
      ]),
    );
  }
}

// ─── DÉFI ───
class FanAdminChallengeSheet extends ConsumerStatefulWidget {
  const FanAdminChallengeSheet({super.key});
  @override
  ConsumerState<FanAdminChallengeSheet> createState() => _ChalState();
}

class _ChalState extends ConsumerState<FanAdminChallengeSheet> {
  final _title = TextEditingController(), _desc = TextEditingController(), _rules = TextEditingController(), _prize = TextEditingController(), _image = TextEditingController(), _ends = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _desc, _rules, _prize, _image, _ends]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return _Shell(
      title: l.f('btn_challenge'),
      icon: Icons.celebration_rounded,
      color: AfcColors.lime,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PhotoField(ctrl: _image, label: l.f('f_cover')),
        _Field(ctrl: _title, label: l.f('f_title')),
        _Field(ctrl: _desc, label: l.f('f_desc'), maxLines: 3),
        _Field(ctrl: _rules, label: l.f('f_rules'), maxLines: 4),
        _Field(ctrl: _prize, label: l.f('f_prize')),
        _Field(ctrl: _ends, label: l.f('f_ends'), hint: '2027-07-01 23:59', kb: TextInputType.datetime),
        _Save(
          saving: _saving,
          color: AfcColors.green,
          onPressed: () {
            if (_title.text.trim().isEmpty) return fanSnack(context, l.f('error_generic'), error: true);
            _run(
              context,
              ref,
              (v) => setState(() => _saving = v),
              () => ref.read(fanZoneProvider.notifier).adminCreateChallenge(title: _title.text.trim(), description: _desc.text.trim(), rules: _lines(_rules.text), prize: _prize.text.trim().isEmpty ? null : _prize.text.trim(), imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(), endsAt: DateTime.tryParse(_ends.text.trim())),
            );
          },
        ),
      ]),
    );
  }
}

// ─── ÉVÉNEMENT ───
class FanAdminEventSheet extends ConsumerStatefulWidget {
  const FanAdminEventSheet({super.key});
  @override
  ConsumerState<FanAdminEventSheet> createState() => _EvtState();
}

class _EvtState extends ConsumerState<FanAdminEventSheet> {
  final _title = TextEditingController(), _desc = TextEditingController(), _loc = TextEditingController(), _cap = TextEditingController(), _cover = TextEditingController(), _tag = TextEditingController();
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _desc, _loc, _cap, _cover, _tag]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _start, firstDate: now.subtract(const Duration(days: 1)), lastDate: now.add(const Duration(days: 730)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_start));
    if (!mounted) return;
    setState(() => _start = t == null ? DateTime(d.year, d.month, d.day) : DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return _Shell(
      title: l.f('btn_event'),
      icon: Icons.event_rounded,
      color: AfcColors.greenDeep,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PhotoField(ctrl: _cover, label: l.f('f_cover')),
        _Field(ctrl: _title, label: l.f('f_title')),
        _Field(ctrl: _desc, label: l.f('f_desc'), maxLines: 3),
        _Field(ctrl: _loc, label: l.f('f_location')),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(labelText: l.f('f_start'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AfcColors.line)), suffixIcon: const Icon(Icons.calendar_month_rounded, color: AfcColors.green, size: 18)),
            child: Text(l.date('dd/MM/yyyy HH:mm', _start), style: const TextStyle(color: AfcColors.text, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 12),
        _Field(ctrl: _cap, label: l.f('f_capacity'), kb: TextInputType.number),
        _Field(ctrl: _tag, label: l.f('f_tag'), hint: 'Fan Walk, Concert…'),
        _Save(
          saving: _saving,
          color: AfcColors.greenDeep,
          onPressed: () {
            if (_title.text.trim().isEmpty || _loc.text.trim().isEmpty) return fanSnack(context, l.f('error_generic'), error: true);
            _run(
              context,
              ref,
              (v) => setState(() => _saving = v),
              () => ref.read(fanZoneProvider.notifier).adminCreateEvent(title: _title.text.trim(), description: _desc.text.trim(), location: _loc.text.trim(), startsAt: _start, capacity: int.tryParse(_cap.text.trim()), coverUrl: _cover.text.trim().isEmpty ? null : _cover.text.trim(), tag: _tag.text.trim().isEmpty ? null : _tag.text.trim()),
            );
          },
        ),
      ]),
    );
  }
}

// ─── « À NE PAS MANQUER » : photo + texte ───
class FanAdminHighlightSheet extends ConsumerStatefulWidget {
  const FanAdminHighlightSheet({super.key});
  @override
  ConsumerState<FanAdminHighlightSheet> createState() => _HlState();
}

class _HlState extends ConsumerState<FanAdminHighlightSheet> {
  final _title = TextEditingController(), _body = TextEditingController(), _image = TextEditingController(), _tag = TextEditingController(), _min = TextEditingController(text: '3'), _link = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _body, _image, _tag, _min, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return _Shell(
      title: l.f('highlights_title'),
      icon: Icons.local_fire_department_rounded,
      color: AfcColors.orange,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PhotoField(ctrl: _image, label: l.f('f_cover')),
        _Field(ctrl: _title, label: l.f('f_title')),
        _Field(ctrl: _body, label: l.f('f_body'), maxLines: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _Field(ctrl: _tag, label: l.f('f_tag'), hint: 'CAN 2027')), const SizedBox(width: 8), SizedBox(width: 110, child: _Field(ctrl: _min, label: l.f('f_minutes'), kb: TextInputType.number))]),
        _Field(ctrl: _link, label: l.f('f_link'), kb: TextInputType.url),
        _Save(
          saving: _saving,
          color: AfcColors.orange,
          onPressed: () {
            if (_title.text.trim().isEmpty) return fanSnack(context, l.f('error_generic'), error: true);
            _run(
              context,
              ref,
              (v) => setState(() => _saving = v),
              () => ref.read(fanZoneProvider.notifier).adminCreateHighlight(title: _title.text.trim(), body: _body.text.trim(), imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(), tag: _tag.text.trim().isEmpty ? null : _tag.text.trim(), readMinutes: int.tryParse(_min.text.trim()) ?? 3, linkUrl: _link.text.trim().isEmpty ? null : _link.text.trim()),
            );
          },
        ),
      ]),
    );
  }
}

// ─── ESPACE (pays qualifié / communauté) — création ou modification ───
class FanAdminZoneSheet extends ConsumerStatefulWidget {
  final FanZoneCountry? existing;
  const FanAdminZoneSheet({super.key, this.existing});
  @override
  ConsumerState<FanAdminZoneSheet> createState() => _ZoneState();
}

class _ZoneState extends ConsumerState<FanAdminZoneSheet> {
  late final _iso = TextEditingController(text: widget.existing?.iso ?? '');
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _flag = TextEditingController(text: widget.existing?.flag ?? '🏳️');
  late final _desc = TextEditingController(text: widget.existing?.description ?? '');
  late final _cover = TextEditingController(text: widget.existing?.coverUrl ?? '');
  late final _accent = TextEditingController(text: widget.existing?.accentHex ?? '');
  late String _kind = widget.existing?.kind ?? 'country';
  late bool _open = widget.existing?.qualified ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_iso, _name, _flag, _desc, _cover, _accent]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final editing = widget.existing != null;
    return _Shell(
      title: editing ? l.f('zone_edit') : l.f('btn_space'),
      icon: Icons.public_rounded,
      color: AfcColors.cyan,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(color: AfcColors.cyan.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AfcColors.cyan.withOpacity(0.25))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, color: AfcColors.cyan, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(l.f('countries_empty_sub'), style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.35))),
          ]),
        ),
        SegmentedButton<String>(
          segments: [ButtonSegment(value: 'country', label: Text(l.f('zone_kind_country')), icon: const Icon(Icons.flag_rounded, size: 16)), ButtonSegment(value: 'community', label: Text(l.f('zone_kind_community')), icon: const Icon(Icons.groups_rounded, size: 16))],
          selected: {_kind},
          onSelectionChanged: editing ? null : (s) => setState(() => _kind = s.first),
        ),
        const SizedBox(height: 14),
        _PhotoField(ctrl: _cover, label: l.f('f_cover')),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 110, child: _Field(ctrl: _iso, label: l.f('f_iso'), hint: _kind == 'country' ? 'KE' : 'fans-nairobi')), const SizedBox(width: 8), Expanded(child: _Field(ctrl: _name, label: l.f('f_name')))]),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 90, child: _Field(ctrl: _flag, label: l.f('f_flag'))), const SizedBox(width: 8), Expanded(child: _Field(ctrl: _accent, label: l.f('f_accent'), hint: '#006B3F'))]),
        _Field(ctrl: _desc, label: l.f('f_desc'), maxLines: 3),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.f('f_qualified'), style: const TextStyle(color: AfcColors.text, fontSize: 13)), value: _open, activeColor: AfcColors.green, onChanged: (v) => setState(() => _open = v)),
        const SizedBox(height: 6),
        _Save(
          saving: _saving,
          color: AfcColors.cyan,
          onPressed: () {
            final iso = _iso.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '-');
            if (iso.length < 2 || _name.text.trim().isEmpty) return fanSnack(context, l.f('error_generic'), error: true);
            _run(
              context,
              ref,
              (v) => setState(() => _saving = v),
              () => ref.read(fanZoneProvider.notifier).adminCreateFanZone(iso: iso, name: _name.text.trim(), flag: _flag.text.trim().isEmpty ? (_kind == 'country' ? fanFlag(iso) : '👥') : _flag.text.trim(), qualified: _open, kind: _kind, description: _desc.text.trim().isEmpty ? null : _desc.text.trim(), coverUrl: _cover.text.trim().isEmpty ? null : _cover.text.trim(), accentHex: _accent.text.trim().isEmpty ? null : _accent.text.trim()),
            );
          },
        ),
      ]),
    );
  }
}
