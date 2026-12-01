// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_page.dart
// 🎉 FAN ZONE CAN 2027 — refonte « vrai réseau social »
// ─ Accueil = stories horizontales + compositeur + fil PLEINE LARGEUR
// ─ Découvrir = match du jour · classement · espaces · sondage · activités ·
//   « À ne pas manquer » (l'ancienne colonne latérale, en pleine largeur)
// ─ Icônes réduites · post cards agrandies · 5 langues + RTL
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui' as ui;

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
  late int _tab = widget.initialTab.clamp(0, 5);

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
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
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
              FanAvatar(user: me.toFanUser(), size: 72),
              const SizedBox(height: 10),
              Text(me.isSignedIn ? me.displayName : l.f('signed_out'), style: const TextStyle(color: AfcColors.text, fontSize: 17, fontWeight: FontWeight.w900)),
              if (me.isSignedIn) ...[
                const SizedBox(height: 6),
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: (me.isAdmin ? AfcColors.red : AfcColors.green).withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Text(me.isAdmin ? l.f('role_admin') : l.f('role_user'), style: TextStyle(color: me.isAdmin ? AfcColors.red : AfcColors.green, fontSize: 10.5, fontWeight: FontWeight.w900))),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_stat('$points', l.f('profile_points')), _stat('$posts', l.f('profile_posts'))]),
              ],
            ],
          ),
        ),
      ),
    ));
  }

  Widget _stat(String v, String label) {
    return Column(children: [Text(v, style: const TextStyle(color: AfcColors.green, fontSize: 20, fontWeight: FontWeight.w900)), Text(label, style: const TextStyle(color: AfcColors.faint, fontSize: 11))]);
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
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(video ? l.f('videos_title') : l.f('gallery_title'), style: const TextStyle(color: AfcColors.text, fontSize: 15, fontWeight: FontWeight.w900)))),
          Expanded(
            child: posts.isEmpty
                ? FanEmpty(icon: video ? Icons.smart_display_rounded : Icons.photo_library_rounded, title: l.f('gallery_empty'), sub: '')
                : video
                    ? ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 20), children: [for (final p in posts) FanPostCard(post: p)])
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
                        itemCount: posts.length,
                        itemBuilder: (_, i) => ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: posts[i].mediaUrl!, fit: BoxFit.cover)),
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
                      toolbarHeight: 56,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      iconTheme: const IconThemeData(color: AfcColors.text),
                      flexibleSpace: afcGlassFlex(),
                      title: Row(children: [const _Logo(size: 30), const SizedBox(width: 9), Expanded(child: afcBarTitle('${l.f('title')} · CAN 2027', l.f('hosts_line')))]),
                      actions: [
                        if (isAdmin) Container(margin: const EdgeInsetsDirectional.only(end: 4), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(9)), child: const Icon(Icons.admin_panel_settings_rounded, size: 13, color: AfcColors.red)),
                        IconButton(tooltip: l.f('refresh'), iconSize: 20, icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(fanZoneProvider.notifier).refresh()),
                        const SizedBox(width: 4),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Pills(
                              index: _tab,
                              onChanged: _goTab,
                              items: [(Icons.home_rounded, l.f('tab_home')), (Icons.public_rounded, l.f('tab_countries')), (Icons.emoji_events_rounded, l.f('tab_predictions')), (Icons.how_to_vote_rounded, l.f('tab_votes')), (Icons.event_rounded, l.f('tab_events')), (Icons.explore_rounded, l.f('tab_discover'))],
                            ),
                            const SizedBox(height: 12),
                            if (state.errorMessage != null) ...[_ErrorBanner(message: state.errorMessage!, onDismiss: () => ref.read(fanZoneProvider.notifier).clearError()), const SizedBox(height: 12)],
                            if (_tab == 0) _home(l, state, isAdmin),
                            if (_tab == 1) _spaces(l, state, isAdmin),
                            if (_tab == 2) _predictions(l, state, isAdmin),
                            if (_tab == 3) _votes(l, state, isAdmin),
                            if (_tab == 4) _events(l, state, isAdmin),
                            if (_tab == 5) _discover(l, state, isAdmin),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: _FanNav(
                      tab: _tab,
                      labels: [l.f('nav_fanzone'), l.f('tab_predictions'), l.f('tab_events'), l.f('nav_profile')],
                      onFan: () => _goTab(0),
                      onPred: () => _goTab(2),
                      onEvents: () => _goTab(4),
                      onProfile: _profile,
                      onCompose: () {
                        _goTab(0);
                        WidgetsBinding.instance.addPostFrameCallback((_) => _composerKey.currentState?.focus());
                      },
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

  // ───────────────────────── ACCUEIL = FIL PUR ─────────────────────────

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 📸 Stories horizontales (comme un vrai réseau social)
        _StoriesBar(stories: state.stories, addLabel: l.f('story_add'), onAdd: _addStory, onView: _viewStory),
        const SizedBox(height: 12),
        // ✍️ Compositeur pleine largeur
        FanComposer(key: _composerKey, primary: actions, more: more, canOfficial: isAdmin),
        const SizedBox(height: 12),
        // 📰 Fil pleine largeur → post cards agrandies
        if (state.isLoading && state.posts.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
        else if (state.posts.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.forum_rounded, title: l.f('empty_feed'), sub: l.f('empty_feed_sub')))
        else
          for (final p in state.posts) FanPostCard(post: p),
      ],
    );
  }

  // ───────────────────────── DÉCOUVRIR (ex-colonne latérale) ─────────────────────────

  Widget _discover(AfcLang l, FanZoneState state, bool isAdmin) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FanSidebar(compact: false, onTab: _goTab, onOpenZone: _openZone, onAddStory: _addStory, onViewStory: _viewStory),
        const SizedBox(height: 14),
        _activities(l),
        const SizedBox(height: 14),
        FanHighlightsSection(highlights: state.highlights, isAdmin: isAdmin, onAdd: () => _sheet(const FanAdminHighlightSheet())),
      ],
    );
  }

  Widget _activities(AfcLang l) {
    return AfcGlass(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FanHeader(title: l.f('activities_title'), icon: Icons.grid_view_rounded),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              AfcDot(icon: Icons.quiz_rounded, label: l.f('act_quiz'), color: AfcColors.orange, size: 36, onTap: () => _soon(l.f('act_quiz'))),
              AfcDot(icon: Icons.celebration_rounded, label: l.f('act_challenges'), color: AfcColors.lime, size: 36, onTap: () => _goTab(3)),
              AfcDot(icon: Icons.photo_library_rounded, label: l.f('act_gallery'), color: AfcColors.cyan, size: 36, onTap: () => _media(video: false)),
              AfcDot(icon: Icons.smart_display_rounded, label: l.f('act_videos'), color: AfcColors.red, size: 36, onTap: () => _media(video: true)),
              AfcDot(icon: Icons.event_rounded, label: l.f('act_events'), color: AfcColors.greenDeep, size: 36, onTap: () => _goTab(4)),
              AfcDot(icon: Icons.forum_rounded, label: l.f('act_chat'), color: AfcColors.green, size: 36, onTap: () => _goTab(0)),
            ],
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
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 24, onPressed: () => _sheet(const FanAdminZoneSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 12),
        if (zones.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.hourglass_bottom_rounded, title: l.f('countries_empty'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.15),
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
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 24, onPressed: () => _sheet(const FanAdminPredictionSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.red)) : null,
        ),
        const SizedBox(height: 12),
        if (preds.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.emoji_events_outlined, title: l.f('predictions_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.red))
        else
          for (final p in preds) FanPredictionCard(pred: p),
      ],
    );
  }

  // ───────────────────────── VOTES (sondages + défis) ─────────────────────────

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
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 24, onPressed: () => _sheet(const FanAdminPollSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.orange)) : null,
        ),
        const SizedBox(height: 12),
        if (polls.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.poll_outlined, title: l.f('polls_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.orange))
        else
          for (final p in polls) FanPollCard(poll: p),
        const SizedBox(height: 18),
        FanHeader(
          title: l.f('challenges_title'),
          icon: Icons.celebration_rounded,
          color: AfcColors.lime,
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 24, onPressed: () => _sheet(const FanAdminChallengeSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 12),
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
          trailing: isAdmin ? IconButton(tooltip: l.f('admin_create'), iconSize: 24, onPressed: () => _sheet(const FanAdminEventSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green)) : null,
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          AfcGlass(child: FanEmpty(icon: Icons.event_busy_rounded, title: l.f('events_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.greenDeep))
        else
          for (final e in events) FanEventCard(event: e),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📸 STORIES HORIZONTALES
// ═══════════════════════════════════════════════════════════════════════════

class _StoriesBar extends StatelessWidget {
  final List<FanStory> stories;
  final String addLabel;
  final VoidCallback onAdd;
  final ValueChanged<FanStory> onView;
  const _StoriesBar({required this.stories, required this.addLabel, required this.onAdd, required this.onView});

  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
      child: SizedBox(
        height: 86,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: stories.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            if (i == 0) return _AddStoryBubble(label: addLabel, onTap: onAdd);
            final s = stories[i - 1];
            return _StoryBubble(story: s, onTap: () => onView(s));
          },
        ),
      ),
    );
  }
}

class _StoryBubble extends StatelessWidget {
  final FanStory story;
  final VoidCallback onTap;
  const _StoryBubble({required this.story, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: story.seen ? null : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.lime, AfcColors.green, AfcColors.yellow]),
                border: story.seen ? Border.all(color: AfcColors.faint, width: 1.5) : null,
              ),
              child: Container(
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                padding: const EdgeInsets.all(2),
                child: ClipOval(
                  child: story.thumbUrl.isEmpty
                      ? Container(color: AfcColors.line, child: const Icon(Icons.person_rounded, color: AfcColors.faint, size: 22))
                      : CachedNetworkImage(imageUrl: story.thumbUrl, width: 46, height: 46, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: AfcColors.line, child: const Icon(Icons.person_rounded, color: AfcColors.faint, size: 22))),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(story.userName, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.muted, fontSize: 9, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _AddStoryBubble extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AddStoryBubble({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 60,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AfcColors.green.withOpacity(0.06), border: Border.all(color: AfcColors.green.withOpacity(0.4), width: 1.5)),
              child: const Icon(Icons.add_rounded, color: AfcColors.green, size: 24),
            ),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.green, fontSize: 9, fontWeight: FontWeight.w800)),
          ],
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

/// Pastilles horizontales — icônes 14, texte 11 (réduit).
class _Pills extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, String)> items;
  const _Pills({required this.index, required this.onChanged, required this.items});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (_, i) {
          final sel = i == index;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: sel ? AfcColors.green : Colors.white.withOpacity(0.88),
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: sel ? AfcColors.green : AfcColors.line),
                boxShadow: sel ? [BoxShadow(color: AfcColors.green.withOpacity(0.28), blurRadius: 10, offset: const Offset(0, 3))] : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(items[i].$1, size: 14, color: sel ? Colors.white : AfcColors.muted),
                  const SizedBox(width: 5),
                  Text(items[i].$2, style: TextStyle(color: sel ? Colors.white : AfcColors.text, fontSize: 11, fontWeight: FontWeight.w800)),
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
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      tint: const Color(0xFFFFEDEC),
      border: AfcColors.red.withOpacity(0.35),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AfcColors.red, size: 15),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.3))),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text('OK', style: TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800, fontSize: 11.5)),
          ),
        ],
      ),
    );
  }
}

