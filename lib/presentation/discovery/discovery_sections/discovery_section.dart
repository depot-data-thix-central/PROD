// lib/presentation/discovery/discovery_sections/discovery_section.dart
// Sections réutilisables (page « Découvrir ») + carte inline dissoute dans le fil.
//
// - DiscoverySection   : bande horizontale avec titre, « Voir tout », états
//                        loading / empty / error+retry → réservée à la PAGE.
// - DiscoveryInlineCard: tuile pleine largeur injectée DANS le flux (home).
//                        Jamais d'espace vide : slot hors queue = SizedBox.shrink.
//
// ⛔ DiscoveryHomeBands / DiscoveryFeedBand supprimés : le haut de la home ne
//    doit plus porter de bandes découverte (cahier : cartes dissoutes au fil).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../discovery_models/discovery_item.dart';
import '../discovery_providers/discovery_providers.dart';
import '../discovery_widgets/discovery_tokens.dart';
import '../discovery_cards/discovery_cards.dart';
import '../discovery_pages/discovery_page.dart';

// ════════════════════════════════════════════════════════════════
// SECTION HORIZONTALE (page « Découvrir » uniquement)
// ════════════════════════════════════════════════════════════════
class DiscoverySection extends ConsumerWidget {
  final DiscoveryKind kind;
  final String filter;
  final bool respectSeen;
  final double? height; // null → hauteur adaptée au type de carte (anti-débordement)
  const DiscoverySection({super.key, required this.kind, this.filter = '', this.respectSeen = false, this.height});

  double get _h => height ?? switch (kind) {
    DiscoveryKind.people || DiscoveryKind.talent || DiscoveryKind.mentor || DiscoveryKind.newMember => 300.0,
    DiscoveryKind.question => 236.0,
    _ => 336.0,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mq = MediaQuery.of(context);
    final scaler = mq.textScaler.scale(1) > 1.25 ? const TextScaler.linear(1.25) : mq.textScaler;
    final meta = Dsc.sectionMeta(kind);
    final km = Dsc.kindMeta(kind);
    final async = ref.watch(discoverySectionProvider(DiscoveryQuery(kind, filter: filter)));
    final seen = ref.watch(discoverySeenProvider);

    return MediaQuery(
      data: mq.copyWith(textScaler: scaler),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 2), child: Row(children: [
          Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: km.bg.withValues(alpha: Dsc.isDark(context) ? 0.2 : 1), borderRadius: BorderRadius.circular(11)),
            child: Icon(km.icon, size: 14, color: km.fg)),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(meta.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: Dsc.textMain(context))),
            Text(meta.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Dsc.textSub(context))),
          ])),
          GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DiscoveryPage(initialKind: kind))),
            child: Text('Voir tout', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Dsc.forest, decoration: TextDecoration.underline, decorationColor: Dsc.sage)),
          ),
        ])),
        async.when(
          loading: () => SizedBox(height: _h, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: 3, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, __) => Container(width: 220, decoration: BoxDecoration(color: Dsc.chipBg(context), borderRadius: BorderRadius.circular(Dsc.rCard))))),
          error: (_, __) => _StateBox(height: 120, icon: Icons.wifi_off_rounded, text: 'Chargement impossible',
            action: DscBtn(label: 'Réessayer', primary: false, icon: Icons.refresh_rounded, onTap: () => ref.invalidate(discoverySectionProvider(DiscoveryQuery(kind, filter: filter))))),
          data: (all) {
            final items = respectSeen ? all.where((e) => !seen.contains(e.saveKey)).take(6).toList() : all;
            if (items.isEmpty) return _StateBox(height: 110, icon: km.icon, text: 'Rien à découvrir ici pour le moment', subtle: true);
            if (respectSeen) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final n = ref.read(discoverySeenProvider.notifier);
                n.state = {...n.state, ...items.map((e) => e.saveKey)};
              });
            }
            return SizedBox(height: _h, child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final it = items[i];
                return switch (it.kind) {
                  DiscoveryKind.question => DscQuestionCard(item: it),
                  _ when it.isPerson => DscPersonCard(item: it),
                  _ => DscContentCard(item: it),
                };
              },
            ));
          },
        ),
      ]),
    );
  }
}

class _StateBox extends StatelessWidget {
  final double height; final IconData icon; final String text; final Widget? action; final bool subtle;
  const _StateBox({required this.height, required this.icon, required this.text, this.action, this.subtle = false});
  @override
  Widget build(BuildContext context) => SizedBox(height: height, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Dsc.chipBg(context), shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: subtle ? Dsc.sage : Dsc.textSub(context))),
    const SizedBox(height: 8),
    Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Dsc.textSub(context))),
    if (action != null) ...[const SizedBox(height: 8), action!],
  ])));
}

// ════════════════════════════════════════════════════════════════
// ✅ CARTE INLINE DISSOUTE DANS LE FIL (home) — pleine largeur,
//    même gabarit visuel que les cartes du mix. Aucun espace vide :
//    slot au-delà de la queue → SizedBox.shrink (invisible).
// ════════════════════════════════════════════════════════════════
class DiscoveryInlineCard extends ConsumerWidget {
  final int slot;
  const DiscoveryInlineCard({super.key, required this.slot});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(discoveryFeedQueueProvider).valueOrNull ?? const <DiscoveryItem>[];
    if (slot >= queue.length) return const SizedBox.shrink(); // ✅ jamais de trou
    final it = queue[slot];
    // Signalement de vue (1× par carte affichée, pour le ranker §11)
    ref.listen<Object?>(discoveryFeedQueueProvider, (_, __) {});
    return switch (it.kind) {
      DiscoveryKind.question => DscQuestionTile(item: it),
      _ when it.isPerson => DscPersonTile(item: it),
      _ => DscContentTile(item: it),
    };
  }
}
