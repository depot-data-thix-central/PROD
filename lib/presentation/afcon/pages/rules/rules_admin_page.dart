// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/rules/rules_admin_page.dart
// 🛠️ GESTION DES RÈGLES — ADMIN · rubriques multilingues + médias photo/vidéo
// ─ Créer / éditer / supprimer / réordonner · 5 langues · upload bucket afcon-rules
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/afcon_rules_models.dart';
import '../../providers/afcon_rules_provider.dart';
import '../../widgets/afcon_ui_kit.dart';
import '../../widgets/fanzone_strings.dart';

const _at = <String, Map<String, String>>{
  'en': {
    'title': 'Rules management', 'sub': 'Sections · languages · media', 'add': 'New section', 'edit': 'Edit section',
    'empty': 'No sections', 'empty_sub': 'Create the first section.', 'icon': 'Icon', 'color': 'Color', 'langs': 'Languages',
    'rtitle': 'Title', 'body': 'Content', 'media': 'Media', 'photo': 'Photo', 'video': 'Video', 'active': 'Visible',
    'need_title': 'Title required (at least one language)', 'up': 'Move up', 'down': 'Move down', 'edit_action': 'Edit', 'delete_action': 'Delete',
  },
  'fr': {
    'title': 'Gestion des règles', 'sub': 'Rubriques · langues · médias', 'add': 'Nouvelle rubrique', 'edit': 'Modifier la rubrique',
    'empty': 'Aucune rubrique', 'empty_sub': 'Créez la première rubrique.', 'icon': 'Icône', 'color': 'Couleur', 'langs': 'Langues',
    'rtitle': 'Titre', 'body': 'Contenu', 'media': 'Médias', 'photo': 'Photo', 'video': 'Vidéo', 'active': 'Visible',
    'need_title': 'Titre requis (au moins une langue)', 'up': 'Monter', 'down': 'Descendre', 'edit_action': 'Modifier', 'delete_action': 'Supprimer',
  },
  'sw': {'title': 'Usimamizi wa kanuni', 'add': 'Sehemu mpya', 'edit': 'Hariri sehemu', 'empty': 'Hakuna sehemu', 'rtitle': 'Kichwa', 'body': 'Maudhui', 'media': 'Media', 'photo': 'Picha', 'video': 'Video', 'active': 'Inaonekana', 'icon': 'Ikoni', 'color': 'Rangi', 'langs': 'Lugha'},
  'pt': {'title': 'Gestão das regras', 'add': 'Nova secção', 'edit': 'Editar secção', 'empty': 'Sem secções', 'rtitle': 'Título', 'body': 'Conteúdo', 'media': 'Média', 'photo': 'Foto', 'video': 'Vídeo', 'active': 'Visível', 'icon': 'Ícone', 'color': 'Cor', 'langs': 'Idiomas'},
  'ar': {'title': 'إدارة القوانين', 'add': 'قسم جديد', 'edit': 'تعديل القسم', 'empty': 'لا توجد أقسام', 'rtitle': 'العنوان', 'body': 'المحتوى', 'media': 'وسائط', 'photo': 'صورة', 'video': 'فيديو', 'active': 'ظاهر', 'icon': 'أيقونة', 'color': 'لون', 'langs': 'اللغات'},
};

String _s(AfcLang l, String k) => _at[l.code]?[k] ?? _at['en']![k] ?? k;

class RulesAdminPage extends ConsumerStatefulWidget {
  const RulesAdminPage({super.key});
  @override
  ConsumerState<RulesAdminPage> createState() => _RulesAdminPageState();
}

