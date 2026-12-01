// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/rules/afcon_rules_page.dart
// 📖 RÈGLES DU TOURNOI — design éditorial riche (frise numérotée)
// ─ Hero bannière · sélecteur de langue interactif (Auto + 5) · recherche
// ─ Frise verticale : cartes riches (aperçu · langues remplies · médias)
// ─ Rendu riche (titres/puces/numéros) · photos + vidéos · admin au coin
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../models/afcon_rules_models.dart';
import '../../providers/afcon_rules_provider.dart';
import '../../widgets/afcon_ui_kit.dart';
import '../../widgets/fanzone_strings.dart';
import '../stadiums/stadium_map_page.dart';
import 'rules_admin_page.dart';

const _pageT = <String, List<String>>{
  'en': ['Tournament Rules', 'Everything about AFCON 2027', 'Displayed in', 'Manage (admin)', 'No rules published', 'Content is being prepared.', 'Video', 'Open stadiums map', 'Auto', 'Search a rule…', 'Featured', 'langs', 'media', 'No result', 'Try another keyword.'],
  'fr': ['Règles du Tournoi', 'Tout savoir sur la CAN 2027', 'Affiché en', 'Gérer (admin)', 'Aucune règle publiée', 'Le contenu est en préparation.', 'Vidéo', 'Ouvrir la carte des stades', 'Auto', 'Rechercher une règle…', 'À la une', 'langues', 'médias', 'Aucun résultat', 'Essayez un autre mot-clé.'],
  'sw': ['Kanuni za Mashindano', 'Kila kitu kuhusu CAN 2027', 'Inaonyeshwa kwa', 'Simamia (admin)', 'Hakuna kanuni', 'Maudhui yanaandaliwa.', 'Video', 'Fungua ramani ya viwanja', 'Otomatiki', 'Tafuta kanuni…', 'Maalum', 'lugha', 'media', 'Hakuna matokeo', 'Jaribu neno lingine.'],
  'pt': ['Regras do Torneio', 'Tudo sobre o CAN 2027', 'Exibido em', 'Gerir (admin)', 'Sem regras publicadas', 'Conteúdo em preparação.', 'Vídeo', 'Abrir mapa dos estádios', 'Auto', 'Procurar regra…', 'Destaque', 'idiomas', 'média', 'Sem resultado', 'Tente outra palavra.'],
  'ar': ['قوانين البطولة', 'كل شيء عن كأس إفريقيا 2027', 'معروض بـ', 'إدارة (مسؤول)', 'لا توجد قوانين', 'المحتوى قيد الإعداد.', 'فيديو', 'افتح خريطة الملاعب', 'تلقائي', 'ابحث عن قانون…', 'مميز', 'لغات', 'وسائط', 'لا نتائج', 'جرّب كلمة أخرى.'],
};

class AfconRulesPage extends ConsumerStatefulWidget {
  const AfconRulesPage({super.key});
  @override
  ConsumerState<AfconRulesPage> createState() => _AfconRulesPageState();
}

