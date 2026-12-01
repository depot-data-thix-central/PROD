// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_page.dart
// 🎉 FAN ZONE CAN 2027 — portail dense (maquette officielle)
// ─ Fil + panneau latéral côte à côte · activités + « À ne pas manquer » dessous
// ─ PAS de compositeur inline : crayon flottant → feuille des types de publication
// ─ Hero banner : photo uploadable par l'ADMIN (coin caméra) · 5 langues + RTL
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/fanzone_models.dart';
import '../../providers/fanzone_provider.dart';
import '../../widgets/afcon_ui_kit.dart';
import '../../widgets/fanzone_admin_sheets.dart';
import '../../widgets/fanzone_cards.dart';
import '../../widgets/fanzone_composer.dart';
import '../../widgets/fanzone_media_picker.dart';
import '../../widgets/fanzone_post_card.dart';
import '../../widgets/fanzone_sidebar.dart';
import '../../widgets/fanzone_strings.dart';
import 'fan_zone_country_page.dart';

// Textes du hero intégrés (évite les clés brutes si fanzone_strings non patché)
const _heroT = <String, List<String>>{
  'en': ['Experience AFCON 2027 together!', 'Share, vote, predict and celebrate with the whole African community!', 'Join the community'],
  'fr': ['Vivez la CAN 2027 ensemble !', 'Partagez, votez, pronostiquez et vibrez avec toute la communauté africaine !', 'Rejoindre la communauté'],
  'sw': ['Ishinde CAN 2027 pamoja!', 'Shiriki, piga kura, tabiri na sherehekea na jamii yote ya Afrika!', 'Jiunge na jamii'],
  'pt': ['Viva o CAN 2027 juntos!', 'Partilhe, vote, prognostique e vibre com toda a comunidade africana!', 'Juntar-se à comunidade'],
  'ar': ['عش كأس إفريقيا 2027 معًا!', 'شارك وصوّت وتوقّع واحتفل مع كل المجتمع الإفريقي!', 'انضم إلى المجتمع'],
};
const _textT = <String, String>{'en': 'Text', 'fr': 'Texte', 'sw': 'Maandishi', 'pt': 'Texto', 'ar': 'نص'};

class FanZonePage extends ConsumerStatefulWidget {
  const FanZonePage({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<FanZonePage> createState() => _FanZonePageState();
}

class _FanZonePageState extends ConsumerState<FanZonePage> {
  final _scroll = ScrollController();
  late int _tab = widget.initialTab.clamp(0, 4);
  String? _heroUrl;
  bool _heroUploading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fanZoneProvider.notifier).ensureLoaded());
    _loadHero();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ─── Hero photo (admin) ───
  Future<void> _loadHero() async {
    try {
      final row = await Supabase.instance.client.from('fan_zone_hero').select('image_url').eq('id', 1).maybeSingle();
      if (row != null && mounted) setState(() => _heroUrl = row['image_url'] as String?);
    } catch (_) {/* table absente → hero dégradé par défaut */}
  }

  Future<void> _editHeroPhoto() async {
    final l = AfcLang.of(context);
    final m = await FanZoneMediaPicker.pick(context, video: false);
    if (m == null || !mounted) return;
    setState(() => _heroUploading = true);
    try {
      await Supabase.instance.client.from('fan_zone_hero').upsert({'id': 1, 'image_url': m.url, 'updated_at': DateTime.now().toUtc().toIso8601String()});
      if (!mounted) return;
      setState(() { _heroUrl = m.url; _heroUploading = false; });
      fanSnack(context, l.f('publish_success'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _heroUploading = false);
      fanSnack(context, l.f('error_generic'), error: true);
    }
  }

  void _sheet(Widget sheet) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => sheet);

