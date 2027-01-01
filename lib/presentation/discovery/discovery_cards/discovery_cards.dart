// lib/presentation/discovery/discovery_cards/discovery_cards.dart
// Bibliothèque premium : 3 archétypes (Person / Content / Question) déclinés
// sur les 16 kinds via accents dynamiques. Toutes actions = serveur réel.
// + 3 tuiles pleine largeur pour intégration dans le fil (DiscoveryInlineCard).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
// ✅ Import direct — feedPrefsProvider visible même si l'export manque.
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart' show feedPrefsProvider;
import '../discovery_models/discovery_item.dart';
import '../discovery_providers/discovery_providers.dart';
import '../discovery_widgets/discovery_tokens.dart';

String dscMoney(double v, String cur) {
  final sym = switch (cur.toUpperCase()) { 'USD' => '\$', 'EUR' => '€', 'CDF' => 'FC', _ => cur };
  return '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)} $sym';
}

String dscAvailability(String code) => switch (code) {
  'open_to_opportunities' => 'Ouvert aux opportunités',
  'recruiting' => 'Recrute',
  'offering_services' => 'Propose ses services',
  _ => '',
};

// ════════════════════════════════════════════════════════════════
// COQUILLE CARTE (light premium, coins 20, ombre discrète)
// ════════════════════════════════════════════════════════════════
class _CardShell extends StatelessWidget {
  final double width; final Widget child; final VoidCallback? onTap;
  const _CardShell({required this.width, required this.child, this.onTap});
  @override
  Widget build(BuildContext context) => DscPressable(
    onTap: onTap,
    child: Container(
      width: width,
      decoration: BoxDecoration(color: Dsc.card(context), borderRadius: BorderRadius.circular(Dsc.rCard),
        border: Border.all(color: Dsc.border(context)), boxShadow: Dsc.shadow(context)),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

// ════════════════════════════════════════════════════════════════
// COQUILLE TUILE PLEINE LARGEUR (pour DiscoveryInlineCard)
// ════════════════════════════════════════════════════════════════
class _TileShell extends StatelessWidget {
  final Widget child; final VoidCallback? onTap;
  const _TileShell({required this.child, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    child: DscPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Dsc.card(context), borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Dsc.border(context)), boxShadow: Dsc.shadow(context)),
        child: child,
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════
// ACTIONS CENTRALES (réelles, avec busy + confirmation serveur)
// ════════════════════════════════════════════════════════════════
Future<void> dscPrimaryAction(BuildContext context, WidgetRef ref, DiscoveryItem it, {VoidCallback? onDone}) async {
  final svc = ref.read(discoveryServiceProvider);
  svc.record(it.kind, it.saveKey, 'click');
  switch (it.kind) {
    case DiscoveryKind.people:
    case DiscoveryKind.newMember:
      if (it.connStatus == 'pendingSent') {
        final ok = await svc.cancelConnect(it);
        if (ok) { ref.invalidate(discoverySectionProvider); if (context.mounted) _toast(context, 'Demande annulée'); }
        return;
      }
      final ok = await svc.connect(it);
      if (ok) {
        svc.record(it.kind, it.saveKey, 'connect');
        ref.invalidate(discoverySectionProvider);
        if (context.mounted) _toast(context, 'Demande envoyée à ${it.title.split(' ').first}');
      } else if (context.mounted) { _toast(context, 'Envoi impossible. Réessayez.', error: true); }
      return;
    case DiscoveryKind.talent:
    case DiscoveryKind.investor:
      if (it.userId != null && context.mounted) context.push('/network/profile/${it.userId}');
      else { await dscShowDetail(context, it); }
      return;
    case DiscoveryKind.learning:
      if (it.ctaRoute != null && context.mounted) { context.push(it.ctaRoute!); return; }
      await dscShowActionSheet(context, it, type: 'enroll');
      return;
    case DiscoveryKind.project: await dscShowActionSheet(context, it, type: 'join'); return;
    case DiscoveryKind.mentor: await dscShowActionSheet(context, it, type: 'mentor_request'); return;
    case DiscoveryKind.partnership: await dscShowActionSheet(context, it, type: 'partner'); return;
    case DiscoveryKind.mission: await dscShowActionSheet(context, it, type: 'volunteer'); return;
    case DiscoveryKind.challenge: await dscShowActionSheet(context, it, type: 'challenge'); return;
    case DiscoveryKind.program:
    case DiscoveryKind.competition:
      if (!it.isExpired && it.externalUrl != null) {
        try { await launchUrl(Uri.parse(it.externalUrl!), mode: LaunchMode.externalApplication); svc.record(it.kind, it.saveKey, 'apply'); return; } catch (_) {}
      }
      await dscShowDetail(context, it);
      return;
    case DiscoveryKind.deal:
      if (it.isExpired) { if (context.mounted) _toast(context, 'Cette offre est terminée'); return; }
      if (it.externalUrl != null) {
        try { await launchUrl(Uri.parse(it.externalUrl!), mode: LaunchMode.externalApplication); return; } catch (_) {}
      }
      await dscShowActionSheet(context, it, type: 'claim');
      return;
    case DiscoveryKind.question: await dscShowAnswersSheet(context, it, compose: true); return;
    case DiscoveryKind.collection: await dscShowCollectionSheet(context, it); return;
    case DiscoveryKind.local: await dscShowDetail(context, it); return;
  }
}

void _toast(BuildContext c, String m, {bool error = false}) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating, backgroundColor: error ? Dsc.live : Dsc.forest,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), content: Text(m)));
}