class _AfconRulesPageState extends ConsumerState<AfconRulesPage> {
  final _expanded = <String>{};
  final _search = TextEditingController();
  String? _langOverride;
  String _query = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconRulesProvider.notifier).ensureLoaded());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> _t(AfcLang l) => _pageT[l.code] ?? _pageT['en']!;

  String _preview(String body) {
    final lines = body.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty && !e.startsWith('#')).map((e) => e.replaceFirst(RegExp(r'^(-|•|\d+[\.\)])\s*'), '')).toList();
    final joined = lines.join(' · ');
    if (joined.isEmpty) return '';
    return joined.length > 110 ? '${joined.substring(0, 110)}…' : joined;
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final t = _t(l);
    final state = ref.watch(afconRulesProvider);
    final displayLang = _langOverride ?? l.code;
    final all = state.active;
    final q = _query.trim().toLowerCase();
    final sections = q.isEmpty
        ? all
        : all.where((s) => s.localizedTitle(displayLang).toLowerCase().contains(q) || s.localizedBody(displayLang).toLowerCase().contains(q)).toList();
    final mediaCount = all.fold<int>(0, (s, e) => s + e.media.length);

    return Directionality(
      textDirection: l.dir,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(children: [
          const Positioned.fill(child: AfcPageBackground()),
          RefreshIndicator(
            color: AfcColors.green,
            onRefresh: () => ref.read(afconRulesProvider.notifier).refresh(),
            child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
              SliverAppBar(
                pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 52,
                backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
                iconTheme: const IconThemeData(color: AfcColors.text),
                flexibleSpace: afcGlassFlex(),
                leading: IconButton(iconSize: 20, icon: const Icon(Icons.arrow_back_rounded, color: AfcColors.text), onPressed: () => Navigator.of(context).maybePop()),
                title: afcBarTitle(t[0], t[1]),
                actions: [
                  if (state.isAdmin)
                    IconButton(tooltip: t[3], iconSize: 18, icon: const Icon(Icons.admin_panel_settings_rounded, color: AfcColors.red), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesAdminPage()))),
                  IconButton(tooltip: l.f('refresh'), iconSize: 18, icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(afconRulesProvider.notifier).refresh()),
                  const SizedBox(width: 6),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 30),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _Hero(t: t, sections: all.length, media: mediaCount),
                    const SizedBox(height: 10),
                    _LangBar(t: t, override: _langOverride, current: l.code, onPick: (c) => setState(() => _langOverride = c)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(color: AfcColors.text, fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: t[9],
                        hintStyle: const TextStyle(color: AfcColors.faint, fontSize: 12),
                        prefixIcon: const Icon(Icons.search_rounded, color: AfcColors.green, size: 18),
                        suffixIcon: _query.isNotEmpty ? IconButton(icon: const Icon(Icons.close_rounded, size: 16, color: AfcColors.muted), onPressed: () { _search.clear(); setState(() => _query = ''); }) : null,
                        filled: true, fillColor: Colors.white.withOpacity(0.85),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AfcColors.green.withOpacity(0.22))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AfcColors.green, width: 1.4)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (state.loading && all.isEmpty)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 50), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                    else if (all.isEmpty)
                      _Empty(icon: Icons.menu_book_rounded, title: t[4], sub: t[5], color: AfcColors.green)
                    else if (sections.isEmpty)
                      _Empty(icon: Icons.search_off_rounded, title: t[13], sub: t[14], color: AfcColors.orange)
                    else
                      for (var i = 0; i < sections.length; i++)
                        _TimelineItem(
                          index: i,
                          last: i == sections.length - 1,
                          featured: i == 0 && q.isEmpty,
                          featuredLabel: t[10],
                          section: sections[i],
                          lang: displayLang,
                          videoLabel: t[6],
                          stadiumLabel: t[7],
                          expanded: _expanded.contains(sections[i].id),
                          onToggle: () => setState(() => _expanded.contains(sections[i].id) ? _expanded.remove(sections[i].id) : _expanded.add(sections[i].id)),
                          onStadiums: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StadiumMapPage())),
                          preview: _preview(sections[i].localizedBody(displayLang)),
                        ),
                    const SizedBox(height: 14),
                    _FooterCta(label: t[7], onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StadiumMapPage()))),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends StatelessWidget {
  final List<String> t;
  final int sections, media;
  const _Hero({required this.t, required this.sections, required this.media});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 150,
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.greenDeep, AfcColors.green, Color(0xFF0E8A52)])),
          child: Stack(children: [
            PositionedDirectional(end: -16, bottom: -22, child: Icon(Icons.emoji_events_rounded, size: 130, color: Colors.white.withOpacity(0.12))),
            PositionedDirectional(start: -28, top: -32, child: Container(width: 96, height: 96, decoration: BoxDecoration(shape: BoxShape.circle, color: AfcColors.yellow.withOpacity(0.14)))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.menu_book_rounded, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(t[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(t[1], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1.15)),
                const Spacer(),
                Row(children: [
                  _statChip(Icons.subject_rounded, '$sections', Colors.white),
                  const SizedBox(width: 7),
                  _statChip(Icons.perm_media_rounded, '$media', Colors.white),
                  const SizedBox(width: 7),
                  _statChip(Icons.translate_rounded, '${kRuleLangs.length}', AfcColors.yellow),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _statChip(IconData icon, String v, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: fg),
        const SizedBox(width: 5),
        Text(v, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌐 BARRE DE LANGUE INTERACTIVE
// ═══════════════════════════════════════════════════════════════════════════

class _LangBar extends StatelessWidget {
  final List<String> t;
  final String? override;
  final String current;
  final ValueChanged<String?> onPick;
  const _LangBar({required this.t, required this.override, required this.current, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final shown = (override ?? current).toUpperCase();
    return AfcGlass(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      tint: AfcColors.green.withOpacity(0.06),
      border: AfcColors.green.withOpacity(0.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.translate_rounded, size: 16, color: AfcColors.green),
          const SizedBox(width: 8),
          Expanded(child: Text('${t[2]} : $shown', style: const TextStyle(color: AfcColors.text, fontSize: 11.5, fontWeight: FontWeight.w800))),
          if (override == null) Text(t[8], style: const TextStyle(color: AfcColors.faint, fontSize: 9)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          _pill('auto', t[8], override == null, () => onPick(null)),
          for (final c in kRuleLangs) _pill(c, c.toUpperCase(), override == c, () => onPick(c)),
        ]),
      ]),
    );
  }

  Widget _pill(String code, String label, bool sel, VoidCallback onTap) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(color: sel ? AfcColors.green : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: sel ? AfcColors.green : AfcColors.line)),
        child: Text(label, style: TextStyle(color: sel ? Colors.white : AfcColors.muted, fontSize: 10, fontWeight: FontWeight.w800)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧵 FRISE NUMÉROTÉE + CARTE RICHE
// ═══════════════════════════════════════════════════════════════════════════

class _TimelineItem extends StatelessWidget {
  final int index;
  final bool last, featured, expanded;
  final String featuredLabel, lang, videoLabel, stadiumLabel, preview;
  final AfconRuleSection section;
  final VoidCallback onToggle, onStadiums;
  const _TimelineItem({required this.index, required this.last, required this.featured, required this.featuredLabel, required this.section, required this.lang, required this.videoLabel, required this.stadiumLabel, required this.expanded, required this.onToggle, required this.onStadiums, required this.preview});

  @override
  Widget build(BuildContext context) {
    final color = afconRuleColor(section.colorKey);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Gouttière numérotée
        SizedBox(width: 38, child: Column(children: [
          Container(
            width: 26, height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color.withOpacity(0.14), shape: BoxShape.circle, border: Border.all(color: color.withOpacity(0.5), width: 1.5)),
            child: Text('${index + 1}', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
          ),
          if (!last) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 3), color: color.withOpacity(0.22))),
        ])),
        // Carte
        Expanded(child: _Card(section: section, lang: lang, videoLabel: videoLabel, stadiumLabel: stadiumLabel, expanded: expanded, onToggle: onToggle, onStadiums: onStadiums, preview: preview, featured: featured, featuredLabel: featuredLabel)),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final AfconRuleSection section;
  final String lang, videoLabel, stadiumLabel, preview, featuredLabel;
  final bool expanded, featured;
  final VoidCallback onToggle, onStadiums;
  const _Card({required this.section, required this.lang, required this.videoLabel, required this.stadiumLabel, required this.expanded, required this.onToggle, required this.onStadiums, required this.preview, required this.featured, required this.featuredLabel});

  @override
  Widget build(BuildContext context) {
    final color = afconRuleColor(section.colorKey);
    final title = section.localizedTitle(lang);
    final body = section.localizedBody(lang);
    final nImg = section.media.where((m) => !m.isVideo).length;
    final nVid = section.media.where((m) => m.isVideo).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AfcGlass(
        radius: 20, padding: EdgeInsets.zero,
        border: featured ? AfcColors.yellow.withOpacity(0.6) : AfcColors.glassBorder,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12), border: Border.all(color: color.withOpacity(0.3))), child: Icon(afconRuleIcon(section.iconKey), color: color, size: 20)),
                  const SizedBox(width: 11),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(title.isEmpty ? '—' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13.5, fontWeight: FontWeight.w900))),
                      if (featured) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(8)), child: Text(featuredLabel, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 7.5, fontWeight: FontWeight.w900)))],
                    ]),
                    if (preview.isNotEmpty) ...[const SizedBox(height: 2), Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.35))],
                  ])),
                  AnimatedRotation(turns: expanded ? 0.5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.expand_more_rounded, color: AfcColors.muted, size: 22)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  // Langues remplies
                  for (final c in kRuleLangs)
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(color: section.filledLangs.contains(c) ? color.withOpacity(0.14) : Colors.transparent, borderRadius: BorderRadius.circular(6), border: Border.all(color: section.filledLangs.contains(c) ? color.withOpacity(0.4) : AfcColors.line)),
                      child: Text(c.toUpperCase(), style: TextStyle(color: section.filledLangs.contains(c) ? color : AfcColors.faint, fontSize: 7.5, fontWeight: FontWeight.w900)),
                    ),
                  const Spacer(),
                  if (nImg > 0) ...[const Icon(Icons.photo_library_rounded, size: 13, color: AfcColors.cyan), const SizedBox(width: 3), Text('$nImg', style: const TextStyle(color: AfcColors.cyan, fontSize: 10, fontWeight: FontWeight.w800)), const SizedBox(width: 8)],
                  if (nVid > 0) ...[const Icon(Icons.videocam_rounded, size: 13, color: AfcColors.red), const SizedBox(width: 3), Text('$nVid', style: const TextStyle(color: AfcColors.red, fontSize: 10, fontWeight: FontWeight.w800))],
                ]),
              ]),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Divider(height: 1, color: AfcColors.line),
                const SizedBox(height: 10),
                ..._renderBody(body),
                if (section.media.isNotEmpty) ...[const SizedBox(height: 12), _MediaRail(media: section.media, lang: lang, videoLabel: videoLabel)],
                if (section.iconKey == 'stadium') ...[
                  const SizedBox(height: 12),
                  Align(alignment: AlignmentDirectional.centerStart, child: OutlinedButton.icon(
                    onPressed: onStadiums,
                    style: OutlinedButton.styleFrom(foregroundColor: AfcColors.green, side: BorderSide(color: AfcColors.green.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    icon: const Icon(Icons.map_rounded, size: 16),
                    label: Text(stadiumLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  )),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Rendu riche du corps ───
List<Widget> _renderBody(String body) {
  final out = <Widget>[];
  final numRe = RegExp(r'^(\d+)[\.\)]\s*(.*)$');
  for (final raw in body.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) { out.add(const SizedBox(height: 6)); continue; }
    if (line.startsWith('# ')) {
      out.add(Padding(padding: const EdgeInsets.only(top: 6, bottom: 5), child: Text(line.substring(2), style: const TextStyle(color: AfcColors.green, fontSize: 12.5, fontWeight: FontWeight.w900))));
    } else if (line.startsWith('- ') || line.startsWith('• ')) {
      out.add(Padding(padding: const EdgeInsets.only(bottom: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(margin: const EdgeInsets.only(top: 5), width: 6, height: 6, decoration: const BoxDecoration(color: AfcColors.yellow, shape: BoxShape.circle)),
        const SizedBox(width: 9),
        Expanded(child: Text(line.substring(2), style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.45))),
      ])));
    } else if (numRe.hasMatch(line)) {
      final m = numRe.firstMatch(line)!;
      out.add(Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: Text(m.group(1)!, style: const TextStyle(color: AfcColors.green, fontSize: 10, fontWeight: FontWeight.w900))),
        const SizedBox(width: 9),
        Expanded(child: Text(m.group(2)!, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.45))),
      ])));
    } else {
      out.add(Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(line, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.5))));
    }
  }
  return out;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ RAIL MÉDIAS + LECTEUR VIDÉO
