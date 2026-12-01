// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_sidebar.dart
// 📊 Colonne droite : match du jour (compte à rebours) · classement · espaces
// qualifiés · stories · sondage express. S'adapte à sa largeur (mode compact).
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/afcon_hub_theme.dart';
import '../models/afcon_models.dart';
import '../models/fanzone_models.dart';
import '../providers/afcon_match_provider.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_cards.dart';
import 'fanzone_strings.dart';

class FanSidebar extends ConsumerStatefulWidget {
  final bool compact;
  final ValueChanged<int> onTab;
  final ValueChanged<FanZoneCountry> onOpenZone;
  final VoidCallback onAddStory;
  final ValueChanged<FanStory> onViewStory;

  const FanSidebar({super.key, required this.compact, required this.onTab, required this.onOpenZone, required this.onAddStory, required this.onViewStory});

  @override
  ConsumerState<FanSidebar> createState() => _FanSidebarState();
}

class _FanSidebarState extends ConsumerState<FanSidebar> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(afconNotifierProvider.notifier).ensureLoaded());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  AfconMatch? _pick(AfconState s) {
    final live = s.matches.where((m) => m.status.isLive);
    if (live.isNotEmpty) return live.first;
    return s.upcomingMatches.isEmpty ? null : s.upcomingMatches.first;
  }

  Widget _card({required Widget child, Color? tint, Color? border}) {
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: AfcGlass(radius: 18, padding: EdgeInsets.all(widget.compact ? 8 : 12), tint: tint ?? AfcColors.glass, border: border ?? AfcColors.glassBorder, child: child));
  }

  Widget _title(IconData icon, Color color, String text, {String? action, VoidCallback? onAction}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [Icon(icon, color: color, size: widget.compact ? 14 : 17), const SizedBox(width: 5), Expanded(child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: widget.compact ? 10.5 : 12.5, fontWeight: FontWeight.w900, height: 1.1))), if (action != null && !widget.compact) GestureDetector(onTap: onAction, child: Text(action, style: const TextStyle(color: AfcColors.green, fontSize: 9.5, fontWeight: FontWeight.w800)))]),
    );
  }

  Widget _flagCircle(AfconTeam? t, double size) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AfcColors.green.withOpacity(0.25))), alignment: Alignment.center, child: Text(t?.country.flagEmoji ?? '🏳️', style: TextStyle(fontSize: size * 0.5)));
  }

  Widget _matchCard(AfcLang l, AfconState af) {
    final m = _pick(af);
    if (m == null) return _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title(Icons.emoji_events_rounded, AfcColors.yellow, l.f('match_day_title')), Text(l.f('no_match'), style: const TextStyle(color: AfcColors.faint, fontSize: 10.5))]));
    final home = af.teamById(m.homeTeamId);
    final away = af.teamById(m.awayTeamId);
    final left = m.scheduledAt.difference(DateTime.now());
    final live = m.status.isLive;
    final d = left.isNegative ? Duration.zero : left;
    String two(int n) => n.toString().padLeft(2, '0');
    final box = widget.compact ? 22.0 : 34.0;

    Widget unit(String v, String label) => Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 2), padding: const EdgeInsets.symmetric(vertical: 4), decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.08), borderRadius: BorderRadius.circular(10)), child: Column(children: [Text(v, style: TextStyle(color: AfcColors.text, fontSize: widget.compact ? 11 : 15, fontWeight: FontWeight.w900, height: 1)), Text(label, style: TextStyle(color: AfcColors.green, fontSize: widget.compact ? 6.5 : 8, fontWeight: FontWeight.w800))])));

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.emoji_events_rounded, AfcColors.yellow, l.f('match_day_title')),
          if (!widget.compact) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(m.stage.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.faint, fontSize: 9.5))),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [_flagCircle(home, box), const SizedBox(height: 3), SizedBox(width: widget.compact ? 30 : 56, child: Text(home?.shortName ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 9, fontWeight: FontWeight.w800)))]),
            Padding(padding: EdgeInsets.only(top: box / 2 - 7), child: Text(live ? m.displayScore : 'VS', style: TextStyle(color: live ? AfcColors.red : AfcColors.text, fontSize: widget.compact ? 10 : 13, fontWeight: FontWeight.w900))),
            Column(children: [_flagCircle(away, box), const SizedBox(height: 3), SizedBox(width: widget.compact ? 30 : 56, child: Text(away?.shortName ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 9, fontWeight: FontWeight.w800)))]),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: FilledButton(onPressed: () => widget.onTab(2), style: FilledButton.styleFrom(backgroundColor: AfcColors.green, foregroundColor: Colors.white, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: widget.compact ? const Icon(Icons.thumb_up_alt_rounded, size: 16) : Text(l.f('match_predict'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
          ),
          if (!live) ...[
            const SizedBox(height: 8),
            Row(children: [unit(two(d.inHours.clamp(0, 99).toInt()), l.f('h_unit')), unit(two(d.inMinutes % 60), l.f('min_unit')), unit(two(d.inSeconds % 60), l.f('s_unit'))]),
          ],
        ],
      ),
    );
  }

  Widget _leaderboard(AfcLang l, FanZoneState s) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.workspace_premium_rounded, AfcColors.orange, l.f('leaderboard_title')),
          if (s.leaderboard.isEmpty)
            Text(l.f('empty_feed'), style: const TextStyle(color: AfcColors.faint, fontSize: 10.5))
          else
            for (final e in s.leaderboard.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  Container(width: 20, height: 20, decoration: BoxDecoration(color: (e.rank == 1 ? AfcColors.yellow : (e.rank == 2 ? const Color(0xFFBFC0C0) : const Color(0xFFCD7F32))).withOpacity(0.25), shape: BoxShape.circle), alignment: Alignment.center, child: Text('${e.rank}', style: const TextStyle(color: AfcColors.text, fontSize: 9.5, fontWeight: FontWeight.w900))),
                  const SizedBox(width: 6),
                  Expanded(child: Text(e.user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: widget.compact ? 9.5 : 11, fontWeight: FontWeight.w700))),
                  Text(fanCountShort(e.user.points), style: const TextStyle(color: AfcColors.green, fontSize: 9.5, fontWeight: FontWeight.w900)),
                ]),
              ),
        ],
      ),
    );
  }

  Widget _zones(AfcLang l, FanZoneState s) {
    final zones = s.qualifiedZones.take(widget.compact ? 6 : 9).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.public_rounded, AfcColors.cyan, l.f('countries_title'), action: l.f('see_all'), onAction: () => widget.onTab(1)),
          if (zones.isEmpty)
            Text(l.f('countries_empty'), style: const TextStyle(color: AfcColors.faint, fontSize: 10.5))
          else
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final z in zones)
                GestureDetector(
                  onTap: () => widget.onOpenZone(z),
                  child: Container(width: widget.compact ? 36 : 54, padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11), border: Border.all(color: AfcColors.line)), child: Column(children: [Text(z.flag, style: TextStyle(fontSize: widget.compact ? 16 : 20)), if (!widget.compact) Text(z.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 8, fontWeight: FontWeight.w700))])),
                ),
            ]),
        ],
      ),
    );
  }

  Widget _stories(AfcLang l, FanZoneState s) {
    final size = widget.compact ? 34.0 : 44.0;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(Icons.local_fire_department_rounded, AfcColors.orange, l.f('stories_title')),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final st in s.stories.take(widget.compact ? 3 : 6))
              GestureDetector(
                onTap: () => widget.onViewStory(st),
                child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: st.seen ? AfcColors.faint : AfcColors.green, width: 2)), child: ClipOval(child: st.thumbUrl.isEmpty ? Container(color: AfcColors.line) : CachedNetworkImage(imageUrl: st.thumbUrl, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: AfcColors.line)))),
              ),
            GestureDetector(onTap: widget.onAddStory, child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AfcColors.green.withOpacity(0.4))), child: const Icon(Icons.add_rounded, color: AfcColors.green, size: 20))),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final s = ref.watch(fanZoneProvider);
    final af = ref.watch(afconNotifierProvider);
    final poll = s.featuredPoll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _matchCard(l, af),
        _leaderboard(l, s),
        _zones(l, s),
        _stories(l, s),
        if (poll != null) FanPollCard(poll: poll, compact: widget.compact),
      ],
    );
  }
}