// ════════════════════════════════════════════════════════════════
// Busy provider + helper
// ════════════════════════════════════════════════════════════════
final _dscBusyProvider = StateProvider.family<bool, String>((ref, key) => false);

Future<void> _runBusy(WidgetRef ref, DiscoveryItem it, Future<void> Function() f) async {
  final n = ref.read(_dscBusyProvider(it.saveKey).notifier);
  if (n.state) return;
  n.state = true;
  try { await f(); } finally { n.state = false; }
}

// ════════════════════════════════════════════════════════════════
// Menu contextuel : Masquer (réduit les recos) / Signaler (modération)
// size paramétrable : 38 (cartes) / 32 (tuiles)
// ════════════════════════════════════════════════════════════════
class _MoreBtn extends ConsumerWidget {
  final DiscoveryItem item;
  final double size;
  const _MoreBtn({required this.item, this.size = 38});
  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
    onTap: () => showModalBottomSheet(context: context, backgroundColor: Colors.transparent,
      builder: (_) => DscSheetShell(child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const DscHandle(),
        ListTile(dense: true, leading: const Icon(Icons.visibility_off_outlined, size: 19),
          title: const Text('Masquer cette suggestion', style: TextStyle(fontSize: 13)),
          onTap: () async {
            Navigator.pop(context);
            await ref.read(feedPrefsProvider.notifier).hide(item.saveKey);
            ref.read(discoveryServiceProvider).record(item.kind, item.saveKey, 'hide');
            ref.invalidate(discoverySectionProvider);
          }),
        ListTile(dense: true, leading: const Icon(Icons.flag_outlined, size: 19, color: Dsc.live),
          title: const Text('Signaler', style: TextStyle(fontSize: 13, color: Dsc.live)),
          onTap: () async {
            Navigator.pop(context);
            await ref.read(discoveryServiceProvider).report(item, 'user_report');
            if (context.mounted) _toast(context, 'Signalement envoyé. Merci.');
          }),
        const SizedBox(height: 8),
      ])))),
    child: Container(width: size, height: size,
      decoration: BoxDecoration(border: Border.all(color: Dsc.border(context)), borderRadius: BorderRadius.circular(Dsc.rBtn)),
      child: Icon(Icons.more_horiz_rounded, size: size * 0.45, color: Dsc.textSub(context))),
  );
}

