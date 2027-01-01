// lib/presentation/network/widgets/mix/mix_cards.dart
// Cartes dédiées du mix : Market, Info, Événements/Formations, Opportunités
// + badges de confiance, urgences, actions Enregistrer/Partager, menu « Pourquoi je vois ça ? ».
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';

// ─── Helpers ───
const _kMonths = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
String mixDate(DateTime d) => '${d.day} ${_kMonths[d.month - 1]}';
String mixMoney(double v, String cur) {
  final sym = switch (cur.toUpperCase()) { 'USD' => '\$', 'EUR' => '€', 'CDF' => 'FC', _ => cur };
  final s = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return '$s $sym';
}

({String label, IconData icon, Color color}) mixKindMeta(MixKind k) => switch (k) {
  MixKind.market => (label: 'THIX Market', icon: Icons.storefront_rounded, color: const Color(0xFFB54708)),
  MixKind.info => (label: 'THIX Info', icon: Icons.newspaper_rounded, color: Ent.greenDeep),
  MixKind.event => (label: 'Événement', icon: Icons.event_rounded, color: const Color(0xFF1D4ED8)),
  MixKind.formation => (label: 'Formation', icon: Icons.school_rounded, color: const Color(0xFF7C3AED)),
  MixKind.opportunity => (label: 'Opportunité', icon: Icons.work_outline_rounded, color: const Color(0xFFB54708)),
  MixKind.poll => (label: 'Sondage', icon: Icons.poll_rounded, color: Ent.green),
  MixKind.video => (label: 'THIX Dia', icon: Icons.play_circle_rounded, color: Ent.live),
};

({IconData icon, String label, Color color}) mixAvailability(String? code) => switch (code) {
  'open_to_opportunities' => (icon: Icons.bolt_rounded, label: 'Ouvert aux opportunités', color: Ent.green),
  'recruiting' => (icon: Icons.person_search_rounded, label: 'Recrute', color: const Color(0xFF1D4ED8)),
  'offering_services' => (icon: Icons.handyman_rounded, label: 'Propose ses services', color: const Color(0xFFB54708)),
  _ => (icon: Icons.circle_outlined, label: 'Statut', color: Ent.zincLight),
};

// ─── Coquilles communes ───
class MixSheetHandle extends StatelessWidget {
  const MixSheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Container(width: 36, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 6),
      decoration: BoxDecoration(color: Ent.zincLight.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
  );
}

class MixSheetShell extends StatelessWidget {
  final Widget child;
  const MixSheetShell({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Ent.card(context),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      boxShadow: Ent.shadow(Ent.ink, a: 0.25, blur: 24, y: -4),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class MixCardShell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const MixCardShell({super.key, required this.child, this.onTap});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Ent.card(context), borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Ent.hairline(context)),
            boxShadow: Ent.shadow(Ent.ink, a: isDark ? 0.30 : 0.06, blur: 14, y: 4),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

// ─── Badges de vérification / statut ───
class MixBadgeRow extends StatelessWidget {
  final List<String> badges;
  const MixBadgeRow({super.key, required this.badges});
  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 4, runSpacing: 3, children: badges.map((b) {
      final (icon, label, color) = switch (b) {
        'verified' => (Icons.verified_rounded, 'Vérifié', Ent.green),
        'company' => (Icons.business_center_rounded, 'Entreprise', const Color(0xFF1D4ED8)),
        'trainer' => (Icons.school_rounded, 'Formateur', const Color(0xFF7C3AED)),
        'certified' => (Icons.workspace_premium_rounded, 'Certifié', const Color(0xFFB54708)),
        'breaking' => (Icons.bolt_rounded, 'Urgent', Ent.live),
        'trending' => (Icons.trending_up_rounded, 'Tendance', Ent.live),
        _ => (Icons.circle, '', Ent.zincLight),
      };
      if (label.isEmpty) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 10, color: color), const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: color)),
        ]),
      );
    }).toList());
  }
}

class MixUrgencyChip extends StatelessWidget {
  final String label;
  const MixUrgencyChip({super.key, required this.label});
  @override
  Widget build(BuildContext context) {
    final critical = label.contains('Dernières') || label.contains('Expire') || label == 'Complet';
    final color = critical ? Ent.live : const Color(0xFFB54708);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.timer_outlined, size: 10, color: color), const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color)),
      ]),
    );
  }
}

class MixMetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const MixMetaChip({super.key, required this.icon, required this.text, this.color});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 11, color: color ?? Ent.textSecondary(context)),
    const SizedBox(width: 3),
    Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color ?? Ent.textSecondary(context)))),
  ]);
}

