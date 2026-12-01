// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_cards.dart
// 🧩 Cartes Fan Zone : sondage · pronostic · défi · événement · espace · « À ne pas manquer »
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_strings.dart';

String fanRemaining(DateTime end) {
  final d = end.difference(DateTime.now());
  if (d.isNegative) return '—';
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
  return '${d.inMinutes}m';
}

class FanHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final Widget? trailing;
  const FanHeader({super.key, required this.title, required this.icon, this.color = AfcColors.green, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 4, height: 28, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color, AfcColors.yellow]), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 9),
        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(9)), child: Icon(icon, color: color, size: 16)),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)), if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.faint, fontSize: 9.5))])),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class FanEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final Color color;
  const FanEmpty({super.key, required this.icon, required this.title, required this.sub, this.color = AfcColors.faint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(children: [Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle), child: Icon(icon, color: color, size: 30)), const SizedBox(height: 12), Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11, height: 1.4))]),
    );
  }
}

class FanOptionRow extends StatelessWidget {
  final FanVoteOption option;
  final int total;
  final bool selected;
  final bool enabled;
  final bool compact;
  final VoidCallback onTap;
  const FanOptionRow({super.key, required this.option, required this.total, required this.selected, required this.enabled, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final pct = option.percentOf(total);
    final showBars = selected || !enabled;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 12, vertical: compact ? 6 : 9),
          decoration: BoxDecoration(color: selected ? AfcColors.green.withOpacity(0.12) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? AfcColors.green : AfcColors.line, width: selected ? 1.6 : 1)),
          child: Column(
            children: [
              Row(
                children: [
                  if (option.flag != null && !compact) ...[Text(option.flag!, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6)],
                  Expanded(child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: compact ? 10.5 : 12, fontWeight: selected ? FontWeight.w800 : FontWeight.w600))),
                  if (showBars) Text('${pct.toStringAsFixed(0)}%', style: TextStyle(color: AfcColors.green, fontSize: compact ? 10 : 11, fontWeight: FontWeight.w900)),
                ],
              ),
              if (showBars) ...[const SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: pct / 100, minHeight: 5, backgroundColor: AfcColors.line, valueColor: AlwaysStoppedAnimation(selected ? AfcColors.green : AfcColors.faint)))],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _voted(BuildContext context, bool ok, AfcLang l, WidgetRef ref) async {
  if (!context.mounted) return;
  if (ok) {
    fanSnack(context, l.f('vote_success'));
  } else {
    final err = ref.read(fanZoneProvider).errorMessage;
    if (err != null) fanSnack(context, err, error: true);
  }
}