// ════════════════════════════════════════════════════════════════
// CARTE PERSONNE (people / talent / mentor / newMember) — horizontale
// ════════════════════════════════════════════════════════════════
class DscPersonCard extends ConsumerWidget {
  final DiscoveryItem item;
  const DscPersonCard({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(_dscBusyProvider(item.saveKey));
    final pending = item.connStatus == 'pendingSent';
    final avail = item.availability == null ? '' : dscAvailability(item.availability!);
    return _CardShell(
      width: 196,
      onTap: () => dscShowDetail(context, item),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 54, height: 54, padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Dsc.sage, width: 2)),
              child: ClipOval(child: item.avatarUrl != null
                  ? CachedNetworkImage(imageUrl: item.avatarUrl!, fit: BoxFit.cover, memCacheWidth: 140,
                      errorWidget: (_, __, ___) => _avatarFb())
                  : _avatarFb()),
            ),
            const Spacer(),
            DscCatBadge(kind: item.kind),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Flexible(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Dsc.textMain(context)))),
            if (item.verified) const DscVerified(),
          ]),
          if (item.subtitle.isNotEmpty)
            Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Dsc.textSub(context))),
          const SizedBox(height: 6),
          Wrap(spacing: 4, runSpacing: 4, children: [
            if ((item.mutual ?? 0) > 0) DscChip(icon: Icons.people_outline_rounded, text: '${item.mutual} en commun', bg: Dsc.investBg, fg: Dsc.investFg),
            if (avail.isNotEmpty) DscChip(icon: Icons.bolt_rounded, text: avail),
            if (item.location != null) DscChip(icon: Icons.place_outlined, text: item.location!),
            ...item.tags.take(2).map((t) => DscChip(icon: Icons.star_outline_rounded, text: t)),
          ]),
          const Spacer(),
          SizedBox(width: double.infinity, child: DscBtn(
            label: pending ? 'En attente · Annuler' : item.ctaLabel,
            primary: !pending, busy: busy,
            icon: pending ? Icons.hourglass_top_rounded : Icons.person_add_alt_1_rounded,
            onTap: () => _runBusy(ref, item, () => dscPrimaryAction(context, ref, item)),
          )),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: DscBtn(label: 'Profil', primary: false, icon: Icons.arrow_forward_rounded,
              onTap: () { if (item.userId != null) context.push('/network/profile/${item.userId}'); })),
            const SizedBox(width: 6),
            _MoreBtn(item: item),
          ]),
        ]),
      ),
    );
  }
  Widget _avatarFb() => Container(color: Dsc.softGrey, child: const Icon(Icons.person_rounded, size: 24, color: Dsc.forest));
}

