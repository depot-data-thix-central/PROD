// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_page.dart
// 🎉 FAN ZONE CAN 2027 — v2 « en mouvement »
// ─ Hero animé + compteurs live · stories à anneaux tournants
// ─ Onglets épinglés à pastille glissante + badges
// ─ Bande « En direct » auto-défilante · top supporters · espaces en pastilles
// ─ Bouton ✏️ → grille de tuiles qui se déploient (photo, vidéo, sondage, défi…)
// ─ Hero banner : photo uploadable par l'ADMIN (coin caméra) · 5 langues + RTL
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'dart:ui' as ui;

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
import '../../widgets/fanzone_strings.dart';
import 'fan_zone_country_page.dart';

const _heroT = <String, List<String>>{
  'en': ['Experience AFCON 2027 together!', 'Share, vote, predict and celebrate with the whole African community!', 'Join the community'],
  'fr': ['Vivez la CAN 2027 ensemble !', 'Partagez, votez, pronostiquez et vibrez avec toute la communauté africaine !', 'Rejoindre la communauté'],
  'sw': ['Ishinde CAN 2027 pamoja!', 'Shiriki, piga kura, tabiri na sherehekea na jamii yote ya Afrika!', 'Jiunge na jamii'],
  'pt': ['Viva o CAN 2027 juntos!', 'Partilhe, vote, prognostique e vibre com toda a comunidade africana!', 'Juntar-se à comunidade'],
  'ar': ['عش كأس إفريقيا 2027 معًا!', 'شارك وصوّت وتوقّع واحتفل مع كل المجتمع الإفريقي!', 'انضم إلى المجتمع'],
};

const double _kMaxW = 720;

/// Stories : lues sans casser si le champ porte un autre nom.
List<FanStory> _storiesOf(FanZoneState s) {
  try {
    return List<FanStory>.from((s as dynamic).stories as List);
  } catch (_) {
    return const [];
  }
}

