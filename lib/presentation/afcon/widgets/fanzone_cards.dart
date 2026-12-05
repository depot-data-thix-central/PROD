// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/fanzone_cards.dart
// 🧩 Cartes Fan Zone v2 : sondage · pronostic · défi (photo) · événement ·
//    espace · « À ne pas manquer » (carrousel) · bande « En direct »
//    Animations : barres de vote, compteurs, pulsation, parallaxe, auto-défilement
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/fanzone_models.dart';
import '../providers/fanzone_provider.dart';
import 'afcon_ui_kit.dart';
import 'fanzone_media_picker.dart';
import 'fanzone_strings.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 Textes locaux (FR / EN — repli EN)
// ═══════════════════════════════════════════════════════════════════════════

const _kT = <String, Map<String, String>>{
  'fr': {
    'live_now': 'En direct', 'top_fans': 'Top supporters', 'your_story': 'Ta story', 'add_photo': 'Ajouter une photo',
    'change_photo': 'Changer', 'part_title': 'Rejoindre le défi', 'part_hint': 'Ajoutez une photo pour illustrer votre participation (optionnel).',
    'part_photo': 'Participer avec une photo', 'part_confirm': 'Valider ma participation', 'see_all': 'Tout voir',
    'members': 'membres', 'posts': 'posts', 'challenges': 'défis', 'predictions': 'pronos', 'votes': 'votes', 'vote_now': 'Voter',
    'text': 'Texte', 'feed_title': 'Fil de la communauté', 'quick_photos': 'Photos', 'quick_videos': 'Vidéos',
    'quick_challenges': 'Défis', 'quick_events': 'Événements', 'tag_poll': 'SONDAGE', 'tag_pred': 'PRONO', 'tag_chal': 'DÉFI',
    'tag_event': 'ÉVÉNEMENT', 'rank': 'Rang', 'tap_to_close': 'Touchez pour fermer', 'photo_optional': 'Photo (optionnel)',
    'participants': 'participants', 'all_zones': 'Tous', 'quick_fill': 'Raccourcis', 'remove': 'Retirer',
  },
  'en': {
    'live_now': 'Live now', 'top_fans': 'Top supporters', 'your_story': 'Your story', 'add_photo': 'Add a photo',
    'change_photo': 'Change', 'part_title': 'Join the challenge', 'part_hint': 'Add a photo to illustrate your entry (optional).',
    'part_photo': 'Join with a photo', 'part_confirm': 'Confirm my entry', 'see_all': 'See all',
    'members': 'members', 'posts': 'posts', 'challenges': 'challenges', 'predictions': 'picks', 'votes': 'votes', 'vote_now': 'Vote',
    'text': 'Text', 'feed_title': 'Community feed', 'quick_photos': 'Photos', 'quick_videos': 'Videos',
    'quick_challenges': 'Challenges', 'quick_events': 'Events', 'tag_poll': 'POLL', 'tag_pred': 'PICK', 'tag_chal': 'CHALLENGE',
    'tag_event': 'EVENT', 'rank': 'Rank', 'tap_to_close': 'Tap to close', 'photo_optional': 'Photo (optional)',
    'participants': 'participants', 'all_zones': 'All', 'quick_fill': 'Shortcuts', 'remove': 'Remove',
  },
};

String fanT(AfcLang l, String k) => _kT[l.code]?[k] ?? _kT['en']![k] ?? k;

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 Helpers
// ═══════════════════════════════════════════════════════════════════════════

String fanRemaining(DateTime end) {
  final d = end.difference(DateTime.now());
  if (d.isNegative) return '—';
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
  return '${d.inMinutes}m';
}

String fanCountShort(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

/// Image d'un objet (sondage / pronostic…) si le modèle l'expose — sinon null.
String? fanImageOf(Object o) {
  try {
    final v = (o as dynamic).imageUrl;
    return (v is String && v.isNotEmpty) ? v : null;
  } catch (_) {
    return null;
  }
}

DateTime? fanEndsOf(Object o) {
  try {
    final v = (o as dynamic).endsAt;
    return v is DateTime ? v : null;
  } catch (_) {
    return null;
  }
}

Widget fanNetImage(String url, {BoxFit fit = BoxFit.cover, IconData icon = Icons.image_rounded}) => CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      filterQuality: FilterQuality.medium,
      placeholder: (_, __) => Container(color: AfcColors.line),
      errorWidget: (_, __, ___) => Container(color: AfcColors.green.withOpacity(0.10), child: Icon(icon, color: AfcColors.faint, size: 28)),
    );