// ════════════════════════════════════════════════════════════════
// CARTE CONTENU (learning/project/program/competition/investor/
// partnership/mission/challenge/local/collection/deal)
// ════════════════════════════════════════════════════════════════
class DscContentCard extends ConsumerWidget {
  final DiscoveryItem item;
  const DscContentCard({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = Dsc.kindMeta(item.kind);
    final busy = ref.watch(_dscBusyProvider(item.saveKey));
    final participated = (ref.watch(discoveryParticipatedProvider).valueOrNull ?? const {}).contains(item.saveKey);
    final saved = (ref.watch(discoverySavedProvider).valueOrNull ?? const {}).contains(item.saveKey);
    return _CardShell(
      width: 238,
      onTap: () => dscShowDetail(context, item),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 104, width: double.infinity, child: Stack(fit: StackFit.expand, children: [
          if (item.imageUrl != null)
            CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 480,
              placeholder: (_, __) => Container(color: Dsc.softGrey),
              errorWidget: (_, __, ___) => Container(color: m.bg.withValues(alpha: 0.5), child: Icon(m.icon, size: 30, color: m.fg)))
          else
            Container(color: m.bg.withValues(alpha: Dsc.isDark(context) ? 0.18 : 0.6), child: Icon(m.icon, size: 32, color: m.fg)),
          Positioned(left: 8, top: 8, child: DscCatBadge(kind: item.kind)),
          Positioned(right: 8, top: 8, child: GestureDetector(
            onTap: () { HapticFeedback.selectionClick(); ref.read(discoverySavedProvider.notifier).toggle(item); },
            child: Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), shape: BoxShape.circle),
              child: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, size: 14, color: Dsc.forest)))),
          if (item.deadline != null) Positioned(left: 8, bottom: 8, child: DscDeadline(deadline: item.deadline)),
        ])),
        Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.25, color: Dsc.textMain(context))),
          if (item.subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(children: [
              Flexible(child: Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Dsc.textSub(context)))),
              if (item.verified) const DscVerified(),
            ]),
          ],
          const SizedBox(height: 7),
          Wrap(
            spacing: 4, runSpacing: 4,
            children: <Widget>[
              if (item.durationLabel != null) DscChip(icon: Icons.schedule_rounded, text: item.durationLabel!),
              if (item.level != null) DscChip(icon: Icons.signal_cellular_alt_rounded, text: item.level!),
              if (item.language != null) DscChip(icon: Icons.translate_rounded, text: item.language!.toUpperCase()),
              if (item.category != null && item.kind != DiscoveryKind.learning) DscChip(icon: Icons.category_outlined, text: item.category!),
              if (item.location != null) DscChip(icon: Icons.place_outlined, text: item.location!),
              if (item.certifying) DscChip(icon: Icons.workspace_premium_rounded, text: 'Certifiante', bg: Dsc.goldBg, fg: Dsc.goldFg),
              if (item.isFree == true) DscChip(icon: Icons.volunteer_activism_rounded, text: 'Gratuit', bg: Dsc.investBg, fg: Dsc.investFg)
              else if (item.price != null && item.price! > 0) DscChip(icon: Icons.payments_outlined, text: dscMoney(item.price!, item.currency), bg: Dsc.goldBg, fg: Dsc.goldFg),
              ...item.tags.take(2).map((t) => DscChip(icon: Icons.person_search_rounded, text: t)),
            ].take(3).toList(),
          ),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: DscBtn(
            label: participated ? 'Demande envoyée' : item.ctaLabel,
            busy: busy, done: participated,
            onTap: () => _runBusy(ref, item, () => dscPrimaryAction(context, ref, item)),
          )),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: DscBtn(label: item.secondaryLabel, primary: false,
            onTap: () => item.kind == DiscoveryKind.question ? dscShowAnswersSheet(context, item) : dscShowDetail(context, item))),
        ])),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// CARTE QUESTION (spécialisée Q&R — pas un 2e système de posts)
// ════════════════════════════════════════════════════════════════
class DscQuestionCard extends ConsumerWidget {
  final DiscoveryItem item;
  const DscQuestionCard({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unanswered = (item.answerCount ?? 0) == 0;
    return _CardShell(
      width: 250,
      onTap: () => dscShowAnswersSheet(context, item),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          DscCatBadge(kind: DiscoveryKind.question),
          const Spacer(),
          if (item.category != null) DscChip(icon: Icons.category_outlined, text: item.category!),
        ]),
        const SizedBox(height: 8),
        Text(item.title, maxLines: 3, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.3, color: Dsc.textMain(context))),
        const SizedBox(height: 6),
        DscChip(icon: unanswered ? Icons.help_outline_rounded : Icons.forum_rounded,
          text: unanswered ? 'Sans réponse' : '${item.answerCount} réponse(s)',
          bg: unanswered ? Dsc.eventBg : Dsc.investBg, fg: unanswered ? Dsc.eventFg : Dsc.investFg),
        const Spacer(),
        Row(children: [
          Expanded(child: DscBtn(label: 'Répondre', icon: Icons.edit_rounded, onTap: () => dscShowAnswersSheet(context, item, compose: true))),
          const SizedBox(width: 6),
          Expanded(child: DscBtn(label: 'Voir', primary: false, onTap: () => dscShowAnswersSheet(context, item))),
        ]),
      ])),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// ═══ TUILES PLEINE LARGEUR (pour DiscoveryInlineCard dans le fil) ═══
// ════════════════════════════════════════════════════════════════