class FanZonePage extends ConsumerStatefulWidget {
  const FanZonePage({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<FanZonePage> createState() => _FanZonePageState();
}

class _FanZonePageState extends ConsumerState<FanZonePage> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final AnimationController _dialC = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late int _tab = widget.initialTab.clamp(0, 4);
  String? _heroUrl;
  bool _heroUploading = false;
  bool _dial = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fanZoneProvider.notifier).ensureLoaded());
    _loadHero();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _dialC.dispose();
    super.dispose();
  }

  // ─── Hero photo (admin) ───
  Future<void> _loadHero() async {
    try {
      final row = await Supabase.instance.client.from('fan_zone_hero').select('image_url').eq('id', 1).maybeSingle();
      if (row != null && mounted) setState(() => _heroUrl = row['image_url'] as String?);
    } catch (_) {/* table absente → dégradé par défaut */}
  }

  Future<void> _editHeroPhoto() async {
    final l = AfcLang.of(context);
    final m = await FanZoneMediaPicker.pick(context, video: false);
    if (m == null || !mounted) return;
    setState(() => _heroUploading = true);
    try {
      await Supabase.instance.client.from('fan_zone_hero').upsert({'id': 1, 'image_url': m.url, 'updated_at': DateTime.now().toUtc().toIso8601String()});
      if (!mounted) return;
      setState(() {
        _heroUrl = m.url;
        _heroUploading = false;
      });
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
    if (_dial) _toggleDial();
    setState(() => _tab = i);
    if (_scroll.hasClients && _scroll.offset > 290) _scroll.animateTo(290, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  void _toggleDial() {
    HapticFeedback.mediumImpact();
    setState(() => _dial = !_dial);
    _dial ? _dialC.forward() : _dialC.reverse();
  }

  void _closeThen(VoidCallback f) {
    _toggleDial();
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) f();
    });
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

  void _soon(String name) => fanSnack(context, AfcLang.of(context).f('soon', a: {'name': name}));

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
    showDialog(context: context, barrierColor: Colors.black87, builder: (_) => _StoryViewer(story: s));
  }

  void _profile() {
    final l = AfcLang.of(context);
    final me = ref.read(afconAuthProvider);
    final st = ref.read(fanZoneProvider);
    final points = st.leaderboard.where((e) => e.user.id == me.uid).firstOrNull?.user.points ?? 0;
    final posts = st.posts.where((p) => p.authorId == me.uid).length;
    final rank = st.leaderboard.indexWhere((e) => e.user.id == me.uid) + 1;
    _sheet(Directionality(
      textDirection: l.dir,
      child: AfcSheetShell(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const AfcSheetHandle(),
              FanAvatar(user: me.toFanUser(), size: 64, ring: true),
              const SizedBox(height: 8),
              Text(me.isSignedIn ? me.displayName : l.f('signed_out'), style: const TextStyle(color: AfcColors.text, fontSize: 16, fontWeight: FontWeight.w900)),
              if (me.isSignedIn) ...[
                const SizedBox(height: 6),
                FanTag(text: me.isAdmin ? l.f('role_admin') : l.f('role_user'), color: me.isAdmin ? AfcColors.red : AfcColors.green, filled: false),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _stat('$points', l.f('profile_points'), AfcColors.green),
                  _stat('$posts', l.f('profile_posts'), AfcColors.orange),
                  if (rank > 0) _stat('#$rank', fanT(l, 'rank'), AfcColors.red),
                ]),
              ],
            ]),
          ),
        ),
      ),
    ));
  }

  Widget _stat(String v, String label, Color c) => Column(children: [
        FanCount(value: int.tryParse(v.replaceAll('#', '')) ?? 0, suffix: '', style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w900)).runtimeType == FanCount && v.startsWith('#')
            ? Text(v, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w900))
            : FanCount(value: int.tryParse(v) ?? 0, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(color: AfcColors.faint, fontSize: 10.5)),
      ]);

  void _media({required bool video}) {
    final l = AfcLang.of(context);
    final wanted = video ? FanMediaType.video : FanMediaType.image;
    final posts = ref.read(fanZoneProvider).posts.where((p) => p.mediaUrl != null && p.mediaType == wanted).toList();
    _sheet(Directionality(
      textDirection: l.dir,
      child: AfcSheetShell(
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
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () => showDialog(context: context, builder: (_) => Dialog(backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.all(10), child: InteractiveViewer(child: CachedNetworkImage(imageUrl: posts[i].mediaUrl!, fit: BoxFit.contain)))),
                          child: ClipRRect(borderRadius: BorderRadius.circular(10), child: CachedNetworkImage(imageUrl: posts[i].mediaUrl!, fit: BoxFit.cover)),
                        ),
                      ),
          ),
        ]),
      ),
    ));
  }

  // ───────────────────────── BUILD ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(fanZoneProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final bottom = MediaQuery.of(context).padding.bottom;

    Widget box(Widget child) => SliverToBoxAdapter(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: _kMaxW), child: child)));

    final tabs = <(IconData, String, int)>[
      (Icons.home_rounded, l.f('tab_home'), 0),
      (Icons.public_rounded, l.f('tab_countries'), 0),
      (Icons.emoji_events_rounded, l.f('tab_predictions'), state.openPredictions.length),
      (Icons.how_to_vote_rounded, l.f('tab_votes'), state.polls.where((p) => p.isOpen).length + state.openChallenges.length),
      (Icons.event_rounded, l.f('tab_events'), state.upcomingEvents.length),
    ];

    return Directionality(
      textDirection: l.dir,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: Colors.white, systemNavigationBarIconBrightness: Brightness.dark),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Stack(children: [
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
                    toolbarHeight: 48,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    iconTheme: const IconThemeData(color: AfcColors.text),
                    flexibleSpace: afcGlassFlex(),
                    title: Row(children: [const _Logo(size: 26), const SizedBox(width: 8), Expanded(child: afcBarTitle('${l.f('title')} · CAN 2027', l.f('hosts_line')))]),
                    actions: [
                      if (isAdmin) Container(margin: const EdgeInsetsDirectional.only(end: 2), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: AfcColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.admin_panel_settings_rounded, size: 12, color: AfcColors.red)),
                      IconButton(tooltip: l.f('nav_profile'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.person_rounded, color: AfcColors.text), onPressed: _profile),
                      IconButton(tooltip: l.f('refresh'), iconSize: 18, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 32, height: 32), icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: () => ref.read(fanZoneProvider.notifier).refresh()),
                      const SizedBox(width: 6),
                    ],
                  ),
                  box(Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 0), child: _Hero(l: l, state: state, imageUrl: _heroUrl, isAdmin: isAdmin, uploading: _heroUploading, onEditPhoto: _editHeroPhoto, onJoin: _toggleDial))),
                  box(Padding(padding: const EdgeInsets.only(top: 8), child: _StoriesRow(onAdd: _addStory, onView: _viewStory))),
                  SliverPersistentHeader(pinned: true, delegate: _TabsDelegate(index: _tab, items: tabs, onChanged: _goTab)),
                  box(Padding(
                    padding: EdgeInsets.fromLTRB(10, 8, 10, 110 + bottom),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (state.errorMessage != null) ...[_ErrorBanner(message: state.errorMessage!, onDismiss: () => ref.read(fanZoneProvider.notifier).clearError()), const SizedBox(height: 8)],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero).animate(anim), child: child)),
                        child: KeyedSubtree(key: ValueKey(_tab), child: _content(l, state, isAdmin)),
                      ),
                    ]),
                  )),
                ],
              ),
            ),
            // ✏️ Scrim + tuiles + bouton
            _dialLayer(l, isAdmin, bottom),
          ]),
        ),
      ),
    );
  }

  // ───────────────────────── BOUTON ✏️ + TUILES ─────────────────────────

  Widget _dialLayer(AfcLang l, bool isAdmin, double bottom) {
    final types = <(IconData, String, Color, VoidCallback)>[
      (Icons.photo_camera_rounded, l.f('btn_photo'), AfcColors.cyan, _openComposer),
      (Icons.videocam_rounded, l.f('btn_video'), AfcColors.red, _openComposer),
      (Icons.text_fields_rounded, fanT(l, 'text'), AfcColors.green, _openComposer),
      if (isAdmin) ...[
        (Icons.poll_rounded, l.f('btn_poll'), AfcColors.orange, () => _sheet(const FanAdminPollSheet())),
        (Icons.emoji_events_rounded, l.f('btn_prediction'), AfcColors.red, () => _sheet(const FanAdminPredictionSheet())),
        (Icons.celebration_rounded, l.f('btn_challenge'), AfcColors.lime, () => _sheet(const FanAdminChallengeSheet())),
        (Icons.event_rounded, l.f('btn_event'), AfcColors.greenDeep, () => _sheet(const FanAdminEventSheet())),
        (Icons.local_fire_department_rounded, l.f('btn_highlight'), AfcColors.orange, () => _sheet(const FanAdminHighlightSheet())),
        (Icons.public_rounded, l.f('btn_space'), AfcColors.cyan, () => _sheet(const FanAdminZoneSheet())),
      ],
    ];

    return AnimatedBuilder(
      animation: _dialC,
      builder: (_, __) {
        final v = _dialC.value;
        return Stack(children: [
          if (v > 0)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_dial,
                child: GestureDetector(onTap: _toggleDial, child: Container(color: AfcColors.greenDeep.withOpacity(0.62 * v))),
              ),
            ),
          if (v > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 82 + bottom,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Opacity(
                    opacity: v.clamp(0.0, 1.0),
                    child: AfcGlass(
                      radius: 24,
                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 12,
                        children: [
                          for (var i = 0; i < types.length; i++)
                            () {
                              final t = Curves.easeOutBack.transform(((v - i * 0.07) / 0.55).clamp(0.0, 1.0));
                              return Transform.translate(
                                offset: Offset(0, (1 - t) * 24),
                                child: Transform.scale(
                                  scale: t.clamp(0.0, 1.2),
                                  child: SizedBox(
                                    width: 86,
                                    child: GestureDetector(
                                      onTap: () => _closeThen(types[i].$4),
                                      child: Column(children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [types[i].$3.withOpacity(0.2), types[i].$3.withOpacity(0.38)]), border: Border.all(color: types[i].$3.withOpacity(0.5))),
                                          child: Icon(types[i].$1, size: 22, color: types[i].$3),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(types[i].$2, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 10, fontWeight: FontWeight.w800, height: 1.15)),
                                      ]),
                                    ),
                                  ),
                                ),
                              );
                            }(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 12),
              child: Center(
                child: GestureDetector(
                  onTap: _toggleDial,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: v > 0.5 ? const [AfcColors.red, AfcColors.orange] : const [AfcColors.lime, AfcColors.green]),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                    ),
                    child: Transform.rotate(angle: v * math.pi / 4, child: const Icon(Icons.add_rounded, color: Colors.white, size: 28)),
                  ),
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }

  // ───────────────────────── CONTENU PAR ONGLET ─────────────────────────

  Widget _content(AfcLang l, FanZoneState state, bool isAdmin) {
    switch (_tab) {
      case 1:
        return _spaces(l, state, isAdmin);
      case 2:
        return _predictions(l, state, isAdmin);
      case 3:
        return _votes(l, state, isAdmin);
      case 4:
        return _events(l, state, isAdmin);
      default:
        return _home(l, state, isAdmin);
    }
  }

  /// Colle les blocs avec 10 px d'écart, sans jamais laisser de trou pour un bloc absent.
  Widget _stack(List<Widget> parts) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < parts.length; i++) ...[if (i > 0) const SizedBox(height: 12), parts[i]],
      ]);

  Widget _home(AfcLang l, FanZoneState state, bool isAdmin) {
    final zones = isAdmin ? state.fanZones : state.qualifiedZones;
    final parts = <Widget>[
      if (FanLiveStrip.hasAny(state)) FanLiveStrip(state: state, onTab: _goTab),
      _QuickRow(items: [
        (Icons.photo_library_rounded, fanT(l, 'quick_photos'), AfcColors.cyan, () => _media(video: false)),
        (Icons.smart_display_rounded, fanT(l, 'quick_videos'), AfcColors.red, () => _media(video: true)),
        (Icons.celebration_rounded, fanT(l, 'quick_challenges'), AfcColors.lime, () => _goTab(3)),
        (Icons.event_rounded, fanT(l, 'quick_events'), AfcColors.greenDeep, () => _goTab(4)),
        (Icons.quiz_rounded, l.f('act_quiz'), AfcColors.orange, () => _soon(l.f('act_quiz'))),
      ]),
      if (state.highlights.isNotEmpty || isAdmin) FanHighlightsSection(highlights: state.highlights, isAdmin: isAdmin, onAdd: () => _sheet(const FanAdminHighlightSheet())),
      if (zones.isNotEmpty) _ZoneChips(zones: zones, allLabel: fanT(l, 'all_zones'), onAll: () => _goTab(1), onOpen: _openZone),
      if (state.leaderboard.isNotEmpty) _TopFans(entries: state.leaderboard.take(10).toList(), title: fanT(l, 'top_fans')),
      FanHeader(title: fanT(l, 'feed_title'), icon: Icons.forum_rounded, color: AfcColors.green, trailing: Text('${state.posts.length}', style: const TextStyle(color: AfcColors.faint, fontSize: 11, fontWeight: FontWeight.w800))),
      if (state.isLoading && state.posts.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
      else if (state.posts.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.forum_rounded, title: l.f('empty_feed'), sub: l.f('empty_feed_sub')))
      else
        Column(children: [for (var i = 0; i < state.posts.length; i++) _Reveal(index: i, child: FanPostCard(post: state.posts[i]))]),
    ];
    return _stack(parts);
  }

  Widget _spaces(AfcLang l, FanZoneState state, bool isAdmin) {
    final zones = isAdmin ? ([...state.fanZones]..sort((a, b) => b.memberCount.compareTo(a.memberCount))) : state.qualifiedZones;
    return _stack([
      FanHeader(title: l.f('zones_title'), icon: Icons.public_rounded, color: AfcColors.cyan, subtitle: l.f('countries_title'), trailing: isAdmin ? IconButton(visualDensity: VisualDensity.compact, tooltip: l.f('admin_create'), onPressed: () => _sheet(const FanAdminZoneSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green, size: 24)) : null),
      if (zones.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.hourglass_bottom_rounded, title: l.f('countries_empty'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan))
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.25),
          itemCount: zones.length,
          itemBuilder: (_, i) => _Reveal(index: i, child: FanZoneTile(zone: zones[i], admin: isAdmin, onTap: () => _openZone(zones[i]))),
        ),
    ]);
  }

  Widget _predictions(AfcLang l, FanZoneState state, bool isAdmin) {
    final preds = state.openPredictions;
    return _stack([
      FanHeader(title: l.f('predictions_title'), icon: Icons.emoji_events_rounded, color: AfcColors.red, trailing: isAdmin ? IconButton(visualDensity: VisualDensity.compact, tooltip: l.f('admin_create'), onPressed: () => _sheet(const FanAdminPredictionSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.red, size: 24)) : null),
      if (preds.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.emoji_events_outlined, title: l.f('predictions_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.red))
      else
        Column(children: [for (var i = 0; i < preds.length; i++) _Reveal(index: i, child: FanPredictionCard(pred: preds[i]))]),
    ]);
  }

  Widget _votes(AfcLang l, FanZoneState state, bool isAdmin) {
    final polls = state.polls.where((p) => p.isOpen).toList();
    final challenges = state.openChallenges;
    return _stack([
      FanHeader(title: l.f('votes_title'), icon: Icons.how_to_vote_rounded, color: AfcColors.orange, trailing: isAdmin ? IconButton(visualDensity: VisualDensity.compact, tooltip: l.f('admin_create'), onPressed: () => _sheet(const FanAdminPollSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.orange, size: 24)) : null),
      if (polls.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.poll_outlined, title: l.f('polls_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.orange))
      else
        Column(children: [for (var i = 0; i < polls.length; i++) _Reveal(index: i, child: FanPollCard(poll: polls[i]))]),
      FanHeader(title: l.f('challenges_title'), icon: Icons.celebration_rounded, color: AfcColors.lime, trailing: isAdmin ? IconButton(visualDensity: VisualDensity.compact, tooltip: l.f('admin_create'), onPressed: () => _sheet(const FanAdminChallengeSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green, size: 24)) : null),
      if (challenges.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.celebration_outlined, title: l.f('challenges_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.lime))
      else
        Column(children: [for (var i = 0; i < challenges.length; i++) _Reveal(index: i, child: FanChallengeCard(challenge: challenges[i]))]),
    ]);
  }

  Widget _events(AfcLang l, FanZoneState state, bool isAdmin) {
    final events = state.upcomingEvents;
    return _stack([
      FanHeader(title: l.f('events_title'), icon: Icons.event_rounded, color: AfcColors.greenDeep, trailing: isAdmin ? IconButton(visualDensity: VisualDensity.compact, tooltip: l.f('admin_create'), onPressed: () => _sheet(const FanAdminEventSheet()), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green, size: 24)) : null),
      if (events.isEmpty)
        AfcGlass(child: FanEmpty(icon: Icons.event_busy_rounded, title: l.f('events_empty'), sub: l.f('predictions_empty_sub'), color: AfcColors.greenDeep))
      else
        Column(children: [for (var i = 0; i < events.length; i++) _Reveal(index: i, child: FanEventCard(event: events[i]))]),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎞️ Apparition en cascade
// ═══════════════════════════════════════════════════════════════════════════

class _Reveal extends StatelessWidget {
  final int index;
  final Widget child;
  const _Reveal({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index % 6) * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c)),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ HERO animé
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends StatefulWidget {
  final AfcLang l;
  final FanZoneState state;
  final String? imageUrl;
  final bool isAdmin;
  final bool uploading;
  final VoidCallback onEditPhoto;
  final VoidCallback onJoin;
  const _Hero({required this.l, required this.state, required this.imageUrl, required this.isAdmin, required this.uploading, required this.onEditPhoto, required this.onJoin});

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat(reverse: true);
  static const _emo = ['⚽', '🏆', '🌍', '🎉', '🥁'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _chip(IconData i, int v, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.22))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          FanCount(value: v, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 9, fontWeight: FontWeight.w700)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final t = _heroT[l.code] ?? _heroT['en']!;
    final hasPhoto = widget.imageUrl != null && widget.imageUrl!.isNotEmpty;
    final s = widget.state;

    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = _c.value;
        return DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8))]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 172,
              child: Stack(fit: StackFit.expand, children: [
                if (hasPhoto)
                  Transform.scale(scale: 1.06 + v * 0.08, alignment: Alignment(v * 0.6 - 0.3, 0), child: CachedNetworkImage(imageUrl: widget.imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.greenDeep), errorWidget: (_, __, ___) => Container(color: AfcColors.greenDeep)))
                else
                  Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.lerp(Alignment.topLeft, Alignment.topRight, v)!, end: Alignment.lerp(Alignment.bottomRight, Alignment.bottomLeft, v)!, colors: const [AfcColors.greenDeep, AfcColors.green, Color(0xFF0E8A52)]))),
                DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.2, 1.0], colors: [AfcColors.greenDeep.withOpacity(hasPhoto ? 0.25 : 0.0), AfcColors.greenDeep.withOpacity(hasPhoto ? 0.88 : 0.35)]))),
                // Emojis qui flottent
                for (var i = 0; i < _emo.length; i++)
                  Align(
                    alignment: Alignment(-0.85 + i * 0.42, 0.9 - ((v + i * 0.2) % 1.0) * 1.7),
                    child: Opacity(opacity: 0.30, child: Text(_emo[i], style: TextStyle(fontSize: 14 + (i % 3) * 3.0))),
                  ),
                Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(12)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const FanPulse(size: 5, color: AfcColors.yellow),
                          const SizedBox(width: 2),
                          Text(l.f('title').toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(t[0], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1.1)),
                    const SizedBox(height: 2),
                    Text(t[1], maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w600, height: 1.3)),
                    const Spacer(),
                    Row(children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onJoin();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(16)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(t[2], style: const TextStyle(color: AfcColors.greenDeep, fontSize: 10, fontWeight: FontWeight.w900)),
                            const SizedBox(width: 2),
                            Icon(l.isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 13, color: AfcColors.greenDeep),
                          ]),
                        ),
                      ),
                      const Spacer(),
                      _chip(Icons.forum_rounded, s.posts.length, fanT(l, 'posts')),
                      const SizedBox(width: 5),
                      _chip(Icons.emoji_events_rounded, s.openPredictions.length, fanT(l, 'predictions')),
                      const SizedBox(width: 5),
                      _chip(Icons.celebration_rounded, s.openChallenges.length, fanT(l, 'challenges')),
                    ]),
                  ]),
                ),
                // 📷 Coin caméra — ADMIN uniquement
                if (widget.isAdmin)
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: GestureDetector(
                      onTap: widget.uploading ? null : widget.onEditPhoto,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle, border: Border.all(color: AfcColors.glassBorder)),
                        child: widget.uploading ? const Padding(padding: EdgeInsets.all(7), child: CircularProgressIndicator(strokeWidth: 2, color: AfcColors.green)) : const Icon(Icons.add_a_photo_rounded, size: 15, color: AfcColors.green),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔵 STORIES — anneaux qui tournent