class _RulesAdminPageState extends ConsumerState<RulesAdminPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconRulesProvider.notifier).ensureLoaded());
  }

  void _sheet(Widget w) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => w);

  void _openForm({AfconRuleSection? existing}) => _sheet(_RuleFormSheet(existing: existing));

  Future<void> _confirmDelete(AfconRuleSection sec, AfcLang l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.f('delete_q'), style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
        content: Text(sec.localizedTitle(l.code), style: const TextStyle(color: AfcColors.muted, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.f('cancel'), style: const TextStyle(color: AfcColors.muted, fontWeight: FontWeight.w700))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AfcColors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () => Navigator.pop(context, true), child: Text(l.f('delete'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(afconRulesProvider.notifier).remove(sec.id);
        if (mounted) fanSnack(context, l.f('post_deleted'));
      } catch (e) {
        if (mounted) fanSnack(context, l.f('error_generic'), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(afconRulesProvider);
    final n = ref.read(afconRulesProvider.notifier);
    final sections = state.ordered;

    if (!state.isAdmin) {
      return Scaffold(backgroundColor: Colors.white, appBar: AppBar(backgroundColor: Colors.white, elevation: 0), body: Center(child: Text(l.f('admin_only'), style: const TextStyle(color: AfcColors.muted))));
    }

    return Directionality(
      textDirection: l.dir,
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AfcColors.green, foregroundColor: Colors.white, elevation: 4,
          onPressed: () => _openForm(), icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(_s(l, 'add'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        ),
        body: Stack(children: [
          const Positioned.fill(child: AfcPageBackground()),
          CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 52,
              backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
              iconTheme: const IconThemeData(color: AfcColors.text),
              flexibleSpace: afcGlassFlex(),
              leading: IconButton(iconSize: 20, icon: const Icon(Icons.arrow_back_rounded, color: AfcColors.text), onPressed: () => Navigator.of(context).maybePop()),
              title: afcBarTitle(_s(l, 'title'), _s(l, 'sub')),
              actions: [
                Container(margin: const EdgeInsetsDirectional.only(end: 2), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.admin_panel_settings_rounded, size: 12, color: AfcColors.red)),
                IconButton(tooltip: l.f('refresh'), iconSize: 18, icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: n.refresh),
                const SizedBox(width: 6),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 90),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (state.loading && sections.isEmpty)
                    const Padding(padding: EdgeInsets.symmetric(vertical: 50), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                  else if (sections.isEmpty)
                    AfcGlass(child: Padding(padding: const EdgeInsets.symmetric(vertical: 30), child: Column(children: [
                      const Icon(Icons.menu_book_rounded, color: AfcColors.green, size: 30),
                      const SizedBox(height: 8),
                      Text(_s(l, 'empty'), style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(_s(l, 'empty_sub'), style: const TextStyle(color: AfcColors.faint, fontSize: 11)),
                    ])))
                  else
                    for (final sec in sections)
                      _AdminTile(
                        section: sec, lang: l.code, l: l,
                        onEdit: () => _openForm(existing: sec),
                        onDelete: () => _confirmDelete(sec, l),
                        onToggle: (v) async { try { await n.save(sec.copyWith(isActive: v)); } catch (_) { if (mounted) fanSnack(context, l.f('error_generic'), error: true); } },
                        onMove: (d) async { try { await n.move(sec, d); } catch (_) { if (mounted) fanSnack(context, l.f('error_generic'), error: true); } },
                      ),
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ─── Tuile admin ───
class _AdminTile extends StatelessWidget {
  final AfconRuleSection section;
  final String lang;
  final AfcLang l;
  final VoidCallback onEdit, onDelete;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onMove;
  const _AdminTile({required this.section, required this.lang, required this.l, required this.onEdit, required this.onDelete, required this.onToggle, required this.onMove});

  @override
  Widget build(BuildContext context) {
    final color = afconRuleColor(section.colorKey);
    final title = section.localizedTitle(lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AfcGlass(
        blur: 0, radius: 16, padding: const EdgeInsets.all(10),
        child: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12), border: Border.all(color: color.withOpacity(0.3))), child: Icon(afconRuleIcon(section.iconKey), color: color, size: 18)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.isEmpty ? '—' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 12.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Row(children: [
              for (final lg in section.filledLangs)
                Container(margin: const EdgeInsetsDirectional.only(end: 4), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1), decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: Text(lg.toUpperCase(), style: const TextStyle(color: AfcColors.green, fontSize: 7.5, fontWeight: FontWeight.w900))),
              if (section.media.isNotEmpty) ...[
                const Icon(Icons.perm_media_rounded, size: 11, color: AfcColors.faint),
                const SizedBox(width: 3),
                Text('${section.media.length}', style: const TextStyle(color: AfcColors.faint, fontSize: 9, fontWeight: FontWeight.w700)),
              ],
            ]),
          ])),
          Switch.adaptive(value: section.isActive, activeColor: AfcColors.green, onChanged: onToggle),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, size: 18, color: AfcColors.muted),
            color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (v) {
              switch (v) {
                case 'edit': onEdit();
                case 'up': onMove(-1);
                case 'down': onMove(1);
                case 'delete': onDelete();
              }
            },
            itemBuilder: (_) => [
              _item('edit', Icons.edit_rounded, _s(l, 'edit_action'), AfcColors.green),
              _item('up', Icons.arrow_upward_rounded, _s(l, 'up'), AfcColors.cyan),
              _item('down', Icons.arrow_downward_rounded, _s(l, 'down'), AfcColors.cyan),
              _item('delete', Icons.delete_outline_rounded, _s(l, 'delete_action'), AfcColors.red),
            ],
          ),
        ]),
      ),
    );
  }

  PopupMenuItem<String> _item(String v, IconData i, String label, Color c) => PopupMenuItem(value: v, height: 38, child: Row(children: [Icon(i, size: 16, color: c), const SizedBox(width: 9), Text(label, style: const TextStyle(color: AfcColors.text, fontSize: 11.5, fontWeight: FontWeight.w700))]));
}