  void _goTab(int i) {
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  // ─── Crayon → types de publication ───
  void _composeTypes() {
    final l = AfcLang.of(context);
    final isAdmin = ref.read(isAdminProvider);
    HapticFeedback.mediumImpact();
    final types = <(IconData, String, Color, VoidCallback)>[
      (Icons.text_fields_rounded, _textT[l.code] ?? 'Text', AfcColors.green, _openComposer),
      (Icons.photo_library_rounded, l.f('btn_photo'), AfcColors.cyan, _openComposer),
      (Icons.videocam_rounded, l.f('btn_video'), AfcColors.red, _openComposer),
      if (isAdmin) ...[
        (Icons.poll_rounded, l.f('btn_poll'), AfcColors.orange, () => _sheet(const FanAdminPollSheet())),
        (Icons.emoji_events_rounded, l.f('btn_prediction'), AfcColors.red, () => _sheet(const FanAdminPredictionSheet())),
        (Icons.celebration_rounded, l.f('btn_challenge'), AfcColors.lime, () => _sheet(const FanAdminChallengeSheet())),
        (Icons.event_rounded, l.f('btn_event'), AfcColors.greenDeep, () => _sheet(const FanAdminEventSheet())),
        (Icons.local_fire_department_rounded, l.f('btn_highlight'), AfcColors.orange, () => _sheet(const FanAdminHighlightSheet())),
        (Icons.public_rounded, l.f('btn_space'), AfcColors.cyan, () => _sheet(const FanAdminZoneSheet())),
      ],
    ];
    _sheet(AfcSheetShell(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const AfcSheetHandle(),
            Row(children: [
              const Icon(Icons.edit_rounded, size: 16, color: AfcColors.green),
              const SizedBox(width: 6),
              Text(l.f('btn_publish'), style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 10, children: [
              for (final t in types)
                SizedBox(
                  width: 92,
                  child: GestureDetector(
                    onTap: () { Navigator.pop(context); t.$4(); },
                    child: Column(children: [
                      Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: t.$3.withOpacity(0.12), border: Border.all(color: t.$3.withOpacity(0.3))), child: Icon(t.$1, size: 18, color: t.$3)),
                      const SizedBox(height: 5),
                      Text(t.$2, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 9.5, fontWeight: FontWeight.w800, height: 1.15)),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    ));
  }

  void _openComposer() {
    final key = GlobalKey<FanComposerState>();
    final isAdmin = ref.read(isAdminProvider);
    _sheet(AfcSheetShell(
      heightFactor: 0.7,
      child: Column(children: [
        const AfcSheetHandle(),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: FanComposer(key: key, canOfficial: isAdmin))),
      ]),
    ));
    Future.delayed(const Duration(milliseconds: 350), () => key.currentState?.focus());
  }

  void _openZone(FanZoneCountry z) => Navigator.push(context, MaterialPageRoute(builder: (_) => FanZoneCountryPage(iso: z.iso)));

  void _soon(String name) {
    final l = AfcLang.of(context);
    fanSnack(context, l.f('soon', a: {'name': name}));
  }

  Future<void> _addStory() async {
    final l = AfcLang.of(context);
    final m = await FanZoneMediaPicker.pick(context, video: false);
    if (m == null || !mounted) return;
    final s = await ref.read(fanZoneProvider.notifier).createStory(m.url);
    if (!mounted) return;
    fanSnack(context, s != null ? l.f('story_added') : (ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic')), error: s == null);
  }

  void _viewStory(FanStory s) {
    ref.read(fanZoneProvider.notifier).markStorySeen(s.id);
    showDialog(
      context: context,
      builder: (_) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: Stack(alignment: Alignment.bottomLeft, children: [
            ClipRRect(borderRadius: BorderRadius.circular(20), child: CachedNetworkImage(imageUrl: s.mediaUrl ?? s.thumbUrl, fit: BoxFit.contain, filterQuality: FilterQuality.high)),
            Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: AfcColors.greenDeep.withOpacity(0.85), borderRadius: BorderRadius.circular(12)), child: Text(s.userName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
          ]),
        ),
      ),
    );
  }

  void _profile() {
    final l = AfcLang.of(context);
    final me = ref.read(afconAuthProvider);
    final st = ref.read(fanZoneProvider);
    final points = st.leaderboard.where((e) => e.user.id == me.uid).firstOrNull?.user.points ?? 0;
    final posts = st.posts.where((p) => p.authorId == me.uid).length;
    _sheet(AfcSheetShell(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AfcSheetHandle(),
            FanAvatar(user: me.toFanUser(), size: 64),
            const SizedBox(height: 8),
            Text(me.isSignedIn ? me.displayName : l.f('signed_out'), style: const TextStyle(color: AfcColors.text, fontSize: 16, fontWeight: FontWeight.w900)),
            if (me.isSignedIn) ...[
              const SizedBox(height: 6),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: (me.isAdmin ? AfcColors.red : AfcColors.green).withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Text(me.isAdmin ? l.f('role_admin') : l.f('role_user'), style: TextStyle(color: me.isAdmin ? AfcColors.red : AfcColors.green, fontSize: 10, fontWeight: FontWeight.w900))),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_stat('$points', l.f('profile_points')), _stat('$posts', l.f('profile_posts'))]),
            ],
          ]),
        ),
      ),
    ));
  }

  Widget _stat(String v, String label) => Column(children: [Text(v, style: const TextStyle(color: AfcColors.green, fontSize: 18, fontWeight: FontWeight.w900)), Text(label, style: const TextStyle(color: AfcColors.faint, fontSize: 10.5))]);

  void _media({required bool video}) {
    final l = AfcLang.of(context);
    final wanted = video ? FanMediaType.video : FanMediaType.image;
    final posts = ref.read(fanZoneProvider).posts.where((p) => p.mediaUrl != null && p.mediaType == wanted).toList();
    _sheet(AfcSheetShell(
      heightFactor: 0.8,
      child: Column(children: [
        const AfcSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(video ? l.f('videos_title') : l.f('gallery_title'), style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)))),
        Expanded(
          child: posts.isEmpty
              ? FanEmpty(icon: video ? Icons.smart_display_rounded : Icons.photo_library_rounded, title: l.f('gallery_empty'), sub: '')
              : video
                  ? ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 16), children: [for (final p in posts) FanPostCard(post: p)])
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 5, crossAxisSpacing: 5),
                      itemCount: posts.length,
                      itemBuilder: (_, i) => ClipRRect(borderRadius: BorderRadius.circular(10), child: CachedNetworkImage(imageUrl: posts[i].mediaUrl!, fit: BoxFit.cover)),
                    ),
        ),
      ]),
    ));
  }

  // ───────────────────────── BUILD ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(fanZoneProvider);
    final isAdmin = ref.watch(isAdminProvider);

    return Directionality(
      textDirection: l.dir,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: Colors.white, systemNavigationBarIconBrightness: Brightness.dark),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              const Positioned.fill(child: AfcPageBackground()),
              RefreshIndicator(
                color: AfcColors.green,
                onRefresh: () => ref.read(fanZoneProvider.notifier).refresh(),
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverAppBar(
                      pinned: true, elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 52,
                      backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
                      iconTheme: const IconThemeData(color: AfcColors.text),
                      flexibleSpace: afcGlassFlex(),
                      title: Row(children: [const _Logo(size: 28), const SizedBox(width: 8), Expanded(child: afcBarTitle('${l.f('title')} · CAN 2027', l.f('hosts_line')))]),
                      actions: [
                        if (isAdmin) Container(margin: const EdgeInsetsDirectional.only(end: 2), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.admin_panel_settings_rounded, size: 12, color: AfcColors.red)),
                        IconButton(tooltip: l.f('nav_profile'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.person_rounded, color: AfcColors.text), onPressed: _profile),
                        IconButton(tooltip: l.f('refresh'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(fanZoneProvider.notifier).refresh()),
                        const SizedBox(width: 6),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 90),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _Pills(
                            index: _tab,
                            onChanged: _goTab,
                            items: [(Icons.home_rounded, l.f('tab_home')), (Icons.public_rounded, l.f('tab_countries')), (Icons.emoji_events_rounded, l.f('tab_predictions')), (Icons.how_to_vote_rounded, l.f('tab_votes')), (Icons.event_rounded, l.f('tab_events'))],
                          ),
                          const SizedBox(height: 10),
                          if (state.errorMessage != null) ...[_ErrorBanner(message: state.errorMessage!, onDismiss: () => ref.read(fanZoneProvider.notifier).clearError()), const SizedBox(height: 10)],
                          if (_tab == 0) _home(l, state, isAdmin),
                          if (_tab == 1) _spaces(l, state, isAdmin),
                          if (_tab == 2) _predictions(l, state, isAdmin),
                          if (_tab == 3) _votes(l, state, isAdmin),
                          if (_tab == 4) _events(l, state, isAdmin),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
              // ✏️ Crayon flottant → types de publication
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: SafeArea(
                  top: false, minimum: const EdgeInsets.only(bottom: 12),
                  child: Center(
                    child: GestureDetector(
                      onTap: _composeTypes,
                      child: Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.lime, AfcColors.green]),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                        ),
                        child: const Icon(Icons.edit_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── ACCUEIL : FIL + LATÉRAL ─────────────────────────

  Widget _home(AfcLang l, FanZoneState state, bool isAdmin) {
    final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Hero(l: l, imageUrl: _heroUrl, isAdmin: isAdmin, uploading: _heroUploading, onEditPhoto: _editHeroPhoto, onJoin: _composeTypes),
      const SizedBox(height: 10),
      if (state.isLoading && state.posts.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
      else if (state.posts.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.forum_rounded, title: l.f('empty_feed'), sub: l.f('empty_feed_sub')))
      else
        for (final p in state.posts) FanPostCard(post: p),
    ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // 📐 Latéral TOUJOURS côte à côte (compact si étroit)
      LayoutBuilder(builder: (context, c) {
        final lw = (c.maxWidth * 0.34).clamp(148.0, 300.0).toDouble();
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: main),
          const SizedBox(width: 8),
          SizedBox(width: lw, child: FanSidebar(compact: lw < 210, onTab: _goTab, onOpenZone: _openZone, onAddStory: _addStory, onViewStory: _viewStory)),
        ]);
      }),
      const SizedBox(height: 12),
      _activities(l),
      const SizedBox(height: 12),
      FanHighlightsSection(highlights: state.highlights, isAdmin: isAdmin, onAdd: () => _sheet(const FanAdminHighlightSheet())),
    ]);
  }

  Widget _activities(AfcLang l) {
    final items = <(IconData, String, Color, VoidCallback)>[
      (Icons.quiz_rounded, l.f('act_quiz'), AfcColors.orange, () => _soon(l.f('act_quiz'))),
      (Icons.celebration_rounded, l.f('act_challenges'), AfcColors.lime, () => _goTab(3)),
      (Icons.photo_library_rounded, l.f('act_gallery'), AfcColors.cyan, () => _media(video: false)),
      (Icons.smart_display_rounded, l.f('act_videos'), AfcColors.red, () => _media(video: true)),
      (Icons.event_rounded, l.f('act_events'), AfcColors.greenDeep, () => _goTab(4)),
      (Icons.forum_rounded, l.f('act_chat'), AfcColors.green, () => _goTab(0)),
    ];
    return AfcGlass(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.grid_view_rounded, size: 14, color: AfcColors.green),
          const SizedBox(width: 6),
          Text(l.f('activities_title'), style: const TextStyle(color: AfcColors.text, fontSize: 12, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 62,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final it = items[i];
              return SizedBox(width: 74, child: AfcDot(icon: it.$1, label: it.$2, color: it.$3, size: 30, onTap: it.$4));
            },
          ),
        ),
      ]),
    );
  }

  // ───────────────────────── ESPACES / PRONOSTICS / VOTES / ÉVÉNEMENTS ─────────────────────────

  Widget _spaces(AfcLang l, FanZoneState state, bool isAdmin) {
    final zones = isAdmin ? ([...state.fanZones]..sort((a, b) => b.memberCount.compareTo(a.memberCount))) : state.qualifiedZones;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(title: l.f('zones_title'), icon: Icons.public_rounded, color: AfcColors.cyan, subtitle: l.f('countries_title'), trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminZoneSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null),
      const SizedBox(height: 10),
      if (zones.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.hourglass_bottom_rounded, title: l.f('countries_empty'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan))
      else
        GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.2),
          itemCount: zones.length,
          itemBuilder: (_, i) => FanZoneTile(zone: zones[i], admin: isAdmin, onTap: () => _openZone(zones[i])),
        ),
    ]);
  }

  Widget _predictions(AfcLang l, FanZoneState state, bool isAdmin) {
    final preds = state.openPredictions;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(title: l.f('predictions_title'), icon: Icons.emoji_events_rounded, color: AfcColors.red, trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminPredictionSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.red)) : null),
      const SizedBox(height: 10),
      if (preds.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.emoji_events_outlined, title: l.f('predictions_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.red))
      else
        for (final p in preds) FanPredictionCard(pred: p),
    ]);
  }

  Widget _votes(AfcLang l, FanZoneState state, bool isAdmin) {
    final polls = state.polls.where((p) => p.isOpen).toList();
    final challenges = state.openChallenges;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(title: l.f('votes_title'), icon: Icons.how_to_vote_rounded, color: AfcColors.orange, trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminPollSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.orange)) : null),
      const SizedBox(height: 10),
      if (polls.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.poll_outlined, title: l.f('polls_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.orange))
      else
        for (final p in polls) FanPollCard(poll: p),
      const SizedBox(height: 14),
      FanHeader(title: l.f('challenges_title'), icon: Icons.celebration_rounded, color: AfcColors.lime, trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminChallengeSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null),
      const SizedBox(height: 10),
      if (challenges.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.celebration_outlined, title: l.f('challenges_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.lime))
      else
        for (final c in challenges) FanChallengeCard(challenge: c),
    ]);
  }

  Widget _events(AfcLang l, FanZoneState state, bool isAdmin) {
    final events = state.upcomingEvents;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(title: l.f('events_title'), icon: Icons.event_rounded, color: AfcColors.greenDeep, trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminEventSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null),
      const SizedBox(height: 10),
      if (events.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.event_busy_rounded, title: l.f('events_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.greenDeep))
      else
        for (final e in events) FanEventCard(event: e),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO — photo admin + dégradé par défaut
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends StatelessWidget {
  final AfcLang l;
  final String? imageUrl;
  final bool isAdmin;
  final bool uploading;
  final VoidCallback onEditPhoto;
  final VoidCallback onJoin;
  const _Hero({required this.l, required this.imageUrl, required this.isAdmin, required this.uploading, required this.onEditPhoto, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    final t = _heroT[l.code] ?? _heroT['en']!;
    final hasPhoto = imageUrl != null && imageUrl!.isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 168,
          child: Stack(fit: StackFit.expand, children: [
            if (hasPhoto)
              CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.greenDeep), errorWidget: (_, __, ___) => Container(color: AfcColors.greenDeep))
            else
              Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.greenDeep, AfcColors.green, Color(0xFF0E8A52)]))),
            // Voile de lisibilité
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.2, 1.0], colors: [AfcColors.greenDeep.withOpacity(hasPhoto ? 0.25 : 0.0), AfcColors.greenDeep.withOpacity(hasPhoto ? 0.85 : 0.0)]))),
            if (!hasPhoto) ...[
              PositionedDirectional(end: -14, bottom: -18, child: Icon(Icons.emoji_events_rounded, size: 120, color: Colors.white.withOpacity(0.12))),
              PositionedDirectional(start: -26, top: -30, child: Container(width: 92, height: 92, decoration: BoxDecoration(shape: BoxShape.circle, color: AfcColors.yellow.withOpacity(0.14)))),
            ],
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.groups_rounded, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(l.f('title').toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(t[0], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1.1)),
                const SizedBox(height: 3),
                Text(t[1], maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w600, height: 1.3)),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onJoin();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(16)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(t[2], style: const TextStyle(color: AfcColors.greenDeep, fontSize: 10.5, fontWeight: FontWeight.w900)),
                      Icon(l.isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 13, color: AfcColors.greenDeep),
                    ]),
                  ),
                ),
              ]),
            ),
            // 📷 Coin caméra — ADMIN uniquement
            if (isAdmin)
              PositionedDirectional(
                top: 8, end: 8,
                child: GestureDetector(
                  onTap: uploading ? null : onEditPhoto,
                  child: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.88), shape: BoxShape.circle, border: Border.all(color: AfcColors.glassBorder), boxShadow: [BoxShadow(color: AfcColors.greenDeep.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]),
                    child: uploading
                        ? const Padding(padding: EdgeInsets.all(7), child: CircularProgressIndicator(strokeWidth: 2, color: AfcColors.green))
                        : const Icon(Icons.add_a_photo_rounded, size: 16, color: AfcColors.green),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 COMPOSANTS LOCAUX
// ═══════════════════════════════════════════════════════════════════════════

class _Logo extends StatelessWidget {
  final double size;
  const _Logo({required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset(
        'assets/images/afcon/caf_can2027.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.green, AfcColors.greenDeep])),
          child: Icon(Icons.emoji_events_rounded, color: AfcColors.yellow, size: size * 0.55),
        ),
      ),
    );
  }
}

/// Pastilles compactes — icônes 13, texte 10.5.
class _Pills extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, String)> items;
  const _Pills({required this.index, required this.onChanged, required this.items});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final sel = i == index;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: sel ? AfcColors.green : Colors.white.withOpacity(0.88),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: sel ? AfcColors.green : AfcColors.line),
                boxShadow: sel ? [BoxShadow(color: AfcColors.green.withOpacity(0.28), blurRadius: 8, offset: const Offset(0, 3))] : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(items[i].$1, size: 13, color: sel ? Colors.white : AfcColors.muted),
                  const SizedBox(width: 5),
                  Text(items[i].$2, style: TextStyle(color: sel ? Colors.white : AfcColors.text, fontSize: 10.5, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      blur: 0,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      tint: const Color(0xFFFFEDEC),
      border: AfcColors.red.withOpacity(0.35),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AfcColors.red, size: 14),
          const SizedBox(width: 7),
          Expanded(child: Text(message, style: const TextStyle(color: AfcColors.muted, fontSize: 10, height: 1.3))),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 7), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text('OK', style: TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
