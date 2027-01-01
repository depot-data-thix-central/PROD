// lib/presentation/network/widgets/mix/mix_quick_sheet.dart
// Aperçu rapide (Bottom Sheet) : Commander / Saisir / Réserver SANS quitter le fil.
// + Feuille « Enregistrés » + Sélecteur de statut de disponibilité.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/providers/event_provider.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';

Future<void> showMixQuickSheet(BuildContext context, HubMixItem item) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.72, minChildSize: 0.45, maxChildSize: 0.94, expand: false,
      builder: (ctx, sc) => MixSheetShell(child: _QuickSheetBody(item: item, sc: sc)),
    ),
  );
}

class _QuickSheetBody extends ConsumerWidget {
  final HubMixItem item;
  final ScrollController sc;
  const _QuickSheetBody({required this.item, required this.sc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = (ref.watch(savedItemsProvider).valueOrNull ?? const <String>{}).contains(item.saveKey);
    final meta = mixKindMeta(item.kind);
    final urgency = item.urgencyLabel;
    return ListView(controller: sc, padding: EdgeInsets.zero, children: [
      const MixSheetHandle(),
      if (item.imageUrl != null)
        Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
          child: ClipRRect(borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 180, width: double.infinity,
              child: CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, memCacheWidth: 720,
                errorWidget: (_, __, ___) => Container(color: Ent.surface(context)))))),
      Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(meta.icon, size: 12, color: meta.color), const SizedBox(width: 4),
              Text(meta.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: meta.color)),
            ])),
          const SizedBox(width: 6),
          MixBadgeRow(badges: item.badges),
          const Spacer(),
          if (urgency != null) MixUrgencyChip(label: urgency),
        ]),
        const SizedBox(height: 10),
        Text(item.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Ent.textMain(context), height: 1.25)),
        if (item.authorName.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.verified_user_outlined, size: 13, color: Ent.green),
            const SizedBox(width: 5),
            Expanded(child: Text(item.authorName, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Ent.textSecondary(context)))),
          ]),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 6, children: [
          if (item.price != null) MixMetaChip(icon: Icons.payments_outlined,
            text: item.price == 0 ? 'Gratuit' : mixMoney(item.price!, item.currency), color: Ent.greenDeep),
          if (item.location != null && item.location!.isNotEmpty) MixMetaChip(icon: Icons.place_outlined, text: item.location!),
          if (item.startsAt != null) MixMetaChip(icon: Icons.event_rounded, text: mixDate(item.startsAt!)),
          if (item.deadline != null) MixMetaChip(icon: Icons.timer_outlined, text: 'Limite ${mixDate(item.deadline!)}'),
          if (item.seatsTaken != null) MixMetaChip(icon: Icons.group_rounded, text: '${item.seatsTaken} inscrits', color: Ent.green),
          if (item.rating != null && item.rating! > 0) MixMetaChip(icon: Icons.star_rounded, text: item.rating!.toStringAsFixed(1), color: const Color(0xFFF59E0B)),
        ]),
        if (item.body.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(item.body, maxLines: 8, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, height: 1.45, color: Ent.textSecondary(context))),
        ],
        const SizedBox(height: 16),
        // CTA principal — le panneau s'ouvre sans perdre la position de scroll ;
        // la validation finale navigue vers le module concerné.
        GestureDetector(
          onTap: () => _cta(context, ref),
          child: Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(gradient: Ent.brandGradient, borderRadius: BorderRadius.circular(Ent.rPill),
              boxShadow: Ent.shadow(Ent.green, a: 0.35, blur: 12, y: 4)),
            child: Center(child: Text(item.ctaLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white))),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () { HapticFeedback.selectionClick(); ref.read(savedItemsProvider.notifier).toggle(item); },
            icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, size: 15),
            style: OutlinedButton.styleFrom(foregroundColor: saved ? Ent.green : Ent.textSecondary(context),
              side: BorderSide(color: Ent.hairline(context)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill))),
            label: Text(saved ? 'Enregistré' : 'Enregistrer', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          )),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(
            onPressed: () => mixShare(context, item),
            icon: const Icon(Icons.ios_share_rounded, size: 15),
            style: OutlinedButton.styleFrom(foregroundColor: Ent.textSecondary(context),
              side: BorderSide(color: Ent.hairline(context)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill))),
            label: const Text('Partager', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          )),
        ]),
        const SizedBox(height: 24),
      ])),
    ]);
  }

  Future<void> _cta(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final route = item.ctaRoute ?? item.defaultRoute;
    switch (item.kind) {
      case MixKind.opportunity:
        final url = item.externalUrl;
        if (url != null && url.isNotEmpty) {
          try { await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication); return; }
          catch (_) {/* fallback module */}
        }
        if (context.mounted) { Navigator.pop(context); context.push(route); }
      case MixKind.event:
        if (item.price == 0) {
          try {
            await ref.read(eventServiceProvider).bookTicket(eventId: item.id, quantity: 1, totalPrice: 0);
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                behavior: SnackBarBehavior.floating, backgroundColor: Ent.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill)),
                content: const Text('Place réservée ✓')));
            }
            return;
          } catch (_) {/* fallback module */}
        }
        if (context.mounted) { Navigator.pop(context); context.push(route); }
      default:
        if (context.mounted) { Navigator.pop(context); context.push(route); }
    }
  }
}