// ═══════════════════════════════════════════════════════════════════════════

class _MediaRail extends StatelessWidget {
  final List<AfconRuleMedia> media;
  final String lang, videoLabel;
  const _MediaRail({required this.media, required this.lang, required this.videoLabel});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = media[i];
          final cap = pickRuleLang(m.caption, lang);
          return SizedBox(
            width: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(fit: StackFit.expand, children: [
                if (m.isVideo) _VideoThumb(url: m.url) else _ImageThumb(url: m.url),
                if (cap.isNotEmpty)
                  PositionedDirectional(start: 0, end: 0, bottom: 0, child: Container(padding: const EdgeInsets.fromLTRB(8, 14, 8, 6), decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withOpacity(0.7)])), child: Text(cap, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.25)))),
                if (m.isVideo)
                  PositionedDirectional(top: 6, start: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: AfcColors.red, borderRadius: BorderRadius.circular(9)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.videocam_rounded, size: 11, color: Colors.white), const SizedBox(width: 4), Text(videoLabel, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900))]))),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _ImageThumb extends StatelessWidget {
  final String url;
  const _ImageThumb({required this.url});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog(context: context, builder: (_) => GestureDetector(onTap: () => Navigator.pop(context), child: Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.all(12), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain, filterQuality: FilterQuality.high))))),
      child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: AfcColors.line, child: const Icon(Icons.broken_image_rounded, color: AfcColors.faint))),
    );
  }
}

