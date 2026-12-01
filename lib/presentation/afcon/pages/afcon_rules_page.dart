// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/rules/afcon_rules_page.dart
// 📖 RÈGLES DU TOURNOI — client · affichage auto dans la langue de l'appareil
// ─ Rubriques dépliables · rendu riche (titres/puces/numéros) · photos + vidéos
// ─ Bouton admin au coin (rôle admin) → espace de gestion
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
  'en': ['Tournament Rules', 'Everything about AFCON 2027', 'Displayed in', 'Manage (admin)', 'No rules published', 'Content is being prepared.', 'Video', 'Open stadiums map', 'Auto: device language'],
  'fr': ['Règles du Tournoi', 'Tout savoir sur la CAN 2027', 'Affiché en', 'Gérer (admin)', 'Aucune règle publiée', 'Le contenu est en préparation.', 'Vidéo', 'Ouvrir la carte des stades', 'Auto : langue de l\'appareil'],
  'sw': ['Kanuni za Mashindano', 'Kila kitu kuhusu CAN 2027', 'Inaonyeshwa kwa', 'Simamia (admin)', 'Hakuna kanuni', 'Maudhui yanaandaliwa.', 'Video', 'Fungua ramani ya viwanja', 'Otomatiki: lugha ya kifaa'],
  'pt': ['Regras do Torneio', 'Tudo sobre o CAN 2027', 'Exibido em', 'Gerir (admin)', 'Sem regras publicadas', 'Conteúdo em preparação.', 'Vídeo', 'Abrir mapa dos estádios', 'Auto: idioma do dispositivo'],
  'ar': ['قوانين البطولة', 'كل شيء عن كأس إفريقيا 2027', 'معروض بـ', 'إدارة (مسؤول)', 'لا توجد قوانين', 'المحتوى قيد الإعداد.', 'فيديو', 'افتح خريطة الملاعب', 'تلقائي: لغة الجهاز'],
};

class AfconRulesPage extends ConsumerStatefulWidget {
  const AfconRulesPage({super.key});
  @override
  ConsumerState<AfconRulesPage> createState() => _AfconRulesPageState();
}

class _AfconRulesPageState extends ConsumerState<AfconRulesPage> {
  final _expanded = <String>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconRulesProvider.notifier).ensureLoaded());
  }

  List<String> _t(AfcLang l) => _pageT[l.code] ?? _pageT['en']!;

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final t = _t(l);
    final state = ref.watch(afconRulesProvider);
    final sections = state.active;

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
                    // 🌐 Indicateur de langue intelligente
                    AfcGlass(
                      radius: 16, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      tint: AfcColors.green.withOpacity(0.06), border: AfcColors.green.withOpacity(0.2),
                      child: Row(children: [
                        const Icon(Icons.translate_rounded, size: 16, color: AfcColors.green),
                        const SizedBox(width: 8),
                        Expanded(child: Text('${t[2]} : ${l.code.toUpperCase()}', style: const TextStyle(color: AfcColors.text, fontSize: 11.5, fontWeight: FontWeight.w800))),
                        Text(t[8], style: const TextStyle(color: AfcColors.faint, fontSize: 9)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    if (state.loading && sections.isEmpty)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 50), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                    else if (sections.isEmpty)
                      AfcGlass(child: FanEmptyRule(icon: Icons.menu_book_rounded, title: t[4], sub: t[5]))
                    else
                      for (final s in sections)
                        _RuleCard(
                          section: s, lang: l.code, videoLabel: t[6], stadiumLabel: t[7],
                          expanded: _expanded.contains(s.id),
                          onToggle: () => setState(() => _expanded.contains(s.id) ? _expanded.remove(s.id) : _expanded.add(s.id)),
                          onStadiums: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StadiumMapPage())),
                        ),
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

// ─── Carte rubrique dépliable ───
class _RuleCard extends StatelessWidget {
  final AfconRuleSection section;
  final String lang, videoLabel, stadiumLabel;
  final bool expanded;
  final VoidCallback onToggle, onStadiums;
  const _RuleCard({required this.section, required this.lang, required this.videoLabel, required this.stadiumLabel, required this.expanded, required this.onToggle, required this.onStadiums});

  @override
  Widget build(BuildContext context) {
    final color = afconRuleColor(section.colorKey);
    final title = section.localizedTitle(lang);
    final body = section.localizedBody(lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: 20, padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
              child: Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12), border: Border.all(color: color.withOpacity(0.3))), child: Icon(afconRuleIcon(section.iconKey), color: color, size: 20)),
                const SizedBox(width: 11),
                Expanded(child: Text(title.isEmpty ? '—' : title, style: const TextStyle(color: AfcColors.text, fontSize: 13.5, fontWeight: FontWeight.w900, height: 1.2))),
                AnimatedRotation(turns: expanded ? 0.5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.expand_more_rounded, color: AfcColors.muted, size: 22)),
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

// ─── Rail médias : photos (plein écran) + vidéos (lecteur) ───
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
                if (m.isVideo)
                  _VideoThumb(url: m.url)
                else
                  _ImageThumb(url: m.url),
                if (cap.isNotEmpty)
                  PositionedDirectional(
                    start: 0, end: 0, bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
                      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withOpacity(0.7)])),
                      child: Text(cap, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.25)),
                    ),
                  ),
                if (m.isVideo)
                  PositionedDirectional(
                    top: 6, start: 6,
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: AfcColors.red, borderRadius: BorderRadius.circular(9)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.videocam_rounded, size: 11, color: Colors.white), const SizedBox(width: 4), Text(videoLabel, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900))])),
                  ),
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
      onTap: () => showDialog(
        context: context,
        builder: (_) => GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.all(12), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain, filterQuality: FilterQuality.high))),
        ),
      ),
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
    _c.initialize().then((_) {
      if (mounted) { setState(() => _ready = true); _c.play(); }
    }).catchError((_) {});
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
              child: AspectRatio(
                aspectRatio: _c.value.aspectRatio == 0 ? 16 / 9 : _c.value.aspectRatio,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  VideoPlayer(_c),
                  VideoProgressIndicator(_c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: AfcColors.yellow, bufferedColor: Colors.white24, backgroundColor: Colors.white12)),
                  if (!_c.value.isPlaying) const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white70, size: 54)),
                ]),
              ),
            )
          : const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(color: AfcColors.yellow))),
    );
  }
}

// ─── État vide ───
class FanEmptyRule extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  const FanEmptyRule({super.key, required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
      child: Column(children: [
        Container(width: 60, height: 60, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.08), shape: BoxShape.circle), child: Icon(icon, color: AfcColors.green, size: 28)),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11, height: 1.4)),
      ]),
    );
  }
}