class MixRibbon extends StatelessWidget {
  final String text;
  const MixRibbon({super.key, this.text = 'À LA UNE'});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(gradient: Ent.brandGradient, borderRadius: BorderRadius.circular(7)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, size: 10, color: Colors.white), const SizedBox(width: 3),
      Text(text, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.4)),
    ]),
  );
}

// ─── En-tête de carte (kind + auteur + badges + menu) ───
class MixCardHeader extends StatelessWidget {
  final HubMixItem item;
  const MixCardHeader({super.key, required this.item});
  @override
  Widget build(BuildContext context) {
    final meta = mixKindMeta(item.kind);
    return Row(children: [
      Container(padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Icon(meta.icon, size: 13, color: meta.color)),
      const SizedBox(width: 7),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(meta.label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: meta.color)),
        if (item.authorName.isNotEmpty)
          Text(item.authorName, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: Ent.textSecondary(context))),
      ])),
      if (item.featured) const MixRibbon(),
      MixMoreButton(item: item),
    ]);
  }
}

// ─── Menu contextuel « Pourquoi je vois ça ? / Pas intéressé » ───
class MixMoreButton extends ConsumerWidget {
  final HubMixItem item;
  const MixMoreButton({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
    onTap: () { HapticFeedback.selectionClick(); _showWhySheet(context, ref); },
    behavior: HitTestBehavior.opaque,
    child: Padding(padding: const EdgeInsets.all(6),
      child: Icon(Icons.more_horiz_rounded, size: 18, color: Ent.textSecondary(context))),
  );

  void _showWhySheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => MixSheetShell(child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const MixSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(children: [
            const Icon(Icons.auto_awesome_rounded, size: 16, color: Ent.green),
            const SizedBox(width: 8),
            Expanded(child: Text(item.reason, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Ent.textMain(context)))),
          ])),
        Divider(height: 1, color: Ent.hairline(context)),
        _tile(context, Icons.visibility_off_outlined, tr(l10n, 'mix_not_interested', 'Pas intéressé'), () async {
          await ref.read(feedPrefsProvider.notifier).hide(item.saveKey);
          if (context.mounted) Navigator.pop(context);
        }),
        _tile(context, Icons.tune_rounded, 'Moins de contenu ${mixKindMeta(item.kind).label}', () async {
          await ref.read(feedPrefsProvider.notifier).mute(item.kind.name);
          if (context.mounted) Navigator.pop(context);
        }),
        _tile(context, Icons.bookmark_add_outlined, tr(l10n, 'mix_save', 'Enregistrer'), () async {
          await ref.read(savedItemsProvider.notifier).toggle(item);
          if (context.mounted) Navigator.pop(context);
        }),
        _tile(context, Icons.ios_share_rounded, tr(l10n, 'mix_share', 'Partager'), () async {
          Navigator.pop(context);
          await mixShare(context, item);
        }),
        _tile(context, Icons.flag_outlined, tr(l10n, 'mix_report', 'Signaler'), () async {
          await ref.read(hubMixServiceProvider).report(item, 'user_report');
          if (context.mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              behavior: SnackBarBehavior.floating, backgroundColor: Ent.ink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill)),
              content: const Text('Signalement envoyé. Merci.')));
          }
        }, color: Ent.live),
        const SizedBox(height: 8),
      ]))),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap, {Color? color}) =>
    ListTile(dense: true, leading: Icon(icon, size: 19, color: color ?? Ent.textMain(context)),
      title: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color ?? Ent.textMain(context))),
      onTap: onTap);
}

Future<void> mixShare(BuildContext context, HubMixItem item) async {
  await Clipboard.setData(ClipboardData(text: '${item.title}\n${item.shareUrl}'));
  HapticFeedback.selectionClick();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating, backgroundColor: Ent.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill)),
      content: const Text('Lien copié')));
  }
}