/// Barre du bas — icônes 22, FAB 48 (réduit).
class _FanNav extends StatelessWidget {
  final int tab;
  final List<String> labels;
  final VoidCallback onFan;
  final VoidCallback onPred;
  final VoidCallback onEvents;
  final VoidCallback onProfile;
  final VoidCallback onCompose;

  const _FanNav({required this.tab, required this.labels, required this.onFan, required this.onPred, required this.onEvents, required this.onProfile, required this.onCompose});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.20), blurRadius: 24, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.93), borderRadius: BorderRadius.circular(28), border: Border.all(color: AfcColors.glassBorder, width: 1.2)),
            child: Row(
              children: [
                Expanded(child: _NavItem(icon: Icons.home_rounded, label: labels[0], active: tab == 0, onTap: onFan)),
                Expanded(child: _NavItem(icon: Icons.emoji_events_rounded, label: labels[1], active: tab == 2, onTap: onPred)),
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(0, -12),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        onCompose();
                      },
                      child: Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.lime, AfcColors.green]),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.40), blurRadius: 12, offset: const Offset(0, 5))],
                          ),
                          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 21),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _NavItem(icon: Icons.star_rounded, label: labels[2], active: tab == 4, onTap: onEvents)),
                Expanded(child: _NavItem(icon: Icons.person_rounded, label: labels[3], active: false, onTap: onProfile)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? AfcColors.green : AfcColors.muted;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 9.5, fontWeight: active ? FontWeight.w900 : FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