class _VideoThumb extends StatelessWidget {
  final String url;
  const _VideoThumb({required this.url});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog(context: context, builder: (_) => _VideoPlayerDialog(url: url)),
      child: Container(color: AfcColors.greenDeep, child: const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 46))),
    );
  }
}

class _VideoPlayerDialog extends StatefulWidget {
  final String url;
  const _VideoPlayerDialog({required this.url});
  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  late final VideoPlayerController _c;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _c.setLooping(true);
    _c.initialize().then((_) { if (mounted) { setState(() => _ready = true); _c.play(); } }).catchError((_) {});
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: _ready
          ? GestureDetector(
              onTap: () => setState(() => _c.value.isPlaying ? _c.pause() : _c.play()),
              child: AspectRatio(aspectRatio: _c.value.aspectRatio == 0 ? 16 / 9 : _c.value.aspectRatio, child: Stack(alignment: Alignment.bottomCenter, children: [
                VideoPlayer(_c),
                VideoProgressIndicator(_c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: AfcColors.yellow, bufferedColor: Colors.white24, backgroundColor: Colors.white12)),
                if (!_c.value.isPlaying) const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white70, size: 54)),
              ])),
            )
          : const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(color: AfcColors.yellow))),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 ÉTATS VIDES + CTA
// ═══════════════════════════════════════════════════════════════════════════

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Color color;
  const _Empty({required this.icon, required this.title, required this.sub, required this.color});
  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
        child: Column(children: [
          Container(width: 62, height: 62, decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 30)),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 13.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11, height: 1.4)),
        ]),
      ),
    );
  }
}

class _FooterCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _FooterCta({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AfcGlass(
        radius: 20,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.lime.withOpacity(0.18), Colors.white.withOpacity(0.8), AfcColors.yellow.withOpacity(0.2)]),
        border: AfcColors.green.withOpacity(0.3),
        child: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.12), shape: BoxShape.circle), child: const Icon(Icons.stadium_rounded, color: AfcColors.green, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(color: AfcColors.text, fontSize: 12.5, fontWeight: FontWeight.w800))),
          const Icon(Icons.chevron_right_rounded, color: AfcColors.green, size: 20),
        ]),
      ),
    );
  }
}