// ─── Actions rapides + CTA ───
class MixActionsRow extends ConsumerWidget {
  final HubMixItem item;
  final VoidCallback onCta;
  const MixActionsRow({super.key, required this.item, required this.onCta});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = (ref.watch(savedItemsProvider).valueOrNull ?? const <String>{}).contains(item.saveKey);
    final meta = mixKindMeta(item.kind);
    return Row(children: [
      _iconBtn(context, saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        saved ? Ent.green : Ent.textSecondary(context), () {
          HapticFeedback.selectionClick();
          ref.read(savedItemsProvider.notifier).toggle(item);
        }),
      const SizedBox(width: 4),
      _iconBtn(context, Icons.ios_share_rounded, Ent.textSecondary(context), () => mixShare(context, item)),
      const Spacer(),
      GestureDetector(
        onTap: () { HapticFeedback.selectionClick(); onCta(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(gradient: Ent.brandGradient, borderRadius: BorderRadius.circular(Ent.rPill),
            boxShadow: Ent.shadow(Ent.green, a: 0.30, blur: 8, y: 2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_ctaIcon(item.kind), size: 13, color: Colors.white),
            const SizedBox(width: 5),
            Text(item.ctaLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
          ]),
        ),
      ),
    ]);
  }

  IconData _ctaIcon(MixKind k) => switch (k) {
    MixKind.market => Icons.shopping_bag_rounded, MixKind.info => Icons.arrow_forward_rounded,
    MixKind.event || MixKind.formation => Icons.confirmation_number_rounded,
    MixKind.opportunity => Icons.bolt_rounded, _ => Icons.arrow_forward_rounded,
  };

  Widget _iconBtn(BuildContext c, IconData i, Color col, VoidCallback onTap) => GestureDetector(
    onTap: onTap, behavior: HitTestBehavior.opaque,
    child: Container(width: Ent.hitMin, height: Ent.hitMin,
      decoration: BoxDecoration(color: col.withValues(alpha: 0.08), shape: BoxShape.circle),
      child: Icon(i, size: 17, color: col)),
  );
}

// ─── CARTE THIX MARKET (vedette) ───
class MixMarketCard extends StatelessWidget {
  final HubMixItem item;
  final VoidCallback onOpen;
  const MixMarketCard({super.key, required this.item, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final stock = item.meta['stock'] as int?;
    final oldPrice = (item.meta['old_price'] as num?)?.toDouble();
    return MixCardShell(onTap: onOpen, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (item.imageUrl != null)
        SizedBox(height: 150, width: double.infinity, child: Stack(fit: StackFit.expand, children: [
          CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 640,
            placeholder: (_, __) => Container(color: Ent.surface(context)),
            errorWidget: (_, __, ___) => Container(color: Ent.surface(context), child: const Icon(Icons.storefront_rounded, color: Ent.zincLight))),
          if (item.price != null)
            Positioned(left: 10, bottom: 10, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Ent.ink.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(mixMoney(item.price!, item.currency), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
                if (oldPrice != null && oldPrice > item.price!) ...[
                  const SizedBox(width: 6),
                  Text(mixMoney(oldPrice, item.currency), style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, decoration: TextDecoration.lineThrough)),
                ],
              ]))),
          if (stock != null && stock <= 5 && stock > 0)
            Positioned(right: 10, top: 10, child: MixUrgencyChip(label: 'Stock limité · $stock')),
        ])),
      Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixCardHeader(item: item),
        const SizedBox(height: 8),
        Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.25)),
        if (item.subtitle.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Ent.textSecondary(context))),
        ],
        const SizedBox(height: 7),
        Row(children: [
          if (item.location != null) MixMetaChip(icon: Icons.place_outlined, text: item.location!),
          if (item.location != null) const SizedBox(width: 10),
          MixBadgeRow(badges: item.badges),
        ]),
        const SizedBox(height: 10),
        MixActionsRow(item: item, onCta: onOpen),
      ])),
    ]));
  }
}

// ─── CARTE THIX INFO (éditoriale, compacte) ───
class MixInfoCard extends StatelessWidget {
  final HubMixItem item;
  final VoidCallback onOpen;
  const MixInfoCard({super.key, required this.item, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final views = item.meta['views'] as int?;
    return MixCardShell(onTap: onOpen, child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixCardHeader(item: item),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 92, height: 92,
              child: item.imageUrl != null
                ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 240,
                    errorWidget: (_, __, ___) => Container(color: Ent.greenPale, child: const Icon(Icons.newspaper_rounded, color: Ent.greenDeep)))
                : Container(color: Ent.greenPale, child: const Icon(Icons.newspaper_rounded, color: Ent.greenDeep)))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.25)),
            if (item.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: Ent.textSecondary(context), height: 1.3)),
            ],
            const SizedBox(height: 6),
            Row(children: [
              if (item.tags.isNotEmpty) MixMetaChip(icon: Icons.label_outline_rounded, text: item.tags.first),
              const SizedBox(width: 8),
              MixMetaChip(icon: Icons.schedule_rounded, text: mixDate(item.createdAt)),
              if (views != null && views > 0) ...[
                const SizedBox(width: 8),
                MixMetaChip(icon: Icons.visibility_outlined, text: '$views'),
              ],
            ]),
          ])),
        ]),
        const SizedBox(height: 10),
        MixActionsRow(item: item, onCta: onOpen),
      ]),
    ));
  }
}

