// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/rules/afcon_rules_page.dart
// 📖 RÈGLES DU TOURNOI — Design éditorial moderne
// ─ Hero banner avec statistiques
// ─ Sélecteur de langue interactif
// ─ Recherche intelligente
// ─ Timeline verticale numérotée
// ─ Cartes riches avec aperçus et badges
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
  'en': ['Tournament Rules', 'Everything about AFCON 2027', 'Manage (admin)', 'No rules published', 'Content is being prepared.', 'Video', 'Open stadiums map', 'Search rules...', 'Featured', 'langs', 'media', 'Try another search'],
  'fr': ['Règles du Tournoi', 'Tout savoir sur la CAN 2027', 'Gérer (admin)', 'Aucune règle publiée', 'Le contenu est en préparation.', 'Vidéo', 'Ouvrir la carte des stades', 'Rechercher des règles...', 'À la une', 'langues', 'médias', 'Essayez une autre recherche'],
  'sw': ['Kanuni za Mashindano', 'Kila kitu kuhusu CAN 2027', 'Simamia (admin)', 'Hakuna kanuni', 'Maudhui yanaandaliwa.', 'Video', 'Fungua ramani ya viwanja', 'Tafuta kanuni...', 'Maalum', 'lugha', 'media', 'Jaribu utafutaji mwingine'],
  'pt': ['Regras do Torneio', 'Tudo sobre o CAN 2027', 'Gerir (admin)', 'Sem regras publicadas', 'Conteúdo em preparação.', 'Vídeo', 'Abrir mapa dos estádios', 'Procurar regras...', 'Destaque', 'idiomas', 'mídia', 'Tente outra pesquisa'],
  'ar': ['قوانين البطولة', 'كل شيء عن كأس إفريقيا 2027', 'إدارة (مسؤول)', 'لا توجد قوانين', 'المحتوى قيد الإعداد.', 'فيديو', 'افتح خريطة الملاعب', 'ابحث عن قوانين...', 'مميز', 'لغات', 'وسائط', 'جرّب بحثًا آخر'],
};

class AfconRulesPage extends ConsumerStatefulWidget {
  const AfconRulesPage({super.key});
  @override
  ConsumerState<AfconRulesPage> createState() => _AfconRulesPageState();
}

class _AfconRulesPageState extends ConsumerState<AfconRulesPage> {
  final _expanded = <String>{};
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconRulesProvider.notifier).ensureLoaded());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> _t(AfcLang l) => _pageT[l.code] ?? _pageT['en']!;

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final t = _t(l);
    final state = ref.watch(afconRulesProvider);
    final sections = state.active;

    // Filtrage par recherche
    final filtered = _searchQuery.isEmpty
        ? sections
        : sections.where((s) {
            final title = s.localizedTitle(l.code).toLowerCase();
            final body = s.localizedBody(l.code).toLowerCase();
            final q = _searchQuery.toLowerCase();
            return title.contains(q) || body.contains(q);
          }).toList();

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
              // App bar
              SliverAppBar(
                pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 52,
                backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
                iconTheme: const IconThemeData(color: AfcColors.text),
                flexibleSpace: afcGlassFlex(),
                leading: IconButton(iconSize: 20, icon: const Icon(Icons.arrow_back_rounded, color: AfcColors.text), onPressed: () => Navigator.of(context).maybePop()),
                title: afcBarTitle(t[0], t[1]),
                actions: [
                  if (state.isAdmin)
                    IconButton(tooltip: t[2], iconSize: 18, icon: const Icon(Icons.admin_panel_settings_rounded, color: AfcColors.red), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesAdminPage()))),
                  IconButton(tooltip: l.f('refresh'), iconSize: 18, icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(afconRulesProvider.notifier).refresh()),
                  const SizedBox(width: 6),
                ],
              ),

              // Contenu
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 30),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // Hero banner
                    _HeroBanner(
                      totalSections: sections.length,
                      totalMedia: sections.fold(0, (sum, s) => sum + s.media.length),
                      totalLangs: sections.fold(0, (sum, s) => sum + (s.filledLangs.isNotEmpty ? 1 : 0)),
                    ),
                    const SizedBox(height: 16),

                    // Langue
                    _LangIndicator(lang: l.code),
                    const SizedBox(height: 16),

                    // Recherche
                    _SearchBar(
                      controller: _searchCtrl,
                      hintText: t[7],
                      onChanged: (q) => setState(() => _searchQuery = q),
                    ),
                    const SizedBox(height: 20),

                    // Timeline
                    if (state.loading && sections.isEmpty)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 50), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                    else if (sections.isEmpty)
                      _EmptyState(icon: Icons.menu_book_rounded, title: t[3], sub: t[4], color: AfcColors.green)
                    else if (filtered.isEmpty)
                      _EmptyState(icon: Icons.search_off_rounded, title: l.f('no_results'), sub: t[11], color: AfcColors.orange)
                    else
                      _Timeline(
                        sections: filtered,
                        lang: l.code,
                        expanded: _expanded,
                        onToggle: (id) => setState(() => _expanded.contains(id) ? _expanded.remove(id) : _expanded.add(id)),
                        videoLabel: t[5],
                        stadiumLabel: t[6],
                      ),

                    // CTA bas de page
                    const SizedBox(height: 24),
                    _FooterCTA(label: t[6], onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StadiumMapPage()))),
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