// ─── Feuille « Enregistrés » (favoris) ───
void showSavedItemsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
    builder: (_) => SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: MixSheetShell(child: const _SavedSheetBody()),
    ),
  );
}

class _SavedSheetBody extends ConsumerWidget {
  const _SavedSheetBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(children: [
      const MixSheetHandle(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Row(children: [
          const Icon(Icons.bookmark_rounded, size: 18, color: Ent.green),
          const SizedBox(width: 8),
          Text('Enregistrés', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Ent.textMain(context))),
        ])),
      Expanded(child: FutureBuilder<List<HubMixItem>>(
        future: ref.read(hubMixServiceProvider).fetchSavedItems(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Ent.green, strokeWidth: 2.5));
          final items = snap.data!;
          if (items.isEmpty) {
            return Center(child: Text('Aucun élément enregistré', style: TextStyle(fontSize: 12.5, color: Ent.textSecondary(context))));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            itemCount: items.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: Ent.hairline(context)),
            itemBuilder: (c, i) {
              final it = items[i];
              final meta = mixKindMeta(it.kind);
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                leading: ClipRRect(borderRadius: BorderRadius.circular(10),
                  child: SizedBox(width: 46, height: 46,
                    child: it.imageUrl != null
                      ? CachedNetworkImage(imageUrl: it.imageUrl!, fit: BoxFit.cover, memCacheWidth: 120,
                          errorWidget: (_, __, ___) => Container(color: meta.color.withValues(alpha: 0.12), child: Icon(meta.icon, size: 18, color: meta.color)))
                      : Container(color: meta.color.withValues(alpha: 0.12), child: Icon(meta.icon, size: 18, color: meta.color)))),
                title: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Ent.textMain(context))),
                subtitle: Text(meta.label, style: TextStyle(fontSize: 10, color: meta.color, fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18, color: Ent.zincLight),
                onTap: () => showMixQuickSheet(context, it),
              );
            },
          );
        },
      )),
    ]);
  }
}

// ─── Statut de disponibilité discret (profil) ───
void showAvailabilitySheet(BuildContext context) {
  showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => MixSheetShell(child: SafeArea(child: Consumer(builder: (ctx, ref, __) {
      final current = ref.watch(myAvailabilityProvider).valueOrNull;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        const MixSheetHandle(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Text('Mon statut professionnel', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Ent.textMain(ctx)))),
        for (final code in ['open_to_opportunities', 'recruiting', 'offering_services', null])
          ListTile(
            dense: true,
            leading: Icon(mixAvailability(code).icon, size: 19, color: mixAvailability(code).color),
            title: Text(code == null ? 'Aucun statut' : mixAvailability(code).label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Ent.textMain(ctx))),
            trailing: current == code ? const Icon(Icons.check_circle_rounded, size: 18, color: Ent.green) : null,
            onTap: () async {
              try {
                await ref.read(hubMixServiceProvider).setAvailability(code);
                ref.invalidate(myAvailabilityProvider);
              } catch (e) { debugPrint('[Availability] $e'); }
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        const SizedBox(height: 8),
      ]);
    }))),
  );
}