// ─── CARTE ÉVÉNEMENTS & FORMATIONS ───
class MixEventCard extends StatelessWidget {
  final HubMixItem item;
  final VoidCallback onOpen;
  const MixEventCard({super.key, required this.item, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final urgency = item.urgencyLabel;
    final enrolled = item.seatsTaken;
    return MixCardShell(onTap: onOpen, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (item.imageUrl != null)
        SizedBox(height: 140, width: double.infinity, child: Stack(fit: StackFit.expand, children: [
          CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 640,
            placeholder: (_, __) => Container(color: Ent.surface(context)),
            errorWidget: (_, __, ___) => Container(color: Ent.surface(context))),
          if (item.startsAt != null)
            Positioned(left: 10, top: 10, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(10)),
              child: Column(children: [
                Text('${item.startsAt!.day}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Ent.ink, height: 1)),
                Text(_kMonths[item.startsAt!.month - 1], style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Ent.greenDeep)),
              ]))),
          if (urgency != null) Positioned(right: 10, top: 10, child: MixUrgencyChip(label: urgency)),
        ])),
      Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixCardHeader(item: item),
        const SizedBox(height: 8),
        Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.25)),
        const SizedBox(height: 7),
        Wrap(spacing: 10, runSpacing: 4, children: [
          if (item.location != null && item.location!.isNotEmpty) MixMetaChip(icon: Icons.place_outlined, text: item.location!),
          if (item.price != null) MixMetaChip(icon: Icons.payments_outlined,
            text: item.price == 0 ? 'Gratuit' : mixMoney(item.price!, item.currency), color: Ent.greenDeep),
          if (item.rating != null && item.rating! > 0) MixMetaChip(icon: Icons.star_rounded,
            text: '${item.rating!.toStringAsFixed(1)} (${item.reviewsCount ?? 0})', color: const Color(0xFFF59E0B)),
        ]),
        // Preuve sociale en temps réel
        if (enrolled != null && enrolled > 0) ...[
          const SizedBox(height: 7),
          Row(children: [
            const Icon(Icons.group_rounded, size: 12, color: Ent.green),
            const SizedBox(width: 4),
            Text('$enrolled inscrits${item.seatsTotal != null ? ' / ${item.seatsTotal} places' : ''}',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Ent.green)),
          ]),
        ],
        if (urgency != null && item.imageUrl == null) ...[
          const SizedBox(height: 7),
          MixUrgencyChip(label: urgency),
        ],
        const SizedBox(height: 10),
        MixActionsRow(item: item, onCta: onOpen),
      ])),
    ]));
  }
}

// ─── CARTE OPPORTUNITÉS (emplois, appels d'offres, partenariats) ───
class MixOpportunityCard extends StatelessWidget {
  final HubMixItem item;
  final VoidCallback onOpen;
  const MixOpportunityCard({super.key, required this.item, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final urgency = item.urgencyLabel;
    final reward = '${item.meta['reward'] ?? ''}';
    return MixCardShell(onTap: onOpen, child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixCardHeader(item: item),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 52, height: 52,
              child: item.imageUrl != null
                ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 140,
                    errorWidget: (_, __, ___) => Container(color: Ent.amber, child: const Icon(Icons.work_outline_rounded, color: Color(0xFFB54708))))
                : Container(color: Ent.amber, child: const Icon(Icons.work_outline_rounded, color: Color(0xFFB54708))))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (item.tags.isNotEmpty)
              Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: Ent.greenPale, borderRadius: BorderRadius.circular(7)),
                child: Text(item.tags.first, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Ent.greenDeep))),
            const SizedBox(height: 4),
            Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.25)),
            if (item.subtitle.isNotEmpty)
              Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: Ent.textSecondary(context))),
          ])),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 4, children: [
          if (item.location != null && item.location!.isNotEmpty) MixMetaChip(icon: Icons.place_outlined, text: item.location!),
          if (reward.isNotEmpty && reward != '—') MixMetaChip(icon: Icons.payments_outlined, text: reward, color: Ent.greenDeep),
          if (urgency != null) MixUrgencyChip(label: urgency),
        ]),
        const SizedBox(height: 10),
        MixActionsRow(item: item, onCta: onOpen),
      ]),
    ));
  }
}