// ═══════════════════════════════════════════════════════════════════════════
// ✨ Petits composants animés
// ═══════════════════════════════════════════════════════════════════════════

/// Point qui pulse (indicateur « live »)
class FanPulse extends StatefulWidget {
  final Color color;
  final double size;
  const FanPulse({super.key, this.color = AfcColors.red, this.size = 7});
  @override
  State<FanPulse> createState() => _FanPulseState();
}

class _FanPulseState extends State<FanPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.4,
      height: s * 2.4,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(alignment: Alignment.center, children: [
          Container(width: s * (1 + _c.value * 1.4), height: s * (1 + _c.value * 1.4), decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity((1 - _c.value) * 0.45))),
          Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color)),
        ]),
      ),
    );
  }
}

/// Nombre animé (0 → valeur)
class FanCount extends StatelessWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  const FanCount({super.key, required this.value, required this.style, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.round()}$suffix', style: style),
    );
  }
}

/// Pastille de temps restant (rouge si < 6 h)
class FanTimePill extends StatelessWidget {
  final DateTime end;
  final bool onImage;
  const FanTimePill({super.key, required this.end, this.onImage = false});

  @override
  Widget build(BuildContext context) {
    final left = end.difference(DateTime.now());
    final urgent = !left.isNegative && left.inHours < 6;
    final c = urgent ? AfcColors.red : AfcColors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: onImage ? Colors.white.withOpacity(0.92) : c.withOpacity(0.12), borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (urgent) const FanPulse(size: 4) else Icon(Icons.schedule_rounded, size: 11, color: c),
        const SizedBox(width: 3),
        Text(fanRemaining(end), style: TextStyle(color: c, fontSize: 9.5, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class FanTag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const FanTag({super.key, required this.text, required this.color, this.filled = true});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: filled ? color : color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(color: filled ? Colors.white : color, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.4)),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 En-tête & état vide (compacts)
// ═══════════════════════════════════════════════════════════════════════════

class FanHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final Widget? trailing;
  const FanHeader({super.key, required this.title, required this.icon, this.color = AfcColors.green, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withOpacity(0.18), color.withOpacity(0.34)]), borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, color: color, size: 15),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13.5, fontWeight: FontWeight.w900)),
          if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.faint, fontSize: 9.5)),
        ]),
      ),
      if (trailing != null) trailing!,
    ]);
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
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle), child: Icon(icon, color: color, size: 26)),
        ),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 12.5, fontWeight: FontWeight.w800)),
        if (sub.isNotEmpty) ...[const SizedBox(height: 3), Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 10.5, height: 1.4))],
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗳️ Option de vote (barre qui se remplit)
// ═══════════════════════════════════════════════════════════════════════════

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
    final accent = selected ? AfcColors.green : AfcColors.faint;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onTap();
                }
              : null,
          child: Container(
            constraints: BoxConstraints(minHeight: compact ? 32 : 40),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? AfcColors.green : AfcColors.line, width: selected ? 1.6 : 1)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Stack(children: [
                if (showBars)
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: pct / 100),
                      duration: const Duration(milliseconds: 750),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(widthFactor: v.clamp(0.0, 1.0), child: Container(color: accent.withOpacity(selected ? 0.18 : 0.10))),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: compact ? 6 : 9),
                  child: Row(children: [
                    if (option.flag != null && !compact) ...[Text(option.flag!, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6)],
                    Expanded(child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: compact ? 10.5 : 12, fontWeight: selected ? FontWeight.w800 : FontWeight.w600))),
                    if (selected) const Padding(padding: EdgeInsetsDirectional.only(end: 4), child: Icon(Icons.check_circle_rounded, size: 14, color: AfcColors.green)),
                    if (showBars) Text('${pct.toStringAsFixed(0)}%', style: TextStyle(color: AfcColors.green, fontSize: compact ? 10 : 11, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ]),
            ),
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