// ─── Personne (people / talent / mentor / newMember) ───
class DscPersonTile extends ConsumerWidget {
  final DiscoveryItem item;
  const DscPersonTile({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(_dscBusyProvider(item.saveKey));
    final pending = item.connStatus == 'pendingSent';
    final avail = item.availability == null ? '' : dscAvailability(item.availability!);
    return _TileShell(
      onTap: () => dscShowDetail(context, item),
      child: Row(children: [
        Container(width: 50, height: 50, padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Dsc.sage, width: 2)),
          child: ClipOval(child: item.avatarUrl != null
            ? CachedNetworkImage(imageUrl: item.avatarUrl!, fit: BoxFit.cover, memCacheWidth: 120,
                errorWidget: (_, __, ___) => Container(color: Dsc.softGrey, child: const Icon(Icons.person_rounded, size: 22, color: Dsc.forest)))
            : Container(color: Dsc.softGrey, child: const Icon(Icons.person_rounded, size: 22, color: Dsc.forest)))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Flexible(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Dsc.textMain(context)))),
            if (item.verified) const DscVerified(),
          ]),
          if (item.subtitle.isNotEmpty)
            Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Dsc.textSub(context))),
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 3, children: [
            DscCatBadge(kind: item.kind),
            if ((item.mutual ?? 0) > 0) DscChip(icon: Icons.people_outline_rounded, text: '${item.mutual} en commun', bg: Dsc.investBg, fg: Dsc.investFg),
            if (avail.isNotEmpty) DscChip(icon: Icons.bolt_rounded, text: avail),
          ]),
        ])),
        const SizedBox(width: 8),
        Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => _runBusy(ref, item, () => dscPrimaryAction(context, ref, item)),
            child: Container(width: 46, height: 34,
              decoration: BoxDecoration(color: pending ? Dsc.chipBg(context) : Dsc.forest, borderRadius: BorderRadius.circular(12)),
              child: busy
                ? const Center(child: SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: Dsc.sage)))
                : Icon(pending ? Icons.hourglass_top_rounded : Icons.person_add_alt_1_rounded, size: 16, color: pending ? Dsc.textSub(context) : Colors.white)),
          ),
          const SizedBox(height: 6),
          _MoreBtn(item: item, size: 32),
        ]),
      ]),
    );
  }
}

// ─── Contenu (formation / projet / programme / concours / deal…) ───
class DscContentTile extends ConsumerWidget {
  final DiscoveryItem item;
  const DscContentTile({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = Dsc.kindMeta(item.kind);
    final busy = ref.watch(_dscBusyProvider(item.saveKey));
    final participated = (ref.watch(discoveryParticipatedProvider).valueOrNull ?? const {}).contains(item.saveKey);
    final saved = (ref.watch(discoverySavedProvider).valueOrNull ?? const {}).contains(item.saveKey);
    return _TileShell(
      onTap: () => dscShowDetail(context, item),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 84, height: 84,
          child: item.imageUrl != null
            ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 220,
                placeholder: (_, __) => Container(color: Dsc.softGrey),
                errorWidget: (_, __, ___) => Container(color: m.bg.withValues(alpha: 0.5), child: Icon(m.icon, size: 26, color: m.fg)))
            : Container(color: m.bg.withValues(alpha: Dsc.isDark(context) ? 0.18 : 0.6), child: Icon(m.icon, size: 26, color: m.fg)))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            DscCatBadge(kind: item.kind),
            const Spacer(),
            if (item.deadline != null) DscDeadline(deadline: item.deadline),
          ]),
          const SizedBox(height: 4),
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.25, color: Dsc.textMain(context))),
          if (item.subtitle.isNotEmpty)
            Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Dsc.textSub(context))),
          const SizedBox(height: 5),
          Wrap(spacing: 4, runSpacing: 3, children: <Widget>[
            if (item.isFree == true) DscChip(icon: Icons.volunteer_activism_rounded, text: 'Gratuit', bg: Dsc.investBg, fg: Dsc.investFg)
            else if (item.price != null && item.price! > 0) DscChip(icon: Icons.payments_outlined, text: dscMoney(item.price!, item.currency), bg: Dsc.goldBg, fg: Dsc.goldFg),
            if (item.durationLabel != null) DscChip(icon: Icons.schedule_rounded, text: item.durationLabel!),
            if (item.level != null) DscChip(icon: Icons.signal_cellular_alt_rounded, text: item.level!),
            if (item.location != null) DscChip(icon: Icons.place_outlined, text: item.location!),
            if (item.certifying) DscChip(icon: Icons.workspace_premium_rounded, text: 'Certifiante', bg: Dsc.goldBg, fg: Dsc.goldFg),
          ].take(2).toList()),
          const SizedBox(height: 8),
          Row(children: [
            DscBtn(height: 32, label: participated ? 'Envoyée' : item.ctaLabel, busy: busy, done: participated,
              onTap: () => _runBusy(ref, item, () => dscPrimaryAction(context, ref, item))),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () { HapticFeedback.selectionClick(); ref.read(discoverySavedProvider.notifier).toggle(item); },
              child: Container(width: 32, height: 32, decoration: BoxDecoration(border: Border.all(color: Dsc.border(context)), borderRadius: BorderRadius.circular(12)),
                child: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, size: 14, color: saved ? Dsc.forest : Dsc.textSub(context)))),
            const SizedBox(width: 6),
            _MoreBtn(item: item, size: 32),
          ]),
        ])),
      ]),
    );
  }
}

