// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/fanzone/fan_zone_country_page.dart
// 🌍 ESPACE FAN ZONE (pays / communauté) — vraie page réseau social
// ─ Couverture + drapeau + stats · rejoindre/quitter · fil de zone pleine
//   largeur · compositeur de zone (FanComposer zoneIso) · édition ADMIN
// ─ 5 langues + RTL · charte officielle claire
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
import '../../widgets/fanzone_post_card.dart';
import '../../widgets/fanzone_strings.dart';

class FanZoneCountryPage extends ConsumerStatefulWidget {
  final String iso;
  const FanZoneCountryPage({super.key, required this.iso});

  @override
  ConsumerState<FanZoneCountryPage> createState() => _FanZoneCountryPageState();
}

class _FanZoneCountryPageState extends ConsumerState<FanZoneCountryPage> {
  final _scroll = ScrollController();
  final _composerKey = GlobalKey<FanComposerState>();
  late final String _iso = widget.iso.toLowerCase();
  bool _loadingPosts = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(fanZoneProvider.notifier).ensureLoaded();
      await _loadPosts();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    if (!mounted) return;
    setState(() => _loadingPosts = true);
    await ref.read(fanZoneProvider.notifier).loadZonePosts(_iso);
    if (mounted) setState(() => _loadingPosts = false);
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(fanZoneProvider.notifier).refresh(),
      ref.read(fanZoneProvider.notifier).loadZonePosts(_iso),
    ]);
  }

  void _sheet(Widget sheet) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => sheet);

  Future<void> _join() async {
    final l = AfcLang.of(context);
    HapticFeedback.selectionClick();
    final ok = await ref.read(fanZoneProvider.notifier).toggleJoinZone(_iso);
    if (!mounted) return;
    if (!ok) fanSnack(context, ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic'), error: true);
  }

  Future<void> _toggleQualified(FanZoneCountry z, bool v) async {
    final l = AfcLang.of(context);
    final ok = await ref.read(fanZoneProvider.notifier).adminSetZoneQualified(_iso, v);
    if (!mounted) return;
    fanSnack(context, ok ? l.f('publish_success') : (ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic')), error: !ok);
  }

  Color? _accent(String? hex) {
    if (hex == null) return null;
    final h = hex.replaceAll('#', '').trim();
    if (h.length != 6) return null;
    final v = int.tryParse(h, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final state = ref.watch(fanZoneProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final zone = state.zoneByIso(_iso);
    final posts = state.zonePostsFor(_iso);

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
                onRefresh: _refresh,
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
                      leading: IconButton(iconSize: 20, icon: const Icon(Icons.arrow_back_rounded, color: AfcColors.text), onPressed: () => Navigator.of(context).maybePop()),
                      title: Row(children: [
                        Container(width: 30, height: 30, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AfcColors.line)), alignment: Alignment.center, child: Text(zone?.flag ?? '🏳️', style: const TextStyle(fontSize: 15))),
                        const SizedBox(width: 9),
                        Expanded(child: afcBarTitle(zone?.name ?? _iso.toUpperCase(), zone == null ? l.f('countries_title') : l.f(zone.isCountry ? 'zone_kind_country' : 'zone_kind_community'))),
                      ]),
                      actions: [
                        if (isAdmin && zone != null)
                          IconButton(tooltip: l.f('zone_edit'), iconSize: 18, icon: const Icon(Icons.edit_rounded, color: AfcColors.green), onPressed: () => _sheet(FanAdminZoneSheet(existing: zone))),
                        IconButton(tooltip: l.f('refresh'), iconSize: 20, icon: const Icon(Icons.refresh_rounded, color: AfcColors.green), onPressed: _refresh),
                        const SizedBox(width: 4),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
                        child: zone == null
                            ? (state.isLoading
                                ? const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                                : AfcGlass(child: FanEmpty(icon: Icons.public_off_rounded, title: l.f('countries_empty'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan)))
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.errorMessage != null) ...[
                                    AfcGlass(blur: 0, radius: 16, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), tint: const Color(0xFFFFEDEC), border: AfcColors.red.withOpacity(0.35),
                                      child: Row(children: [
                                        const Icon(Icons.error_outline_rounded, color: AfcColors.red, size: 15),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(state.errorMessage!, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.3))),
                                        TextButton(onPressed: () => ref.read(fanZoneProvider.notifier).clearError(), child: const Text('OK', style: TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800, fontSize: 11.5))),
                                      ])),
                                    const SizedBox(height: 12),
                                  ],
                                  _header(l, zone, posts.length, isAdmin),
                                  const SizedBox(height: 14),
                                  if (!zone.qualified && !isAdmin)
                                    AfcGlass(child: FanEmpty(icon: Icons.lock_clock_rounded, title: l.f('zone_closed'), sub: l.f('countries_empty_sub'), color: AfcColors.cyan))
                                  else ...[
                                    if (zone.joinedByMe)
                                      FanComposer(key: _composerKey, zoneIso: _iso, hint: l.f('zone_post_hint', a: {'name': zone.name}), canOfficial: isAdmin)
                                    else
                                      _joinBanner(l),
                                    const SizedBox(height: 14),
                                    FanHeader(title: l.f('zone_posts', a: {'n': '${posts.length}'}), icon: Icons.forum_rounded),
                                    const SizedBox(height: 10),
                                    if (_loadingPosts && posts.isEmpty)
                                      const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: AfcColors.green)))
                                    else if (posts.isEmpty)
                                      AfcGlass(child: FanEmpty(icon: Icons.forum_rounded, title: l.f('zone_empty'), sub: l.f('empty_feed_sub')))
                                    else
                                      for (final p in posts) FanPostCard(post: p),
                                  ],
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

  // ─── En-tête : couverture + drapeau + stats + rejoindre ───

  Widget _header(AfcLang l, FanZoneCountry z, int postCount, bool isAdmin) {
    final accent = _accent(z.accentHex) ?? AfcColors.greenDeep;
    return AfcGlass(
      radius: 24,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
            child: SizedBox(
              height: 120,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (z.coverUrl != null && z.coverUrl!.isNotEmpty)
                    CachedNetworkImage(imageUrl: z.coverUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: accent))
                  else
                    Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.green, accent]))),
                  DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.3, 1.0], colors: [Colors.transparent, accent.withOpacity(0.85)]))),
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.88), borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(z.qualified ? Icons.verified_rounded : Icons.lock_clock_rounded, size: 12, color: z.qualified ? AfcColors.green : AfcColors.orange),
                        const SizedBox(width: 4),
                        Text(z.qualified ? l.f('official_badge') : l.f('zone_closed'), style: const TextStyle(color: AfcColors.text, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                      ]),
                    ),
                  ),
                  PositionedDirectional(
                    start: 14,
                    end: 14,
                    bottom: 10,
                    child: Row(children: [
                      Container(width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: Colors.white, width: 2), boxShadow: [BoxShadow(color: accent.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))]), alignment: Alignment.center, child: Text(z.flag, style: const TextStyle(fontSize: 22))),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(z.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, height: 1.1)),
                        Text(l.f(z.isCountry ? 'zone_kind_country' : 'zone_kind_community'), style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 10, fontWeight: FontWeight.w700)),
                      ])),
                    ]),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (z.description != null && z.description!.isNotEmpty) ...[
                  Text(z.description!, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.45)),
                  const SizedBox(height: 10),
                ],
                Row(children: [
                  _chip(Icons.groups_rounded, l.f('zone_members', a: {'n': '${z.memberCount}'}), AfcColors.cyan),
                  const SizedBox(width: 7),
                  _chip(Icons.forum_rounded, l.f('zone_posts', a: {'n': '$postCount'}), AfcColors.green),
                  const Spacer(),
                  if (z.qualified || isAdmin)
                    z.joinedByMe
                        ? OutlinedButton.icon(
                            onPressed: _join,
                            style: OutlinedButton.styleFrom(foregroundColor: AfcColors.green, side: BorderSide(color: AfcColors.green.withOpacity(0.5)), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            icon: const Icon(Icons.check_rounded, size: 15),
                            label: Text(l.f('zone_joined'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          )
                        : FilledButton.icon(
                            onPressed: _join,
                            style: FilledButton.styleFrom(backgroundColor: AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            icon: const Icon(Icons.add_rounded, size: 15),
                            label: Text(l.f('zone_join'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                          ),
                ]),
                if (isAdmin) ...[
                  const Divider(height: 20, color: AfcColors.line),
                  Row(children: [
                    const Icon(Icons.admin_panel_settings_rounded, size: 14, color: AfcColors.red),
                    const SizedBox(width: 6),
                    Expanded(child: Text(l.f('f_qualified'), style: const TextStyle(color: AfcColors.text, fontSize: 11.5, fontWeight: FontWeight.w700))),
                    Switch.adaptive(value: z.qualified, activeColor: AfcColors.green, onChanged: (v) => _toggleQualified(z, v)),
                  ]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.25))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _joinBanner(AfcLang l) {
    return AfcGlass(
      radius: 20,
      padding: const EdgeInsets.all(12),
      tint: AfcColors.yellow.withOpacity(0.14),
      border: AfcColors.yellow.withOpacity(0.6),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: AfcColors.orange, size: 18),
        const SizedBox(width: 9),
        Expanded(child: Text(l.f('zone_join_to_post'), style: const TextStyle(color: AfcColors.muted, fontSize: 11, height: 1.35))),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: _join,
          style: FilledButton.styleFrom(backgroundColor: AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          child: Text(l.f('zone_join'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}