/// Bandeau photo optionnel en haut d'une carte (sondage / pronostic…)
Widget _coverBanner(String url, {double ratio = 16 / 7, Widget? top, Widget? bottom}) {
  return ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
    child: AspectRatio(
      aspectRatio: ratio,
      child: Stack(fit: StackFit.expand, children: [
        fanNetImage(url),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.4, 1], colors: [Colors.transparent, AfcColors.greenDeep.withOpacity(0.7)]))),
        if (top != null) PositionedDirectional(top: 8, start: 8, end: 8, child: top),
        if (bottom != null) PositionedDirectional(bottom: 8, start: 10, end: 10, child: bottom),
      ]),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 SONDAGE
// ═══════════════════════════════════════════════════════════════════════════

class FanPollCard extends ConsumerWidget {
  final FanPoll poll;
  final bool compact;
  const FanPollCard({super.key, required this.poll, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final total = poll.computedTotal;
    final img = compact ? null : fanImageOf(poll);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 8 : 10),
      child: AfcGlass(
        radius: 18,
        padding: EdgeInsets.zero,
        tint: const Color(0xCCF0FBF5),
        border: AfcColors.green.withOpacity(0.30),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (img != null)
            _coverBanner(img, top: Row(children: [FanTag(text: fanT(l, 'tag_poll'), color: AfcColors.green), const Spacer(), if (poll.endsAt != null) FanTimePill(end: poll.endsAt!, onImage: true)])),
          Padding(
            padding: EdgeInsets.all(compact ? 8 : 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (img == null)
                Row(children: [
                  const Icon(Icons.how_to_vote_rounded, color: AfcColors.green, size: 15),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.f('express_poll_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.green, fontSize: 10.5, fontWeight: FontWeight.w900))),
                  if (poll.endsAt != null && !compact) FanTimePill(end: poll.endsAt!),
                ]),
              if (img == null) const SizedBox(height: 6),
              Text(poll.question, maxLines: compact ? 3 : 4, overflow: TextOverflow.ellipsis, style: TextStyle(color: AfcColors.text, fontSize: compact ? 11 : 13, fontWeight: FontWeight.w800, height: 1.25)),
              const SizedBox(height: 8),
              for (final o in poll.options)
                FanOptionRow(
                  option: o,
                  total: total,
                  compact: compact,
                  selected: poll.votedOptionId == o.id,
                  enabled: poll.isOpen && !poll.hasVoted,
                  onTap: () async => _voted(context, await ref.read(fanZoneProvider.notifier).votePoll(poll.id, o.id), l, ref),
                ),
              Text(l.f('total_votes', a: {'n': '$total'}), style: const TextStyle(color: AfcColors.faint, fontSize: 9.5)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 PRONOSTIC
// ═══════════════════════════════════════════════════════════════════════════

class FanPredictionCard extends ConsumerWidget {
  final FanPrediction pred;
  const FanPredictionCard({super.key, required this.pred});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final total = pred.computedTotal;
    final img = fanImageOf(pred);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: 18,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (img != null) _coverBanner(img, ratio: 16 / 6, top: Row(children: [FanTag(text: fanT(l, 'tag_pred'), color: AfcColors.red), const Spacer(), if (pred.endsAt != null) FanTimePill(end: pred.endsAt!, onImage: true)])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AfcColors.red.withOpacity(0.10), AfcColors.yellow.withOpacity(0.14)]),
              borderRadius: img == null ? const BorderRadius.vertical(top: Radius.circular(17)) : BorderRadius.zero,
              border: const Border(bottom: BorderSide(color: AfcColors.line)),
            ),
            child: Row(children: [
              Text(pred.homeFlag, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Expanded(child: Text(pred.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.text, fontSize: 12.5, fontWeight: FontWeight.w900))),
              const SizedBox(width: 8),
              Text(pred.awayFlag, style: const TextStyle(fontSize: 24)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final o in pred.options)
                FanOptionRow(
                  option: o,
                  total: total,
                  selected: pred.votedOptionId == o.id,
                  enabled: pred.isOpen && !pred.hasVoted,
                  onTap: () async => _voted(context, await ref.read(fanZoneProvider.notifier).votePrediction(pred.id, o.id), l, ref),
                ),
              const SizedBox(height: 2),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(l.f('total_votes', a: {'n': '$total'}), style: const TextStyle(color: AfcColors.faint, fontSize: 9.5)),
                if (pred.endsAt != null && img == null) FanTimePill(end: pred.endsAt!),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎉 DÉFI — participation avec photo
// ═══════════════════════════════════════════════════════════════════════════

/// Participation : avec photo si le provider l'accepte (`photoUrl`), sinon simple.
Future<bool> _participateWith(WidgetRef ref, FanChallenge c, String? photoUrl) async {
  final n = ref.read(fanZoneProvider.notifier);
  if (photoUrl != null) {
    try {
      return (await (n as dynamic).participateChallenge(c.id, photoUrl: photoUrl)) as bool;
    } on NoSuchMethodError {
      debugPrint('[FanZone] participateChallenge sans photoUrl : participation simple');
    }
  }
  return n.participateChallenge(c.id);
}

void fanOpenParticipate(BuildContext context, FanChallenge c) {
  HapticFeedback.selectionClick();
  showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _ParticipateSheet(challenge: c));
}

class _ParticipateSheet extends ConsumerStatefulWidget {
  final FanChallenge challenge;
  const _ParticipateSheet({required this.challenge});
  @override
  ConsumerState<_ParticipateSheet> createState() => _ParticipateSheetState();
}

class _ParticipateSheetState extends ConsumerState<_ParticipateSheet> {
  String? _photo;
  bool _busy = false;

  Future<void> _pick() async {
    final m = await FanZoneMediaPicker.pick(context, video: false);
    if (m != null && mounted) setState(() => _photo = m.url);
  }

  Future<void> _confirm() async {
    final l = AfcLang.of(context);
    setState(() => _busy = true);
    final ok = await _participateWith(ref, widget.challenge, _photo);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.heavyImpact();
      fanSnack(context, l.f('part_success'));
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
      fanSnack(context, ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final c = widget.challenge;
    return Directionality(
      textDirection: l.dir,
      child: AfcSheetShell(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 14 + MediaQuery.of(context).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const AfcSheetHandle(),
              Row(children: [
                Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AfcColors.lime.withOpacity(0.2), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.celebration_rounded, color: AfcColors.green, size: 17)),
                const SizedBox(width: 9),
                Expanded(child: Text(fanT(l, 'part_title'), style: const TextStyle(color: AfcColors.text, fontSize: 14.5, fontWeight: FontWeight.w900))),
              ]),
              const SizedBox(height: 4),
              Text(c.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.green, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(fanT(l, 'part_hint'), style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.4)),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _photo == null
                    ? InkWell(
                        key: const ValueKey('empty'),
                        onTap: _pick,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 120,
                          decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: AfcColors.green.withOpacity(0.35), width: 1.4)),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.add_a_photo_rounded, color: AfcColors.green, size: 28),
                            const SizedBox(height: 6),
                            Text(fanT(l, 'add_photo'), style: const TextStyle(color: AfcColors.green, fontSize: 12, fontWeight: FontWeight.w800)),
                            Text(fanT(l, 'photo_optional'), style: const TextStyle(color: AfcColors.faint, fontSize: 10)),
                          ]),
                        ),
                      )
                    : Stack(key: const ValueKey('photo'), children: [
                        ClipRRect(borderRadius: BorderRadius.circular(16), child: AspectRatio(aspectRatio: 16 / 9, child: fanNetImage(_photo!))),
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: Row(children: [
                            _MiniBtn(icon: Icons.swap_horiz_rounded, onTap: _pick),
                            const SizedBox(width: 6),
                            _MiniBtn(icon: Icons.close_rounded, color: AfcColors.red, onTap: () => setState(() => _photo = null)),
                          ]),
                        ),
                      ]),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _confirm,
                  style: FilledButton.styleFrom(backgroundColor: AfcColors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check_rounded, size: 18),
                  label: Text(fanT(l, 'part_confirm'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _MiniBtn({required this.icon, required this.onTap, this.color = AfcColors.green});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), shape: BoxShape.circle), child: Icon(icon, size: 16, color: color)),
      );
}