// ─── Question (Q&R) ───
class DscQuestionTile extends ConsumerWidget {
  final DiscoveryItem item;
  const DscQuestionTile({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unanswered = (item.answerCount ?? 0) == 0;
    return _TileShell(
      onTap: () => dscShowAnswersSheet(context, item),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: Dsc.learnBg.withValues(alpha: Dsc.isDark(context) ? 0.2 : 0.7), borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.help_outline_rounded, size: 20, color: Dsc.learnFg)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            DscCatBadge(kind: DiscoveryKind.question),
            const SizedBox(width: 4),
            DscChip(icon: unanswered ? Icons.help_outline_rounded : Icons.forum_rounded,
              text: unanswered ? 'Sans réponse' : '${item.answerCount} réponse(s)',
              bg: unanswered ? Dsc.eventBg : Dsc.investBg, fg: unanswered ? Dsc.eventFg : Dsc.investFg),
          ]),
          const SizedBox(height: 4),
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3, color: Dsc.textMain(context))),
        ])),
        const SizedBox(width: 8),
        DscBtn(height: 32, label: 'Répondre', icon: Icons.edit_rounded,
          onTap: () => dscShowAnswersSheet(context, item, compose: true)),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// SHEETS (glass overlays) — détail, action confirmée, Q&R, collection
// ════════════════════════════════════════════════════════════════
Future<void> dscShowDetail(BuildContext context, DiscoveryItem it) {
  return showModalBottomSheet(context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (_) {
      var viewLogged = false;
      return DraggableScrollableSheet(initialChildSize: 0.7, minChildSize: 0.4, maxChildSize: 0.94, expand: false,
        builder: (ctx, sc) => DscSheetShell(child: Consumer(builder: (c, ref, __) {
          final participated = (ref.watch(discoveryParticipatedProvider).valueOrNull ?? const {}).contains(it.saveKey);
          final saved = (ref.watch(discoverySavedProvider).valueOrNull ?? const {}).contains(it.saveKey);
          if (!viewLogged) { viewLogged = true; ref.read(discoveryServiceProvider).record(it.kind, it.saveKey, 'view'); }
          return ListView(controller: sc, padding: EdgeInsets.zero, children: [
            const DscHandle(),
            if (it.imageUrl != null) Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              child: ClipRRect(borderRadius: BorderRadius.circular(16),
                child: SizedBox(height: 170, width: double.infinity,
                  child: CachedNetworkImage(imageUrl: it.imageUrl!, fit: BoxFit.cover, memCacheWidth: 720,
                    errorWidget: (_, __, ___) => Container(color: Dsc.softGrey))))),
            Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [DscCatBadge(kind: it.kind), const SizedBox(width: 6), if (it.verified) const DscVerified(), const Spacer(), DscDeadline(deadline: it.deadline)]),
              const SizedBox(height: 10),
              Text(it.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.25, color: Dsc.textMain(c))),
              if (it.subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4),
                child: Text(it.subtitle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Dsc.textSub(c)))),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (it.location != null) DscChip(icon: Icons.place_outlined, text: it.location!),
                if (it.durationLabel != null) DscChip(icon: Icons.schedule_rounded, text: it.durationLabel!),
                if (it.level != null) DscChip(icon: Icons.signal_cellular_alt_rounded, text: it.level!),
                if (it.startsAt != null) DscChip(icon: Icons.event_rounded, text: 'Début ${it.startsAt!.day}/${it.startsAt!.month}'),
                if (it.price != null) DscChip(icon: Icons.payments_outlined, text: it.price == 0 ? 'Gratuit' : dscMoney(it.price!, it.currency)),
                ...it.tags.map((t) => DscChip(icon: Icons.check_circle_outline_rounded, text: t)),
              ]),
              if (it.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12),
                child: Text(it.body, style: TextStyle(fontSize: 12.5, height: 1.5, fontWeight: FontWeight.w400, color: Dsc.textSub(c)))),
              if (it.conditions != null) ...[
                const SizedBox(height: 12),
                Container(padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Dsc.chipBg(c), borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Conditions', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Dsc.textMain(c))),
                    const SizedBox(height: 4),
                    Text(it.conditions!, style: TextStyle(fontSize: 11.5, height: 1.4, color: Dsc.textSub(c))),
                  ])),
              ],
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: DscBtn(label: participated ? 'Demande envoyée' : it.ctaLabel, done: participated,
                onTap: () => dscPrimaryAction(c, ref, it))),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: DscBtn(label: saved ? 'Enregistré' : 'Enregistrer', primary: false, done: saved,
                  icon: Icons.bookmark_border_rounded, onTap: () => ref.read(discoverySavedProvider.notifier).toggle(it))),
                const SizedBox(width: 8),
                Expanded(child: DscBtn(label: 'Partager', primary: false, icon: Icons.ios_share_rounded, onTap: () async {
                  await Clipboard.setData(ClipboardData(text: '${it.title}\n${it.shareUrl}'));
                  if (c.mounted) _toast(c, 'Lien copié');
                })),
              ]),
              const SizedBox(height: 24),
            ])),
          ]);
        })),
      );
    });
}