class FanPollCard extends ConsumerWidget {
  final FanPoll poll;
  final bool compact;
  const FanPollCard({super.key, required this.poll, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final total = poll.computedTotal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: compact ? 16 : 20,
        padding: EdgeInsets.all(compact ? 8 : 14),
        tint: const Color(0xCCF0FBF5),
        border: AfcColors.green.withOpacity(0.30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [const Icon(Icons.how_to_vote_rounded, color: AfcColors.green, size: 16), const SizedBox(width: 6), Expanded(child: Text(l.f('express_poll_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.green, fontSize: 11, fontWeight: FontWeight.w900))), if (poll.endsAt != null && !compact) Text(fanRemaining(poll.endsAt!), style: const TextStyle(color: AfcColors.orange, fontSize: 9.5, fontWeight: FontWeight.w800))]),
            const SizedBox(height: 6),
            Text(poll.question, maxLines: compact ? 3 : 4, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: compact ? 11 : 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final o in poll.options) FanOptionRow(option: o, total: total, compact: compact, selected: poll.votedOptionId == o.id, enabled: poll.isOpen && !poll.hasVoted, onTap: () async => _voted(context, await ref.read(fanZoneProvider.notifier).votePoll(poll.id, o.id), l, ref)),
            Text(l.f('total_votes', a: {'n': '$total'}), style: const TextStyle(color: AfcColors.faint, fontSize: 9.5)),
          ],
        ),
      ),
    );
  }
}

class FanPredictionCard extends ConsumerWidget {
  final FanPrediction pred;
  const FanPredictionCard({super.key, required this.pred});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final total = pred.computedTotal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AfcGlass(
        radius: 20,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(gradient: LinearGradient(colors: [AfcColors.red.withOpacity(0.10), AfcColors.yellow.withOpacity(0.14)]), borderRadius: const BorderRadius.vertical(top: Radius.circular(19)), border: const Border(bottom: BorderSide(color: AfcColors.line))),
              child: Row(children: [Text(pred.homeFlag, style: const TextStyle(fontSize: 22)), const SizedBox(width: 8), Expanded(child: Text(pred.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13, fontWeight: FontWeight.w900))), Text(pred.awayFlag, style: const TextStyle(fontSize: 22))]),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final o in pred.options) FanOptionRow(option: o, total: total, selected: pred.votedOptionId == o.id, enabled: pred.isOpen && !pred.hasVoted, onTap: () async => _voted(context, await ref.read(fanZoneProvider.notifier).votePrediction(pred.id, o.id), l, ref)),
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l.f('total_votes', a: {'n': '$total'}), style: const TextStyle(color: AfcColors.faint, fontSize: 10)), if (pred.endsAt != null) Text(l.f('ends_in', a: {'t': fanRemaining(pred.endsAt!)}), style: const TextStyle(color: AfcColors.orange, fontSize: 10, fontWeight: FontWeight.w800))]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FanChallengeCard extends ConsumerWidget {
  final FanChallenge challenge;
  const FanChallengeCard({super.key, required this.challenge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final c = challenge;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AfcGlass(
        radius: 20,
        padding: EdgeInsets.zero,
        border: AfcColors.lime.withOpacity(0.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (c.imageUrl != null) ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(19)), child: AspectRatio(aspectRatio: 16 / 8, child: CachedNetworkImage(imageUrl: c.imageUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: AfcColors.lime.withOpacity(0.15), child: const Icon(Icons.celebration_rounded, color: AfcColors.lime, size: 34))))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [const Icon(Icons.celebration_rounded, color: AfcColors.lime, size: 18), const SizedBox(width: 8), Expanded(child: Text(c.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)))]),
                  const SizedBox(height: 6),
                  Text(c.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 12, height: 1.4)),
                  if (c.prize != null) ...[const SizedBox(height: 8), Row(children: [const Icon(Icons.card_giftcard_rounded, size: 14, color: AfcColors.orange), const SizedBox(width: 6), Expanded(child: Text(c.prize!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 11, fontWeight: FontWeight.w800)))])],
                  for (final r in c.rules.take(3)) Padding(padding: const EdgeInsets.only(top: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(margin: const EdgeInsets.only(top: 5), width: 5, height: 5, decoration: const BoxDecoration(color: AfcColors.lime, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(r, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.3)))])),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.groups_rounded, size: 14, color: AfcColors.faint),
                      const SizedBox(width: 5),
                      Text('${c.participationCount}', style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: c.participatedByMe || !c.isOpen ? null : () async {
                          HapticFeedback.selectionClick();
                          final ok = await ref.read(fanZoneProvider.notifier).participateChallenge(c.id);
                          if (!context.mounted) return;
                          fanSnack(context, ok ? l.f('part_success') : (ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic')), error: !ok);
                        },
                        style: FilledButton.styleFrom(backgroundColor: c.participatedByMe ? AfcColors.faint : AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        icon: Icon(c.participatedByMe ? Icons.check_rounded : Icons.add_rounded, size: 16),
                        label: Text(c.participatedByMe ? l.f('participated') : l.f('participate'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FanEventCard extends ConsumerWidget {
  final FanEvent event;
  const FanEventCard({super.key, required this.event});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final e = event;
    final spots = e.capacity != null ? (e.capacity! - e.registeredCount).clamp(0, 999999).toInt() : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AfcGlass(
        radius: 20,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (e.coverUrl != null) ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(19)), child: AspectRatio(aspectRatio: 16 / 7, child: CachedNetworkImage(imageUrl: e.coverUrl!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: AfcColors.line), errorWidget: (_, __, ___) => Container(color: AfcColors.green.withOpacity(0.12), child: const Icon(Icons.event_rounded, color: AfcColors.green, size: 34))))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: LinearGradient(colors: [AfcColors.green.withOpacity(0.14), AfcColors.yellow.withOpacity(0.16)]), borderRadius: BorderRadius.circular(12), border: Border.all(color: AfcColors.green.withOpacity(0.25))), child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${e.startsAt.day}', style: const TextStyle(color: AfcColors.greenDeep, fontSize: 17, fontWeight: FontWeight.w900, height: 1)), Text(l.date('MMM', e.startsAt).toUpperCase(), style: const TextStyle(color: AfcColors.green, fontSize: 8, fontWeight: FontWeight.w800))])),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            Row(children: [const Icon(Icons.place_rounded, size: 12, color: AfcColors.faint), const SizedBox(width: 4), Expanded(child: Text(e.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 11)))]),
                            Row(children: [const Icon(Icons.schedule_rounded, size: 12, color: AfcColors.faint), const SizedBox(width: 4), Text(l.date('HH:mm', e.startsAt), style: const TextStyle(color: AfcColors.muted, fontSize: 11)), if (e.tag != null) ...[const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: AfcColors.cyan.withOpacity(0.14), borderRadius: BorderRadius.circular(7)), child: Text(e.tag!, style: const TextStyle(color: AfcColors.cyan, fontSize: 8.5, fontWeight: FontWeight.w800)))]]),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (e.description.isNotEmpty) ...[const SizedBox(height: 10), Text(e.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 12, height: 1.4))],
                  if (e.capacity != null && e.capacity! > 0) ...[const SizedBox(height: 10), Row(children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: e.fillRatio, minHeight: 6, backgroundColor: AfcColors.line, valueColor: AlwaysStoppedAnimation(e.isFull ? AfcColors.red : AfcColors.green)))), const SizedBox(width: 8), Text('${e.registeredCount}/${e.capacity}', style: const TextStyle(color: AfcColors.muted, fontSize: 10, fontWeight: FontWeight.w700))])],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (spots != null) Expanded(child: Text(e.isFull ? l.f('full') : l.f('spots_left', a: {'n': '$spots'}), style: TextStyle(color: e.isFull ? AfcColors.red : AfcColors.green, fontSize: 11, fontWeight: FontWeight.w800))) else const Spacer(),
                      FilledButton.icon(
                        onPressed: e.isFull && !e.registeredByMe ? null : () async {
                          HapticFeedback.selectionClick();
                          final ok = await ref.read(fanZoneProvider.notifier).registerEvent(e.id);
                          if (!context.mounted) return;
                          fanSnack(context, ok ? l.f('reg_success') : (ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic')), error: !ok);
                        },
                        style: FilledButton.styleFrom(backgroundColor: e.registeredByMe ? AfcColors.faint : AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        icon: Icon(e.registeredByMe ? Icons.check_rounded : Icons.person_add_alt_1_rounded, size: 16),
                        label: Text(e.registeredByMe ? l.f('registered') : l.f('register'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tuile d'un espace (pays / communauté) dans l'onglet « Espaces ».
class FanZoneTile extends StatelessWidget {
  final FanZoneCountry zone;
  final bool admin;
  final VoidCallback onTap;
  const FanZoneTile({super.key, required this.zone, required this.onTap, this.admin = false});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AfcGlass(
        radius: 20,
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            if (zone.coverUrl != null) Positioned.fill(child: Opacity(opacity: 0.30, child: CachedNetworkImage(imageUrl: zone.coverUrl!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox.shrink()))),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [Text(zone.flag, style: const TextStyle(fontSize: 30)), const Spacer(), if (zone.joinedByMe) const Icon(Icons.check_circle_rounded, color: AfcColors.green, size: 18), if (admin && !zone.qualified) Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AfcColors.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(8)), child: Text(l.f('zone_closed'), style: const TextStyle(color: AfcColors.orange, fontSize: 8, fontWeight: FontWeight.w900)))]),
                  const SizedBox(height: 8),
                  Text(zone.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 14, fontWeight: FontWeight.w900)),
                  Text(zone.isCountry ? l.f('zone_kind_country') : l.f('zone_kind_community'), style: const TextStyle(color: AfcColors.green, fontSize: 9.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Row(children: [const Icon(Icons.people_rounded, size: 13, color: AfcColors.faint), const SizedBox(width: 4), Text(fanCountShort(zone.memberCount), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)), const SizedBox(width: 12), const Icon(Icons.article_rounded, size: 13, color: AfcColors.faint), const SizedBox(width: 4), Text(fanCountShort(zone.postCount), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700))]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String fanCountShort(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

/// « À ne pas manquer » : cartes photo + texte, créées par l'admin.
class FanHighlightsSection extends ConsumerWidget {
  final List<FanHighlight> highlights;
  final bool isAdmin;
  final VoidCallback onAdd;
  const FanHighlightsSection({super.key, required this.highlights, required this.isAdmin, required this.onAdd});

  void _open(BuildContext context, WidgetRef ref, FanHighlight h) {
    final l = AfcLang.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AfcSheetShell(
        heightFactor: 0.82,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const AfcSheetHandle(),
            if (h.imageUrl != null) ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 16 / 9, child: CachedNetworkImage(imageUrl: h.imageUrl!, fit: BoxFit.cover, filterQuality: FilterQuality.high))),
            const SizedBox(height: 12),
            Row(children: [if (h.tag != null) Container(margin: const EdgeInsetsDirectional.only(end: 8), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(10)), child: Text(h.tag!, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 9, fontWeight: FontWeight.w900))), const Icon(Icons.schedule_rounded, size: 13, color: AfcColors.faint), const SizedBox(width: 4), Text(l.f('read_min', a: {'n': '${h.readMinutes}'}), style: const TextStyle(color: AfcColors.faint, fontSize: 11))]),
            const SizedBox(height: 8),
            Text(h.title, style: const TextStyle(color: AfcColors.text, fontSize: 18, fontWeight: FontWeight.w900, height: 1.2)),
            const SizedBox(height: 10),
            Text(h.body, style: const TextStyle(color: AfcColors.muted, fontSize: 13, height: 1.55)),
            if (h.linkUrl != null) ...[const SizedBox(height: 14), OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse(h.linkUrl!), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 16), label: Text(l.f('open_link')), style: OutlinedButton.styleFrom(foregroundColor: AfcColors.green, side: const BorderSide(color: AfcColors.green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))],
            if (isAdmin) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final ok = await ref.read(fanZoneProvider.notifier).adminDeleteHighlight(h.id);
                  if (context.mounted && ok) fanSnack(context, l.f('post_deleted'));
                },
                icon: const Icon(Icons.delete_outline_rounded, color: AfcColors.red, size: 18),
                label: Text(l.f('delete'), style: const TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    return AfcGlass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FanHeader(title: l.f('highlights_title'), icon: Icons.local_fire_department_rounded, color: AfcColors.orange, trailing: isAdmin ? IconButton(onPressed: onAdd, tooltip: l.f('admin_create'), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green, size: 26)) : null),
          const SizedBox(height: 12),
          if (highlights.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(l.f('highlights_empty'), textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11.5)))
          else
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: highlights.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final h = highlights[i];
                  return GestureDetector(
                    onTap: () => _open(context, ref, h),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 178,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            h.imageUrl != null ? CachedNetworkImage(imageUrl: h.imageUrl!, fit: BoxFit.cover, filterQuality: FilterQuality.high, errorWidget: (_, __, ___) => Container(color: AfcColors.green)) : Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [AfcColors.greenDeep, AfcColors.green]))),
                            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.25, 1], colors: [AfcColors.greenDeep.withOpacity(0), AfcColors.greenDeep.withOpacity(0.88)]))),
                            if (h.tag != null) PositionedDirectional(top: 8, start: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(8)), child: Text(h.tag!, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 8, fontWeight: FontWeight.w900)))),
                            PositionedDirectional(start: 10, end: 10, bottom: 8, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, height: 1.15)), const SizedBox(height: 3), Row(children: [const Icon(Icons.schedule_rounded, color: Colors.white70, size: 11), const SizedBox(width: 3), Text(l.f('read_min', a: {'n': '${h.readMinutes}'}), style: const TextStyle(color: Colors.white70, fontSize: 10))])])),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