// ─── Hero Banner ───
class _HeroBanner extends StatelessWidget {
  final int totalSections, totalMedia, totalLangs;
  const _HeroBanner({required this.totalSections, required this.totalMedia, required this.totalLangs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.green, AfcColors.greenDeep]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.menu_book_rounded, size: 14, color: Colors.white),
            SizedBox(width: 6),
            Text('OFFICIAL', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('Rules & Guidelines', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic)),
        const SizedBox(height: 16),
        Row(children: [
          _StatChip(icon: Icons.subject_rounded, value: '$totalSections', label: 'sections', color: Colors.white),
          const SizedBox(width: 8),
          _StatChip(icon: Icons.perm_media_rounded, value: '$totalMedia', label: 'media', color: Colors.white),
          const SizedBox(width: 8),
          _StatChip(icon: Icons.translate_rounded, value: '$totalLangs', label: 'langs', color: AfcColors.yellow),
        ]),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _StatChip({required this.icon, required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ─── Langue ───
class _LangIndicator extends StatelessWidget {
  final String lang;
  const _LangIndicator({required this.lang});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: AfcColors.green.withOpacity(0.2))),
      child: Row(children: [
        const Icon(Icons.translate_rounded, size: 16, color: AfcColors.green),
        const SizedBox(width: 8),
        Expanded(child: Text('Langue : ${lang.toUpperCase()}', style: const TextStyle(color: AfcColors.text, fontSize: 12, fontWeight: FontWeight.w800))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: AfcColors.yellow.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
          child: const Text('AUTO', style: TextStyle(color: AfcColors.orange, fontSize: 9, fontWeight: FontWeight.w900)),
        ),
      ]),
    );
  }
}

// ─── Recherche ───
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.controller, required this.hintText, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(color: AfcColors.text, fontSize: 13),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: AfcColors.faint, fontSize: 12),
        prefixIcon: const Icon(Icons.search_rounded, color: AfcColors.green, size: 18),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(icon: const Icon(Icons.close_rounded, size: 16, color: AfcColors.muted), onPressed: () { controller.clear(); onChanged(''); })
            : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.85),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AfcColors.green.withOpacity(0.22))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AfcColors.green, width: 1.4)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}

// ─── Timeline ───
class _Timeline extends StatelessWidget {
  final List<AfconRuleSection> sections;
  final String lang;
  final Set<String> expanded;
  final ValueChanged<String> onToggle;
  final String videoLabel, stadiumLabel;

  const _Timeline({required this.sections, required this.lang, required this.expanded, required this.onToggle, required this.videoLabel, required this.stadiumLabel});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < sections.length; i++)
        _TimelineItem(
          index: i + 1,
          section: sections[i],
          lang: lang,
          isExpanded: expanded.contains(sections[i].id),
          onToggle: () => onToggle(sections[i].id),
          videoLabel: videoLabel,
          stadiumLabel: stadiumLabel,
          isLast: i == sections.length - 1,
        ),
    ]);
  }
}

class _TimelineItem extends StatelessWidget {
  final int index;
  final AfconRuleSection section;
  final String lang;
  final bool isExpanded, isLast;
  final VoidCallback onToggle;
  final String videoLabel, stadiumLabel;

