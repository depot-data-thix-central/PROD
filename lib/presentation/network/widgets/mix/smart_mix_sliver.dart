// lib/presentation/network/widgets/mix/smart_mix_sliver.dart
// Moteur du « Mix Intelligent » : intercale posts classiques, cartes dédiées,
// carrousels, suggestions, sondages, météo et Reels (MILIEU de flux uniquement).
// Ordre stable (rotation quotidienne déterministe) → aucun saut visuel au rebuild.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';
import 'mix_bands.dart';
import 'mix_quick_sheet.dart';

typedef MixEntry = Widget Function(BuildContext);

class SmartMixSliver extends ConsumerWidget {
  final List<NetworkPost> posts;
  final List<NetworkConnection> suggestions;
  final String currentUserId;
  final Widget Function(BuildContext, NetworkPost, bool isFirst) postBuilder;
  final void Function(NetworkConnection) onConnect;
  final Widget emptyState;

  const SmartMixSliver({super.key, required this.posts, required this.suggestions,
    required this.currentUserId, required this.postBuilder, required this.onConnect, required this.emptyState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(mixFilterProvider);
    final src = ref.watch(hubMixSourcesProvider).valueOrNull ?? const HubMixSources();
    final prefs = ref.watch(feedPrefsProvider).valueOrNull ?? const FeedPrefs();
    final entries = _compose(filter, src, prefs);
    if (entries.isEmpty) return SliverToBoxAdapter(child: emptyState);
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (c, i) => RepaintBoundary(key: ValueKey('mix_${filter}_$i'), child: entries[i](c)),
    );
  }

  List<HubMixItem> _visible(List<HubMixItem> items, MixKind kind, FeedPrefs prefs) {
    if (prefs.isMuted(kind.name)) return const [];
    return items.where((e) => !prefs.isHidden(e.saveKey)).toList();
  }

  List<HubMixItem> _rotate(List<HubMixItem> l) {
    if (l.length < 2) return l;
    final d = DateTime.now().day % l.length;
    return [...l.skip(d), ...l.take(d)];
  }

  List<MixEntry> _compose(String filter, HubMixSources src, FeedPrefs prefs) {
    final market = _visible(src.market, MixKind.market, prefs);
    final info = _rotate(_visible(src.info, MixKind.info, prefs));
    final events = _visible(src.events, MixKind.event, prefs);
    final formations = _visible(src.formations, MixKind.formation, prefs);
    final opps = _rotate(_visible(src.opportunities, MixKind.opportunity, prefs));
    final polls = _visible(src.polls, MixKind.poll, prefs);
    final videos = _visible(src.videos, MixKind.video, prefs);

    var visPosts = posts.where((p) => !prefs.isHidden('post:${p.id}')).toList();
    if (filter == 'videos') visPosts = visPosts.where((p) => p.hasVideos && p.videoUrls.isNotEmpty).toList();

    MixEntry card(HubMixItem it) => (c) => switch (it.kind) {
      MixKind.market => MixMarketCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
      MixKind.info => MixInfoCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
      MixKind.event || MixKind.formation => MixEventCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
      MixKind.opportunity => MixOpportunityCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
      MixKind.poll => MixPollCard(item: it),
      MixKind.video => const SizedBox.shrink(),
    };

    final queue = <MixEntry>[];
    void addCard(HubMixItem? it) { if (it != null) queue.add(card(it)); }
    HubMixItem? at(List<HubMixItem> l, int i) => i < l.length ? l[i] : null;
    MixEntry reels(int band) => (c) => MixReelsBand(posts: visPosts, thidia: videos, offset: band * 8);
    MixEntry sugg(int slice) => (c) {
      if (suggestions.isEmpty) return const SizedBox.shrink();
      if (slice > 0 && suggestions.length <= 6) return const SizedBox.shrink(); // pas de bande dupliquée
      final start = slice * 6;
      final users = start < suggestions.length
          ? suggestions.skip(start).take(6).toList()
          : suggestions.take(6).toList();
      return MixSuggestionsBand(users: users, onConnect: onConnect, onOpenProfile: (id) => c.push('/network/profile/$id'));
    };
    MixEntry carousel(String title, IconData icon, Color color, List<HubMixItem> items, String route) =>
        (c) => MixCarouselBand(title: title, icon: icon, color: color, items: items,
            onOpen: (it) => showMixQuickSheet(c, it), seeAllRoute: route);

    if (filter == 'all') {
      queue.add((c) => const MixWeatherCard());            // après 2 posts
      addCard(at(info, 0));                                 // après 4 posts
      queue.add(reels(0));                                  // après 6 posts → MILIEU de scroll
      if (market.length >= 3) {
        queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      } else { addCard(at(market, 0)); }
      addCard(at(opps, 0));
      queue.add(sugg(0));
      addCard(at(events, 0));
      addCard(at(polls, 0));
      addCard(at(formations, 0));
      final learn = [...events.skip(1), ...formations.skip(1)];
      if (learn.length >= 3) {
        queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      }
      addCard(at(info, 1));
      queue.add(reels(1));
      addCard(at(opps, 1));
      queue.add(sugg(1));
      addCard(at(market, 1));
      addCard(at(events, 1));
      addCard(at(polls, 1));
      addCard(at(formations, 1));
      for (var i = 2; i < info.length || i < opps.length || i < market.length || i < events.length; i++) {
        addCard(at(info, i)); addCard(at(opps, i)); addCard(at(market, i)); addCard(at(events, i));
        if (i % 4 == 3) queue.add(reels(i ~/ 4 + 1));
      }
    } else if (filter == 'news') {
      for (final it in info) { addCard(it); }
      addCard(at(polls, 0));
    } else if (filter == 'market') {
      if (market.length >= 3) queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      for (final it in market) { addCard(it); }
    } else if (filter == 'opps') {
      for (final it in opps) { addCard(it); }
      queue.add(sugg(0));
    } else if (filter == 'learning') {
      final learn = [...events, ...formations];
      if (learn.length >= 3) queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      for (final it in learn) { addCard(it); }
    } else if (filter == 'videos') {
      queue.add(reels(0));
      if (videos.length + visPosts.length > 8) queue.add(reels(1));
    }

    // Interleaving : 1 injection toutes les 2 publications (cadence aérée).
    final includePosts = filter == 'all' || filter == 'news' || filter == 'videos';
    final entries = <MixEntry>[];
    var q = 0;
    if (includePosts) {
      for (var i = 0; i < visPosts.length; i++) {
        final p = visPosts[i];
        final first = entries.isEmpty;
        entries.add((c) => postBuilder(c, p, first));
        if ((i + 1) % 2 == 0 && q < queue.length) entries.add(queue[q++]);
      }
    }
    while (q < queue.length) { entries.add(queue[q++]); }
    return entries;
  }
}