class FanChallengeCard extends ConsumerWidget {
  final FanChallenge challenge;
  const FanChallengeCard({super.key, required this.challenge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final c = challenge;
    final ends = fanEndsOf(c);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: 18,
        padding: EdgeInsets.zero,
        border: AfcColors.lime.withOpacity(0.5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
            child: AspectRatio(
              aspectRatio: 16 / 8,
              child: Stack(fit: StackFit.expand, children: [
                if (c.imageUrl != null) fanNetImage(c.imageUrl!, icon: Icons.celebration_rounded) else Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.green, AfcColors.lime]))),
                DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.35, 1], colors: [Colors.transparent, AfcColors.greenDeep.withOpacity(0.82)]))),
                PositionedDirectional(top: 8, start: 8, child: FanTag(text: fanT(l, 'tag_chal'), color: AfcColors.green)),
                if (ends != null) PositionedDirectional(top: 8, end: 8, child: FanTimePill(end: ends, onImage: true)),
                if (c.prize != null)
                  PositionedDirectional(
                    top: 34,
                    end: 8,
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: AfcColors.yellow, borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.card_giftcard_rounded, size: 11, color: AfcColors.greenDeep), const SizedBox(width: 3), ConstrainedBox(constraints: const BoxConstraints(maxWidth: 110), child: Text(c.prize!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.greenDeep, fontSize: 9, fontWeight: FontWeight.w900)))])),
                  ),
                PositionedDirectional(start: 12, end: 12, bottom: 8, child: Text(c.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, height: 1.15))),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (c.description.isNotEmpty) Text(c.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.4)),
              for (final r in c.rules.take(2))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(margin: const EdgeInsets.only(top: 5), width: 5, height: 5, decoration: const BoxDecoration(color: AfcColors.lime, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Expanded(child: Text(r, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, height: 1.3))),
                  ]),
                ),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.groups_rounded, size: 14, color: AfcColors.faint),
                const SizedBox(width: 5),
                FanCount(value: c.participationCount, style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(width: 4),
                Text(fanT(l, 'participants'), style: const TextStyle(color: AfcColors.faint, fontSize: 10)),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: FilledButton.icon(
                    key: ValueKey(c.participatedByMe),
                    onPressed: c.participatedByMe || !c.isOpen ? null : () => fanOpenParticipate(context, c),
                    style: FilledButton.styleFrom(backgroundColor: c.participatedByMe ? AfcColors.faint : AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                    icon: Icon(c.participatedByMe ? Icons.check_rounded : Icons.add_a_photo_rounded, size: 15),
                    label: Text(c.participatedByMe ? l.f('participated') : l.f('participate'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 ÉVÉNEMENT
// ═══════════════════════════════════════════════════════════════════════════

class FanEventCard extends ConsumerWidget {
  final FanEvent event;
  const FanEventCard({super.key, required this.event});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AfcLang.of(context);
    final e = event;
    final spots = e.capacity != null ? (e.capacity! - e.registeredCount).clamp(0, 999999).toInt() : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AfcGlass(
        radius: 18,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(fit: StackFit.expand, children: [
                if (e.coverUrl != null) fanNetImage(e.coverUrl!, icon: Icons.event_rounded) else Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AfcColors.greenDeep, AfcColors.green]))),
                DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.4, 1], colors: [Colors.transparent, AfcColors.greenDeep.withOpacity(0.75)]))),
                PositionedDirectional(
                  top: 8,
                  start: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.94), borderRadius: BorderRadius.circular(11)),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${e.startsAt.day}', style: const TextStyle(color: AfcColors.greenDeep, fontSize: 17, fontWeight: FontWeight.w900, height: 1)),
                      Text(l.date('MMM', e.startsAt).toUpperCase(), style: const TextStyle(color: AfcColors.green, fontSize: 8, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ),
                if (e.tag != null) PositionedDirectional(top: 8, end: 8, child: FanTag(text: e.tag!.toUpperCase(), color: AfcColors.cyan)),
                PositionedDirectional(start: 12, end: 12, bottom: 8, child: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900, height: 1.15))),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.place_rounded, size: 13, color: AfcColors.faint),
                const SizedBox(width: 4),
                Expanded(child: Text(e.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 11))),
                const Icon(Icons.schedule_rounded, size: 13, color: AfcColors.faint),
                const SizedBox(width: 4),
                Text(l.date('HH:mm', e.startsAt), style: const TextStyle(color: AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
              if (e.description.isNotEmpty) ...[const SizedBox(height: 6), Text(e.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.muted, fontSize: 11.5, height: 1.4))],
              if (e.capacity != null && e.capacity! > 0) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.fillRatio.clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: AfcColors.line, valueColor: AlwaysStoppedAnimation(e.isFull ? AfcColors.red : AfcColors.green))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${e.registeredCount}/${e.capacity}', style: const TextStyle(color: AfcColors.muted, fontSize: 10, fontWeight: FontWeight.w800)),
                ]),
              ],
              const SizedBox(height: 8),
              Row(children: [
                if (spots != null) Expanded(child: Text(e.isFull ? l.f('full') : l.f('spots_left', a: {'n': '$spots'}), style: TextStyle(color: e.isFull ? AfcColors.red : AfcColors.green, fontSize: 11, fontWeight: FontWeight.w800))) else const Spacer(),
                FilledButton.icon(
                  onPressed: e.isFull && !e.registeredByMe
                      ? null
                      : () async {
                          HapticFeedback.selectionClick();
                          final ok = await ref.read(fanZoneProvider.notifier).registerEvent(e.id);
                          if (!context.mounted) return;
                          fanSnack(context, ok ? l.f('reg_success') : (ref.read(fanZoneProvider).errorMessage ?? l.f('error_generic')), error: !ok);
                        },
                  style: FilledButton.styleFrom(backgroundColor: e.registeredByMe ? AfcColors.faint : AfcColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  icon: Icon(e.registeredByMe ? Icons.check_rounded : Icons.person_add_alt_1_rounded, size: 15),
                  label: Text(e.registeredByMe ? l.f('registered') : l.f('register'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 TUILE D'ESPACE
// ═══════════════════════════════════════════════════════════════════════════

class FanZoneTile extends StatelessWidget {
  final FanZoneCountry zone;
  final bool admin;
  final VoidCallback onTap;
  const FanZoneTile({super.key, required this.zone, required this.onTap, this.admin = false});

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AfcGlass(
        radius: 18,
        padding: EdgeInsets.zero,
        border: zone.joinedByMe ? AfcColors.green.withOpacity(0.6) : AfcColors.glassBorder,
        child: Stack(children: [
          if (zone.coverUrl != null) Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(17), child: Opacity(opacity: 0.30, child: CachedNetworkImage(imageUrl: zone.coverUrl!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox.shrink())))),
          Padding(
            padding: const EdgeInsets.all(11),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Text(zone.flag, style: const TextStyle(fontSize: 28)),
                const Spacer(),
                if (zone.joinedByMe) const Icon(Icons.check_circle_rounded, color: AfcColors.green, size: 17),
                if (admin && !zone.qualified) FanTag(text: l.f('zone_closed'), color: AfcColors.orange, filled: false),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(zone.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 13.5, fontWeight: FontWeight.w900)),
                Text(zone.isCountry ? l.f('zone_kind_country') : l.f('zone_kind_community'), style: const TextStyle(color: AfcColors.green, fontSize: 9, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.people_rounded, size: 12, color: AfcColors.faint),
                  const SizedBox(width: 3),
                  Text(fanCountShort(zone.memberCount), style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                  const Icon(Icons.article_rounded, size: 12, color: AfcColors.faint),
                  const SizedBox(width: 3),
                  Text(fanCountShort(zone.postCount), style: const TextStyle(color: AfcColors.muted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔥 « À NE PAS MANQUER » — carrousel avec zoom sur la carte centrale
// ═══════════════════════════════════════════════════════════════════════════

class FanHighlightsSection extends ConsumerStatefulWidget {
  final List<FanHighlight> highlights;
  final bool isAdmin;
  final VoidCallback onAdd;
  const FanHighlightsSection({super.key, required this.highlights, required this.isAdmin, required this.onAdd});

  @override
  ConsumerState<FanHighlightsSection> createState() => _FanHighlightsSectionState();
}

class _FanHighlightsSectionState extends ConsumerState<FanHighlightsSection> {
  final _pc = PageController(viewportFraction: 0.80);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _open(FanHighlight h) {
    final l = AfcLang.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: l.dir,
        child: AfcSheetShell(
          heightFactor: 0.82,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            const AfcSheetHandle(),
            if (h.imageUrl != null) ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 16 / 9, child: fanNetImage(h.imageUrl!))),
            const SizedBox(height: 12),
            Row(children: [
              if (h.tag != null) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: FanTag(text: h.tag!, color: AfcColors.yellow)),
              const Icon(Icons.schedule_rounded, size: 13, color: AfcColors.faint),
              const SizedBox(width: 4),
              Text(l.f('read_min', a: {'n': '${h.readMinutes}'}), style: const TextStyle(color: AfcColors.faint, fontSize: 11)),
            ]),
            const SizedBox(height: 8),
            Text(h.title, style: const TextStyle(color: AfcColors.text, fontSize: 18, fontWeight: FontWeight.w900, height: 1.2)),
            const SizedBox(height: 10),
            Text(h.body, style: const TextStyle(color: AfcColors.muted, fontSize: 13, height: 1.55)),
            if (h.linkUrl != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse(h.linkUrl!), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(l.f('open_link')),
                style: OutlinedButton.styleFrom(foregroundColor: AfcColors.green, side: const BorderSide(color: AfcColors.green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              ),
            ],
            if (widget.isAdmin) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final ok = await ref.read(fanZoneProvider.notifier).adminDeleteHighlight(h.id);
                  if (mounted && ok) fanSnack(context, l.f('post_deleted'));
                },
                icon: const Icon(Icons.delete_outline_rounded, color: AfcColors.red, size: 18),
                label: Text(l.f('delete'), style: const TextStyle(color: AfcColors.red, fontWeight: FontWeight.w800)),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final items = widget.highlights;
    if (items.isEmpty && !widget.isAdmin) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FanHeader(
        title: l.f('highlights_title'),
        icon: Icons.local_fire_department_rounded,
        color: AfcColors.orange,
        trailing: widget.isAdmin ? IconButton(visualDensity: VisualDensity.compact, onPressed: widget.onAdd, tooltip: l.f('admin_create'), icon: const Icon(Icons.add_circle_rounded, color: AfcColors.green, size: 24)) : null,
      ),
      const SizedBox(height: 8),
      if (items.isEmpty)
        Text(l.f('highlights_empty'), textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.faint, fontSize: 11))
      else
        SizedBox(
          height: 148,
          child: PageView.builder(
            controller: _pc,
            padEnds: false,
            clipBehavior: Clip.none,
            itemCount: items.length,
            itemBuilder: (_, i) {
              final h = items[i];
              return AnimatedBuilder(
                animation: _pc,
                builder: (_, child) {
                  var s = 1.0;
                  if (_pc.hasClients && _pc.position.haveDimensions) s = (1 - ((_pc.page ?? 0) - i).abs() * 0.08).clamp(0.92, 1.0);
                  return Transform.scale(scale: s, alignment: Alignment.centerLeft, child: child);
                },
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: GestureDetector(
                    onTap: () => _open(h),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(fit: StackFit.expand, children: [
                        if (h.imageUrl != null) fanNetImage(h.imageUrl!) else Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [AfcColors.greenDeep, AfcColors.green]))),
                        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.25, 1], colors: [AfcColors.greenDeep.withOpacity(0), AfcColors.greenDeep.withOpacity(0.9)]))),
                        if (h.tag != null) PositionedDirectional(top: 9, start: 9, child: FanTag(text: h.tag!, color: AfcColors.yellow)),
                        PositionedDirectional(
                          start: 12,
                          end: 12,
                          bottom: 10,
                          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(h.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, height: 1.15)),
                            const SizedBox(height: 3),
                            Row(children: [const Icon(Icons.schedule_rounded, color: Colors.white70, size: 11), const SizedBox(width: 3), Text(l.f('read_min', a: {'n': '${h.readMinutes}'}), style: const TextStyle(color: Colors.white70, fontSize: 10))]),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚡ BANDE « EN DIRECT » — pronos, sondages, défis, événements à la une
// ═══════════════════════════════════════════════════════════════════════════

class _Live {
  final IconData icon;
  final Color color;
  final String tag, title;
  final String? meta, image;
  final int tab;
  const _Live(this.icon, this.color, this.tag, this.title, this.meta, this.image, this.tab);
}

class FanLiveStrip extends StatefulWidget {
  final FanZoneState state;
  final ValueChanged<int> onTab;
  const FanLiveStrip({super.key, required this.state, required this.onTab});

  /// Vrai s'il y a au moins une carte à afficher (évite un espace vide).
  static bool hasAny(FanZoneState s) => s.openPredictions.isNotEmpty || s.polls.any((p) => p.isOpen) || s.openChallenges.isNotEmpty || s.upcomingEvents.isNotEmpty;

  @override
  State<FanLiveStrip> createState() => _FanLiveStripState();
}

class _FanLiveStripState extends State<FanLiveStrip> {
  final _pc = PageController(viewportFraction: 0.86);
  Timer? _t;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pc.hasClients) return;
      final n = _count();
      if (n < 2) return;
      _i = (_i + 1) % n;
      _pc.animateToPage(_i, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  int _count() => _build(null).length;

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  List<_Live> _build(AfcLang? l) {
    final s = widget.state;
    String ends(DateTime? d) => (d == null || l == null) ? '' : l.f('ends_in', a: {'t': fanRemaining(d)});
    String tag(String k) => l == null ? '' : fanT(l, k);
    return [
      for (final p in s.openPredictions.take(2)) _Live(Icons.emoji_events_rounded, AfcColors.red, tag('tag_pred'), p.title, ends(p.endsAt), fanImageOf(p), 2),
      for (final p in s.polls.where((p) => p.isOpen).take(2)) _Live(Icons.how_to_vote_rounded, AfcColors.orange, tag('tag_poll'), p.question, ends(p.endsAt), fanImageOf(p), 3),
      for (final c in s.openChallenges.take(2)) _Live(Icons.celebration_rounded, AfcColors.green, tag('tag_chal'), c.title, ends(fanEndsOf(c)), c.imageUrl, 3),
      for (final e in s.upcomingEvents.take(1)) _Live(Icons.event_rounded, AfcColors.greenDeep, tag('tag_event'), e.title, e.location, e.coverUrl, 4),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AfcLang.of(context);
    final items = _build(l);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const FanPulse(size: 6),
        const SizedBox(width: 4),
        Text(fanT(l, 'live_now').toUpperCase(), style: const TextStyle(color: AfcColors.red, fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
      ]),
      const SizedBox(height: 4),
      SizedBox(
        height: 108,
        child: PageView.builder(
          controller: _pc,
          padEnds: false,
          clipBehavior: Clip.none,
          itemCount: items.length,
          onPageChanged: (i) => _i = i,
          itemBuilder: (_, i) {
            final it = items[i];
            return AnimatedBuilder(
              animation: _pc,
              builder: (_, child) {
                var sc = 1.0;
                if (_pc.hasClients && _pc.position.haveDimensions) sc = (1 - ((_pc.page ?? 0) - i).abs() * 0.07).clamp(0.93, 1.0);
                return Transform.scale(scale: sc, alignment: Alignment.centerLeft, child: child);
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onTab(it.tab);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(fit: StackFit.expand, children: [
                      if (it.image != null) fanNetImage(it.image!) else Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [it.color, AfcColors.greenDeep]))),
                      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AfcColors.greenDeep.withOpacity(0.15), AfcColors.greenDeep.withOpacity(0.88)]))),
                      Padding(
                        padding: const EdgeInsets.all(11),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), borderRadius: BorderRadius.circular(8)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(it.icon, size: 11, color: it.color), const SizedBox(width: 4), Text(it.tag, style: TextStyle(color: it.color, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.4))]),
                            ),
                            const Spacer(),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                          ]),
                          const Spacer(),
                          Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900, height: 1.2)),
                          if (it.meta != null && it.meta!.isNotEmpty) Text(it.meta!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 10, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