Future<void> dscShowActionSheet(BuildContext context, DiscoveryItem it, {required String type}) {
  final ctrl = TextEditingController();
  return showModalBottomSheet(context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (ctx) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: DscSheetShell(child: SafeArea(child: Consumer(builder: (c, ref, __) {
        final busy = ref.watch(_dscBusyProvider(it.saveKey));
        return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const DscHandle(),
          Text(it.ctaLabel, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Dsc.textMain(c))),
          const SizedBox(height: 4),
          Text(it.title, style: TextStyle(fontSize: 12, color: Dsc.textSub(c))),
          if (it.conditions != null) Padding(padding: const EdgeInsets.only(top: 8),
            child: Text('Conditions : ${it.conditions!}', style: TextStyle(fontSize: 11, height: 1.4, color: Dsc.textSub(c)))),
          const SizedBox(height: 12),
          TextField(controller: ctrl, maxLines: 3, maxLength: 500,
            style: TextStyle(fontSize: 13, color: Dsc.textMain(c)),
            decoration: InputDecoration(hintText: 'Message (optionnel) : présentez-vous en quelques mots…',
              hintStyle: TextStyle(fontSize: 12, color: Dsc.textSub(c)),
              filled: true, fillColor: Dsc.chipBg(c),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: DscBtn(label: 'Confirmer', busy: busy, icon: Icons.send_rounded, onTap: () async {
            await _runBusy(ref, it, () async {
              final ok = await ref.read(discoveryServiceProvider).participate(it, type: type, message: ctrl.text);
              if (ok) {
                ref.invalidate(discoveryParticipatedProvider);
                ref.read(discoveryServiceProvider).record(it.kind, it.saveKey, 'apply');
                if (c.mounted) { Navigator.pop(c); _toast(c, 'Demande envoyée ✓'); }
              } else if (c.mounted) { _toast(c, 'Envoi impossible. Réessayez.', error: true); }
            });
          })),
        ]));
      }))),
    ),
  ).whenComplete(() {
    Future.delayed(const Duration(milliseconds: 350), ctrl.dispose);
  });
}

