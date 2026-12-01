// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_page.dart
// 🎉 FAN ZONE CAN 2027 — style PORTAIL dense (maquette officielle)
// ─ Hero + pastilles · fil + panneau latéral (Match · Classement · Pays ·
//   Stories · Sondage) côte à côte sur large, à la suite sur mobile
// ─ PAS de bottom nav · icônes 13–18 px · espacements 8–10 px
// ─ Activités en bandeau horizontal · « À ne pas manquer » · 5 langues + RTL
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class FanZonePage extends ConsumerStatefulWidget {
  const FanZonePage({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<FanZonePage> createState() => _FanZonePageState();
}

class _FanZonePageState extends ConsumerState<FanZonePage> {
  final _scroll = ScrollController();
  final _composerKey = GlobalKey<FanComposerState>();
  late int _tab = widget.initialTab.clamp(0, 4);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fanZoneProvider.notifier).ensureLoaded());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _sheet(Widget sheet) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => sheet);

  void _goTab(int i) {
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  void _compose() {
    _goTab(0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _composerKey.currentState?.focus());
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
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(20), child: CachedNetworkImage(imageUrl: s.mediaUrl ?? s.thumbUrl, fit: BoxFit.contain, filterQuality: FilterQuality.high)),
              Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: AfcColors.greenDeep.withOpacity(0.85), borderRadius: BorderRadius.circular(12)), child: Text(s.userName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
            ],
          ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
            ],
          ),
        ),
      ),
    ));
  }

  Widget _stat(String v, String label) {
    return Column(children: [Text(v, style: const TextStyle(color: AfcColors.green, fontSize: 18, fontWeight: FontWeight.w900)), Text(label, style: const TextStyle(color: AfcColors.faint, fontSize: 10.5))]);
  }

  void _media({required bool video}) {
    final l = AfcLang.of(context);
    final wanted = video ? FanMediaType.video : FanMediaType.image;
    final posts = ref.read(fanZoneProvider).posts.where((p) => p.mediaUrl != null && p.mediaType == wanted).toList();
    _sheet(AfcSheetShell(
      heightFactor: 0.8,
      child: Column(
        children: [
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
        ],
      ),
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
                      pinned: true,
                      elevation: 0,
                      scrolledUnderElevation: 0,
                      toolbarHeight: 52,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      iconTheme: const IconThemeData(color: AfcColors.text),
                      flexibleSpace: afcGlassFlex(),
                      title: Row(children: [const _Logo(size: 28), const SizedBox(width: 8), Expanded(child: afcBarTitle('${l.f('title')} · CAN 2027', l.f('hosts_line')))]),
                      actions: [
                        if (isAdmin) Container(margin: const EdgeInsetsDirectional.only(end: 2), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.admin_panel_settings_rounded, size: 12, color: AfcColors.red)),
                        IconButton(tooltip: l.f('btn_publish'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.edit_rounded, color: AfcColors.green), onPressed: _compose),
                        IconButton(tooltip: l.f('nav_profile'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.person_rounded, color: AfcColors.text), onPressed: _profile),
                        IconButton(tooltip: l.f('refresh'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(fanZoneProvider.notifier).refresh()),
                        const SizedBox(width: 6),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── ACCUEIL : FIL + PANNEAU LATÉRAL ─────────────────────────

  Widget _home(AfcLang l, FanZoneState state, bool isAdmin) {
    final actions = isAdmin
        ? <FanComposerAction>[
            FanComposerAction(icon: Icons.poll_rounded, label: l.f('btn_poll'), color: AfcColors.orange, onTap: () => _sheet(const FanAdminPollSheet())),
            FanComposerAction(icon: Icons.emoji_events_rounded, label: l.f('btn_prediction'), color: AfcColors.red, onTap: () => _sheet(const FanAdminPredictionSheet())),
          ]
        : const <FanComposerAction>[];
    final more = isAdmin
        ? <FanComposerAction>[
            FanComposerAction(icon: Icons.celebration_rounded, label: l.f('btn_challenge'), color: AfcColors.lime, onTap: () => _sheet(const FanAdminChallengeSheet())),
            FanComposerAction(icon: Icons.event_rounded, label: l.f('btn_event'), color: AfcColors.greenDeep, onTap: () => _sheet(const FanAdminEventSheet())),
            FanComposerAction(icon: Icons.local_fire_department_rounded, label: l.f('btn_highlight'), color: AfcColors.orange, onTap: () => _sheet(const FanAdminHighlightSheet())),
            FanComposerAction(icon: Icons.public_rounded, label: l.f('btn_space'), color: AfcColors.cyan, onTap: () => _sheet(const FanAdminZoneSheet())),
          ]
        : const <FanComposerAction>[];

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(l: l, onJoin: _compose),
        const SizedBox(height: 10),
        FanComposer(key: _composerKey, primary: actions, more: more, canOfficial: isAdmin),
        const SizedBox(height: 10),
        if (state.isLoading && state.posts.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
        else if (state.posts.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.forum_rounded, title: l.f('empty_feed'), sub: l.f('empty_feed_sub')))
        else
          for (final p in state.posts) FanPostCard(post: p),
        const SizedBox(height: 12),
        _activities(l),
        const SizedBox(height: 12),
        FanHighlightsSection(highlights: state.highlights, isAdmin: isAdmin, onAdd: () => _sheet(const FanAdminHighlightSheet())),
      ],
    );

    // 📐 Large → 2 colonnes comme la maquette · Mobile → tout à la suite
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 640;
      final lw = (c.maxWidth * 0.32).clamp(200.0, 280.0).toDouble();
      final side = FanSidebar(compact: lw < 230, onTab: _goTab, onOpenZone: _openZone, onAddStory: _addStory, onViewStory: _viewStory);
      if (!wide) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [main, const SizedBox(height: 14), side]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Expanded(child: main), const SizedBox(width: 10), SizedBox(width: lw, child: side)],
      );
    });
  }

  // ─── Autres activités : bandeau horizontal mini ───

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
        ],
      ),
    );
  }

  // ───────────────────────── ESPACES ─────────────────────────

  Widget _spaces(AfcLang l, FanZoneState state, bool isAdmin) {
    final zones = isAdmin ? ([...state.fanZones]..sort((a, b) => b.memberCount.compareTo(a.memberCount))) : state.qualifiedZones;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FanHeader(
          title: l.f('zones_title'),
          icon: Icons.public_rounded,
          color: AfcColors.cyan,
          subtitle: l.f('countries_title'),
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminZoneSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 10),
        if (zones.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.hourglass_bottom_rounded, title: l.f('countries_empty'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.2),
            itemCount: zones.length,
            itemBuilder: (_, i) => FanZoneTile(zone: zones[i], admin: isAdmin, onTap: () => _openZone(zones[i])),
          ),
      ],
    );
  }

  // ───────────────────────── PRONOSTICS ─────────────────────────

  Widget _predictions(AfcLang l, FanZoneState state, bool isAdmin) {
    final preds = state.openPredictions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FanHeader(
          title: l.f('predictions_title'),
          icon: Icons.emoji_events_rounded,
          color: AfcColors.red,
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminPredictionSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.red)) : null,
        ),
        const SizedBox(height: 10),
        if (preds.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.emoji_events_outlined, title: l.f('predictions_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.red))
        else
          for (final p in preds) FanPredictionCard(pred: p),
      ],
    );
  }

  // ───────────────────────── VOTES ─────────────────────────

  Widget _votes(AfcLang l, FanZoneState state, bool isAdmin) {
    final polls = state.polls.where((p) => p.isOpen).toList();
    final challenges = state.openChallenges;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FanHeader(
          title: l.f('votes_title'),
          icon: Icons.how_to_vote_rounded,
          color: AfcColors.orange,
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminPollSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.orange)) : null,
        ),
        const SizedBox(height: 10),
        if (polls.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.poll_outlined, title: l.f('polls_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.orange))
        else
          for (final p in polls) FanPollCard(poll: p),
        const SizedBox(height: 14),
        FanHeader(
          title: l.f('challenges_title'),
          icon: Icons.celebration_rounded,
          color: AfcColors.lime,
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminChallengeSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 10),
        if (challenges.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.celebration_outlined, title: l.f('challenges_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.lime))
        else
          for (final c in challenges) FanChallengeCard(challenge: c),
      ],
    );
  }

  // ───────────────────────── ÉVÉNEMENTS ─────────────────────────

  Widget _events(AfcLang l, FanZoneState state, bool isAdmin) {
    final events = state.upcomingEvents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FanHeader(
          title: l.f('events_title'),
          icon: Icons.event_rounded,
          color: AfcColors.greenDeep,
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 22, onPressed: () => _sheet(const FanAdminEventSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 10),
        if (events.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.event_busy_rounded, title: l.f('events_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.greenDeep))
        else
          for (final e in events) FanEventCard(event: e),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO « VIVEZ LA CAN 2027 ENSEMBLE »
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends StatelessWidget {
  final AfcLang l;
  final VoidCallback onJoin;
  const _Hero({required this.l, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 168,
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.greenDeep, AfcColors.green, Color(0xFF0E8A52)])),
          child: Stack(
            children: [
              PositionedDirectional(end: -14, bottom: -18, child: Icon(Icons.emoji_events_rounded, size: 120, color: Colors.white.withOpacity(0.12))),
              PositionedDirectional(start: -26, top: -30, child: Container(width: 92, height: 92, decoration: BoxDecoration(shape: BoxShape.circle, color: AfcColors.yellow.withOpacity(0.14)))),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    Text(l.f('hero_title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1.1)),
                    const SizedBox(height: 3),
                    Text(l.f('hero_sub'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w600, height: 1.3)),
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
                          Text(l.f('hero_cta'), style: const TextStyle(color: AfcColors.greenDeep, fontSize: 10.5, fontWeight: FontWeight.w900)),
                          Icon(l.isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 13, color: AfcColors.greenDeep),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