// ─── Formulaire rubrique (création / édition) ───
class _RuleFormSheet extends ConsumerStatefulWidget {
  final AfconRuleSection? existing;
  const _RuleFormSheet({this.existing});
  @override
  ConsumerState<_RuleFormSheet> createState() => _RuleFormSheetState();
}

class _RuleFormSheetState extends ConsumerState<_RuleFormSheet> {
  late String _icon = widget.existing?.iconKey ?? 'format';
  late String _color = widget.existing?.colorKey ?? 'green';
  late bool _active = widget.existing?.isActive ?? true;
  late List<AfconRuleMedia> _media = [...?widget.existing?.media];
  late final Map<String, TextEditingController> _titles = {for (final lg in kRuleLangs) lg: TextEditingController(text: widget.existing?.title[lg] ?? '')};
  late final Map<String, TextEditingController> _bodys = {for (final lg in kRuleLangs) lg: TextEditingController(text: widget.existing?.body[lg] ?? '')};
  String _lang = 'fr';
  bool _saving = false, _uploading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _titles.values) { c.dispose(); }
    for (final c in _bodys.values) { c.dispose(); }
    super.dispose();
  }

  bool _filled(String lg) => (_titles[lg]?.text.trim().isNotEmpty ?? false) || (_bodys[lg]?.text.trim().isNotEmpty ?? false);

  Future<void> _pickMedia(bool video, AfcLang l) async {
    if (_uploading) return;
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: video ? const ['mp4', 'webm', 'mov', 'm4v'] : const ['jpg', 'jpeg', 'png', 'webp'], withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) return;
      if (bytes.length > (video ? 100 : 20) * 1024 * 1024) { setState(() => _error = l.f('media_too_big')); return; }
      setState(() { _uploading = true; _error = null; });
      final ext = (f.extension ?? (video ? 'mp4' : 'jpg')).toLowerCase();
      final url = await ref.read(afconRulesProvider.notifier).uploadMedia(bytes, ext);
      if (mounted) setState(() { _media = [..._media, AfconRuleMedia(url: url, type: video ? 'video' : 'image')]; _uploading = false; });
    } catch (e) {
      if (mounted) setState(() { _uploading = false; _error = l.f('media_error'); });
    }
  }

  Future<void> _save(AfcLang l) async {
    if (_saving) return;
    final titles = {for (final e in _titles.entries) if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim()};
    final bodys = {for (final e in _bodys.entries) if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim()};
    if (titles.isEmpty) { setState(() => _error = _s(l, 'need_title')); return; }
    setState(() { _saving = true; _error = null; });
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await ref.read(afconRulesProvider.notifier).save(AfconRuleSection(
        id: widget.existing?.id ?? '',
        sortOrder: widget.existing?.sortOrder ?? ref.read(afconRulesProvider).sections.length,
        iconKey: _icon, colorKey: _color, title: titles, body: bodys, media: _media, isActive: _active,
      ));
      HapticFeedback.mediumImpact();
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.f('publish_success')), behavior: SnackBarBehavior.floating, backgroundColor: AfcColors.greenDeep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
    } catch (e) {
      if (mounted) setState(() { _saving = false; _error = l.f('error_generic'); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final editing = widget.existing != null;
    return AfcSheetShell(
      heightFactor: 0.92,
      child: Column(children: [
        const AfcSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 2, 10, 8), child: Row(children: [
          const Icon(Icons.menu_book_rounded, size: 18, color: AfcColors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(editing ? _s(l, 'edit') : _s(l, 'add'), style: const TextStyle(color: AfcColors.text, fontSize: 14.5, fontWeight: FontWeight.w900))),
          IconButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, size: 20, color: AfcColors.muted)),
        ])),
        const Divider(height: 1, color: AfcColors.line),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), children: [
          // Icône
          Text(_s(l, 'icon'), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in kRuleIconKeys)
              GestureDetector(onTap: () => setState(() => _icon = k), child: Container(width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, color: _icon == k ? afconRuleColor(_color).withOpacity(0.15) : Colors.white, border: Border.all(color: _icon == k ? afconRuleColor(_color) : AfcColors.line, width: _icon == k ? 1.6 : 1)), child: Icon(afconRuleIcon(k), size: 16, color: _icon == k ? afconRuleColor(_color) : AfcColors.muted))),
          ]),
          const SizedBox(height: 12),
          // Couleur
          Text(_s(l, 'color'), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in kRuleColorKeys)
              GestureDetector(onTap: () => setState(() => _color = k), child: Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, color: afconRuleColor(k), border: Border.all(color: _color == k ? AfcColors.text : Colors.white, width: _color == k ? 2 : 1)))),
          ]),
          const SizedBox(height: 14),
          // Langues
          Text(_s(l, 'langs'), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final lg in kRuleLangs)
              GestureDetector(onTap: () => setState(() => _lang = lg), child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6), decoration: BoxDecoration(color: _lang == lg ? AfcColors.green : Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: _lang == lg ? AfcColors.green : AfcColors.line)), child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(lg.toUpperCase(), style: TextStyle(color: _lang == lg ? Colors.white : AfcColors.text, fontSize: 10.5, fontWeight: FontWeight.w900)),
                if (_filled(lg)) ...[const SizedBox(width: 4), Container(width: 5, height: 5, decoration: BoxDecoration(color: _lang == lg ? AfcColors.yellow : AfcColors.green, shape: BoxShape.circle))],
              ]))),
          ]),
          const SizedBox(height: 10),
          TextField(controller: _titles[_lang], decoration: _dec(_s(l, 'rtitle')), style: const TextStyle(fontSize: 12.5, color: AfcColors.text)),
          const SizedBox(height: 10),
          TextField(controller: _bodys[_lang], maxLines: 6, decoration: _dec('${_s(l, 'body')}  ·  # titre  - puce  1. étape'), style: const TextStyle(fontSize: 12, color: AfcColors.text, height: 1.4)),
          const SizedBox(height: 14),
          // Médias
          Text('${_s(l, 'media')} (${_media.length})', style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SizedBox(height: 84, child: ListView(scrollDirection: Axis.horizontal, children: [
            _addTile(Icons.photo_library_rounded, _s(l, 'photo'), AfcColors.cyan, () => _pickMedia(false, l)),
            _addTile(Icons.videocam_rounded, _s(l, 'video'), AfcColors.red, () => _pickMedia(true, l)),
            for (final m in _media)
              Container(width: 112, height: 84, margin: const EdgeInsets.only(right: 8), child: Stack(fit: StackFit.expand, children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: m.isVideo ? Container(color: AfcColors.greenDeep, child: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 30)) : CachedNetworkImage(imageUrl: m.url, fit: BoxFit.cover, memCacheWidth: 360)),
                Positioned(top: 4, right: 4, child: GestureDetector(onTap: () => setState(() => _media = _media.where((e) => e.url != m.url).toList()), child: Container(width: 22, height: 22, decoration: BoxDecoration(color: AfcColors.greenDeep.withOpacity(0.85), shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 13, color: Colors.white)))),
              ])),
          ])),
          if (_uploading) ...[const SizedBox(height: 6), Text(l.f('media_uploading'), style: const TextStyle(color: AfcColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w700))],
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text(_s(l, 'active'), style: const TextStyle(color: AfcColors.text, fontSize: 12, fontWeight: FontWeight.w700))),
            Switch.adaptive(value: _active, activeColor: AfcColors.green, onChanged: (v) => setState(() => _active = v)),
          ]),
          if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: const TextStyle(color: AfcColors.red, fontSize: 11, fontWeight: FontWeight.w700))],
        ])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(width: double.infinity, height: 50, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AfcColors.green, disabledBackgroundColor: AfcColors.green.withOpacity(0.4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: (_saving || _uploading) ? null : () => _save(l),
            child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white)) : Text(l.f('save'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
          )),
        )),
      ]),
    );
  }

  Widget _addTile(IconData i, String label, Color c, VoidCallback onTap) => GestureDetector(
        onTap: _uploading ? null : onTap,
        child: Container(width: 112, height: 84, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: c.withOpacity(0.07), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withOpacity(0.35), width: 1.4)), alignment: Alignment.center,
          child: _uploading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AfcColors.green)) : Column(mainAxisSize: MainAxisSize.min, children: [Icon(i, color: c, size: 22), const SizedBox(height: 3), Text(label, style: TextStyle(color: c, fontSize: 9.5, fontWeight: FontWeight.w800))])),
      );

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint, hintStyle: const TextStyle(color: AfcColors.faint, fontSize: 11.5),
        filled: true, fillColor: Colors.white.withOpacity(0.85),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: AfcColors.green.withOpacity(0.22))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: AfcColors.green, width: 1.4)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      );
}