Future<void> dscShowAnswersSheet(BuildContext context, DiscoveryItem q, {bool compose = false}) {
  final ctrl = TextEditingController();
  return showModalBottomSheet(context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (ctx) {
      Future<List<Map<String, dynamic>>>? answersFuture;
      return Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(height: MediaQuery.sizeOf(ctx).height * 0.75,
          child: DscSheetShell(child: Consumer(builder: (c, ref, __) {
            final busy = ref.watch(_dscBusyProvider(q.saveKey));
            answersFuture ??= ref.read(discoveryServiceProvider).fetchAnswers(q.id);
            return Column(children: [
              const DscHandle(),
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.3, color: Dsc.textMain(c))),
                if (q.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4),
                  child: Text(q.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: Dsc.textSub(c)))),
              ])),
              Divider(height: 1, color: Dsc.border(c)),
              Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
                future: answersFuture,
                builder: (c2, snap) {
                  if (!snap.hasData) return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Dsc.forest)));
                  final answers = snap.data!;
                  if (answers.isEmpty) return Center(child: Text('Aucune réponse pour le moment', style: TextStyle(fontSize: 12, color: Dsc.textSub(c))));
                  return ListView.separated(padding: const EdgeInsets.all(14), itemCount: answers.length,
                    separatorBuilder: (_, __) => Divider(height: 16, color: Dsc.border(c)),
                    itemBuilder: (_, i) {
                      final a = answers[i];
                      final p = a['profile'] is Map ? a['profile'] as Map : const {};
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.person_rounded, size: 14, color: Dsc.forest), const SizedBox(width: 5),
                          Text('${p['display_name'] ?? 'Membre'}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Dsc.textMain(c))),
                          if (p['is_verified'] == true) const DscVerified(),
                          const Spacer(),
                          if (a['is_useful'] == true) DscChip(icon: Icons.thumb_up_rounded, text: 'Utile', bg: Dsc.investBg, fg: Dsc.investFg),
                        ]),
                        const SizedBox(height: 4),
                        Text('${a['body']}', style: TextStyle(fontSize: 12.5, height: 1.45, color: Dsc.textMain(c))),
                      ]);
                    });
                },
              )),
              Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), child: Row(children: [
                Expanded(child: TextField(controller: ctrl, autofocus: compose, maxLength: 1000,
                  style: TextStyle(fontSize: 13, color: Dsc.textMain(c)),
                  decoration: InputDecoration(hintText: 'Votre réponse…', counterText: '',
                    hintStyle: TextStyle(fontSize: 12, color: Dsc.textSub(c)),
                    filled: true, fillColor: Dsc.chipBg(c), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)))),
                const SizedBox(width: 8),
                DscBtn(label: 'Publier', busy: busy, onTap: () async {
                  await _runBusy(ref, q, () async {
                    final ok = await ref.read(discoveryServiceProvider).answerQuestion(q.id, ctrl.text);
                    if (ok) { ref.invalidate(discoverySectionProvider); if (c.mounted) { Navigator.pop(c); _toast(c, 'Réponse publiée ✓'); } }
                    else if (c.mounted) { _toast(c, 'Publication impossible', error: true); }
                  });
                }),
              ])),
            ]);
          })),
        ),
      );
    },
  ).whenComplete(() {
    Future.delayed(const Duration(milliseconds: 350), ctrl.dispose);
  });
}

Future<void> dscShowCollectionSheet(BuildContext context, DiscoveryItem col) {
  final items = (col.meta['items'] as List? ?? const []);
  return showModalBottomSheet(context: context, backgroundColor: Colors.transparent,
    builder: (_) => DscSheetShell(child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const DscHandle(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Text(col.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Dsc.textMain(context)))),
      if (items.isEmpty) Padding(padding: const EdgeInsets.all(24),
        child: Text('Collection vide', style: TextStyle(fontSize: 12, color: Dsc.textSub(context))))
      else Flexible(child: ListView.builder(shrinkWrap: true, itemCount: items.length, itemBuilder: (c, i) {
        final m = Map<String, dynamic>.from(items[i] as Map);
        return ListTile(dense: true,
          leading: const Icon(Icons.link_rounded, size: 18, color: Dsc.forest),
          title: Text('${m['title'] ?? 'Ressource'}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Dsc.textMain(c))),
          onTap: () async {
            final url = '${m['url'] ?? ''}';
            if (url.isNotEmpty) { try { await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication); } catch (_) {} }
          });
      })),
      const SizedBox(height: 12),
    ]))));
}