// ═══════════════════════════════════════════════════════════════════════════

class _StoriesRow extends ConsumerStatefulWidget {
  final VoidCallback onAdd;
  final ValueChanged<FanStory> onView;
  const _StoriesRow({required this.onAdd, required this.onView});

  @override
  ConsumerState<_StoriesRow> createState() => _StoriesRowState();
}

class _StoriesRowState extends ConsumerState<_StoriesRow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final st = ref.watch(fanZoneProvider);
    final me = ref.watch(afconAuthProvider);
    final stories = _storiesOf(st);

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: stories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          if (i == 0) {
            return GestureDetector(
              onTap: widget.onAdd,
              child: SizedBox(
                width: 56,
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AfcColors.green.withOpacity(0.45), width: 1.6)),
                      child: FanAvatar(user: me.toFanUser(), size: 44),
                    ),
                    PositionedDirectional(bottom: -1, end: -1, child: Container(width: 18, height: 18, decoration: BoxDecoration(color: AfcColors.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), child: const Icon(Icons.add_rounded, size: 12, color: Colors.white))),
                  ]),
                  const SizedBox(height: 4),
                  Text(fanT(l, 'your_story'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 9.5, fontWeight: FontWeight.w700)),
                ]),
              ),
            );
          }
          final s = stories[i - 1];
          return GestureDetector(
            onTap: () => widget.onView(s),
            child: SizedBox(
              width: 56,
              child: Column(children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(alignment: Alignment.center, children: [
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, __) => Transform.rotate(
                        angle: _c.value * 2 * math.pi,
                        child: Container(width: 52, height: 52, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [AfcColors.green, AfcColors.lime, AfcColors.yellow, AfcColors.orange, AfcColors.green]))),
                      ),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                      child: ClipOval(child: CachedNetworkImage(imageUrl: s.thumbUrl, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: AfcColors.green.withOpacity(0.15)))),
                    ),
                  ]),
                ),
                const SizedBox(height: 4),
                Text(s.userName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 9.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Lecteur de story : barre de progression, se ferme tout seul.
class _StoryViewer extends StatefulWidget {
  final FanStory story;
  const _StoryViewer({required this.story});

  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) Navigator.pop(context);
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.story;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Stack(children: [
          ClipRRect(borderRadius: BorderRadius.circular(22), child: CachedNetworkImage(imageUrl: s.mediaUrl ?? s.thumbUrl, fit: BoxFit.contain, filterQuality: FilterQuality.high)),
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: AnimatedBuilder(animation: _c, builder: (_, __) => ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: _c.value, minHeight: 3, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation(Colors.white)))),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: AfcColors.greenDeep.withOpacity(0.85), borderRadius: BorderRadius.circular(12)), child: Text(s.userName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📑 ONGLETS ÉPINGLÉS — pastille glissante + badges
// ═══════════════════════════════════════════════════════════════════════════

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  final int index;
  final List<(IconData, String, int)> items;
  final ValueChanged<int> onChanged;
  _TabsDelegate({required this.index, required this.items, required this.onChanged});

  @override
  double get minExtent => 50;
  @override
  double get maxExtent => 50;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(color: Colors.white.withOpacity(overlapsContent ? 0.92 : 0.72), border: overlapsContent ? const Border(bottom: BorderSide(color: AfcColors.line)) : null),
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: _kMaxW), child: _TabBar(index: index, items: items, onChanged: onChanged))),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsDelegate old) => true;
}