  const _TimelineItem({required this.index, required this.section, required this.lang, required this.isExpanded, required this.onToggle, required this.videoLabel, required this.stadiumLabel, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final color = afconRuleColor(section.colorKey);
    final title = section.localizedTitle(lang);
    final body = section.localizedBody(lang);
    final preview = _getPreview(body);

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Timeline rail
        SizedBox(width: 40, child: Column(children: [
          Container(
            width: 28, height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: color.withOpacity(0.5), width: 2)),
            child: Text('$index', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900)),
          ),
          if (!isLast) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: color.withOpacity(0.25))),
        ])),

        // Carte
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AfcGlass(
              radius: 20, padding: EdgeInsets.zero,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Header cliquable
                InkWell(
                  onTap: onToggle,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Titre + badges
                      Row(children: [
                        Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12), border: Border.all(color: color.withOpacity(0.3))), child: Icon(afconRuleIcon(section.iconKey), color: color, size: 18)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Flexible(child: Text(title.isEmpty ? '—' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w900))),
                            if (index == 1) ...[
                              const SizedBox(width: 6),
                              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(8)), child: const Text('FEATURED', style: TextStyle(color: AfcColors.greenDeep, fontSize: 8, fontWeight: FontWeight.w900))),
                            ],
                          ]),
                          if (preview.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.3)),
                          ],
                        ])),
                        AnimatedRotation(turns: isExpanded ? 0.5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.expand_more_rounded, color: AfcColors.muted, size: 20)),
                      ]),

                      // Stats
                      const SizedBox(height: 10),
                      Row(children: [
                        // Langues remplies
                        for (final l in kRuleLangs)
                          Container(
                            margin: const EdgeInsetsDirectional.only(end: 3),
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(color: section.filledLangs.contains(l) ? color.withOpacity(0.15) : Colors.transparent, borderRadius: BorderRadius.circular(6), border: Border.all(color: section.filledLangs.contains(l) ? color.withOpacity(0.4) : AfcColors.line)),
                            child: Text(l.toUpperCase(), style: TextStyle(color: section.filledLangs.contains(l) ? color : AfcColors.faint, fontSize: 8, fontWeight: FontWeight.w900)),
                          ),
                        const Spacer(),
                        // Médias
                        if (section.media.isNotEmpty) ...[
                          Icon(Icons.photo_library_rounded, size: 12, color: AfcColors.cyan),
                          const SizedBox(width: 3),
                          Text('${section.media.length}', style: const TextStyle(color: AfcColors.cyan, fontSize: 10, fontWeight: FontWeight.w800)),
                        ],
                      ]),
                    ]),
                  ),
                ),

                // Contenu déplié
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Divider(height: 1, color: AfcColors.line),
                      const SizedBox(height: 12),
                      ..._renderBody(body),
                      if (section.media.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _MediaRail(media: section.media, lang: lang, videoLabel: videoLabel),
                      ],
                      if (section.iconKey == 'stadium') ...[
                        const SizedBox(height: 14),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StadiumMapPage())),
                            style: OutlinedButton.styleFrom(foregroundColor: AfcColors.green, side: BorderSide(color: AfcColors.green.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                            icon: const Icon(Icons.map_rounded, size: 16),
                            label: Text(stadiumLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  String _getPreview(String body) {
    final lines = body.split('\n').where((l) => l.trim().isNotEmpty).take(2).toList();
    if (lines.isEmpty) return '';
    final preview = lines.join(' · ');
    return preview.length > 120 ? '${preview.substring(0, 120)}...' : preview;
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
      out.add(Padding(padding: const EdgeInsets.only(top: 8, bottom: 6), child: Text(line.substring(2), style: const TextStyle(color: AfcColors.green, fontSize: 13, fontWeight: FontWeight.w900))));
    } else if (line.startsWith('- ') || line.startsWith('• ')) {
      out.add(Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(margin: const EdgeInsets.only(top: 5), width: 6, height: 6, decoration: const BoxDecoration(color: AfcColors.yellow, shape: BoxShape.circle)),
        const SizedBox(width: 9),
        Expanded(child: Text(line.substring(2), style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.5))),
      ])));
    } else if (numRe.hasMatch(line)) {
      final m = numRe.firstMatch(line)!;
      out.add(Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: Text(m.group(1)!, style: const TextStyle(color: AfcColors.green, fontSize: 10, fontWeight: FontWeight.w900))),
        const SizedBox(width: 9),
        Expanded(child: Text(m.group(2)!, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.5))),
      ])));
    } else {
      out.add(Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(line, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.5))));
    }
  }
  return out;
}

// ─── Rail médias ───
class _MediaRail extends StatelessWidget {
  final List<AfconRuleMedia> media;
  final String lang, videoLabel;
  const _MediaRail({required this.media, required this.lang, required this.videoLabel});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = media[i];
          final cap = pickRuleLang(m.caption, lang);
          return SizedBox(
            width: 200,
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

// ─── États vides ───
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Color color;
  const _EmptyState({required this.icon, required this.title, required this.sub, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.2))),
      child: Column(children: [
        Container(width: 60, height: 60, decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 30)),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11, height: 1.4)),
      ]),
    );
  }
}

// ─── CTA bas de page ───
class _FooterCTA extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _FooterCTA({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.lime.withOpacity(0.15), Colors.white.withOpacity(0.8), AfcColors.yellow.withOpacity(0.18)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AfcColors.green.withOpacity(0.3)),
        ),
        child: Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.12), shape: BoxShape.circle), child: const Icon(Icons.stadium_rounded, color: AfcColors.green, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w800))),
          const Icon(Icons.chevron_right_rounded, color: AfcColors.green, size: 22),
        ]),
      ),
    );
  }
}