class _TabBar extends StatelessWidget {
  final int index;
  final List<(IconData, String, int)> items;
  final ValueChanged<int> onChanged;
  const _TabBar({required this.index, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final total = c.maxWidth - 20;
      final selW = (total * 0.34).clamp(92.0, 150.0).toDouble();
      final other = (total - selW) / (items.length - 1);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: i == index ? selW : other,
                height: 36,
                decoration: BoxDecoration(
                  color: i == index ? AfcColors.green : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: i == index ? [BoxShadow(color: AfcColors.green.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))] : null,
                ),
                child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(items[i].$1, size: 16, color: i == index ? Colors.white : AfcColors.muted),
                      if (i == index) ...[const SizedBox(width: 5), Text(items[i].$2, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800))],
                    ]),
                  ),
                  if (items[i].$3 > 0 && i != index)
                    PositionedDirectional(
                      top: 1,
                      end: other * 0.18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(color: AfcColors.orange, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 1.2)),
                        child: Text(items[i].$3 > 9 ? '9+' : '${items[i].$3}', style: const TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.w900)),
                      ),
                    ),
                ]),
              ),
            ),
        ]),
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 BLOCS DE L'ACCUEIL
// ═══════════════════════════════════════════════════════════════════════════

class _QuickRow extends StatelessWidget {
  final List<(IconData, String, Color, VoidCallback)> items;
  const _QuickRow({required this.items});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (_, i) {
          final it = items[i];
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              it.$4();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(color: it.$3.withOpacity(0.10), borderRadius: BorderRadius.circular(17), border: Border.all(color: it.$3.withOpacity(0.35))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(it.$1, size: 14, color: it.$3), const SizedBox(width: 5), Text(it.$2, style: const TextStyle(color: AfcColors.text, fontSize: 10.5, fontWeight: FontWeight.w800))]),
            ),
          );
        },
      ),
    );
  }
}

class _ZoneChips extends StatelessWidget {
  final List<FanZoneCountry> zones;
  final String allLabel;
  final VoidCallback onAll;
  final ValueChanged<FanZoneCountry> onOpen;
  const _ZoneChips({required this.zones, required this.allLabel, required this.onAll, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: zones.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (_, i) {
          if (i == 0) {
            return GestureDetector(
              onTap: onAll,
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: AfcColors.green, borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.public_rounded, size: 14, color: Colors.white), const SizedBox(width: 5), Text(allLabel, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800))])),
            );
          }
          final z = zones[i - 1];
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onOpen(z);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), borderRadius: BorderRadius.circular(18), border: Border.all(color: z.joinedByMe ? AfcColors.green : AfcColors.line, width: z.joinedByMe ? 1.5 : 1)),
              child: Row(children: [
                Text(z.flag, style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 5),
                Text(z.name, style: const TextStyle(color: AfcColors.text, fontSize: 10.5, fontWeight: FontWeight.w800)),
                const SizedBox(width: 5),
                Text(fanCountShort(z.memberCount), style: const TextStyle(color: AfcColors.faint, fontSize: 9.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _TopFans extends StatelessWidget {
  final List entries;
  final String title;
  const _TopFans({required this.entries, required this.title});

  @override
  Widget build(BuildContext context) {
    const medals = ['🥇', '🥈', '🥉'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(title: title, icon: Icons.military_tech_rounded, color: AfcColors.orange),
      const SizedBox(height: 8),
      SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: entries.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final e = entries[i];
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 350 + i * 70),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v.clamp(0.0, 1.1), child: child),
              child: SizedBox(
                width: 62,
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    FanAvatar(user: e.user, size: 44, ring: i < 3),
                    if (i < 3) PositionedDirectional(bottom: -4, end: -6, child: Text(medals[i], style: const TextStyle(fontSize: 16))),
                  ]),
                  const SizedBox(height: 5),
                  Text(e.user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 9.5, fontWeight: FontWeight.w800)),
                  Text('${e.user.points} pts', style: const TextStyle(color: AfcColors.green, fontSize: 9, fontWeight: FontWeight.w900)),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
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

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      blur: 0,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tint: const Color(0xFFFFEDEC),
      border: AfcColors.red.withOpacity(0.35),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: AfcColors.red, size: 14),
        const SizedBox(width: 7),
        Expanded(child: Text(message, style: const TextStyle(color: AfcColors.muted, fontSize: 10, height: 1.3))),
        TextButton(
          onPressed: onDismiss,
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 7), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
          child: const Text('OK', style: TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800, fontSize: 11)),
        ),
      ]),
    );
  }
}
