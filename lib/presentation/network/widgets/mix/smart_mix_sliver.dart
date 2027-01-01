// lib/presentation/network/widgets/mix/smart_mix_sliver.dart
// Moteur du « Mix Intelligent » — logique existante conservée.
// + Hook d'extension découverte optionnel (null = comportement iso strict).
// ✅ Bandes personnes : « Suggestions d'amis » (tôt dans le fil, capture 2)
//   et « Talents à découvrir » (capture 1). Paramètres optionnels →
//   tous les anciens appels continuent de compiler et de fonctionner.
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
import 'mix_people_bands.dart'; // ✅ NOUVEAU : MixTalentsBand + MixFriendSuggestionsBand
import 'mix_quick_sheet.dart';

typedef MixEntry = Widget Function(BuildContext);

class SmartMixSliver extends ConsumerWidget {
  final List<NetworkPost> posts;
  final List<NetworkConnection> suggestions;
  final String currentUserId;
  final Widget Function(BuildContext, NetworkPost, bool isFirst) postBuilder;
  final void Function(NetworkConnection) onConnect;
  final Widget emptyState;
  final Widget? Function(BuildContext, int)? discoveryBuilder; // ← extension optionnelle

  // ✅ NOUVEAU — « personnes » (optionnels, rétro-compatibles) :
  final List<NetworkConnection> talents;          // bande « Talents à découvrir »
  final List<NetworkConnection> friends;          // bande « Suggestions d'amis » (fallback: suggestions)
  final void Function(String id)? onDismissPeople; // × / « Masquer » des cartes
  final String peopleSeeAllRoute;                  // cible du « Voir tout »

  const SmartMixSliver({super.key, required this.posts, required this.suggestions,
    required this.currentUserId, required this.postBuilder, required this.onConnect, required this.emptyState,
    this.discoveryBuilder,
    this.talents = const [],
    this.friends = const [],
    this.onDismissPeople,
    this.peopleSeeAllRoute = '/network/discover'});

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

  // ✅ NOUVEAU — visibilité « personnes » : compatible avec la persistance
  // phase 2 (FeedPrefs.isHidden('user:$id')). No-op tant que la clé n'est pas écrite.
  List<NetworkConnection> _peopleVisible(List<NetworkConnection> l, FeedPrefs prefs) =>
      l.where((u) => !prefs.isHidden('user:${u.id}')).toList();

  // ✅ NOUVEAU — découpe stable par tranches. Corrige l'ancien bug :
  // quand start >= longueur, l'ancien code refaisait take(6) → les 6 mêmes
  // profils revenaient en boucle. Ici : tranche vide → la bande ne s'affiche pas.
  List<NetworkConnection> _slice(List<NetworkConnection> l, int slice, int size) {
    final start = slice * size;
    if (start >= l.length) return const [];
    return l.skip(start).take(size).toList();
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

    // ✅ NOUVEAU — pools « personnes » :
    // amis = friends (sinon fallback suggestions → anciens callers OK) ;
    // talents dédupliqués des amis pour ne jamais montrer 2× la même personne.
    final friendPool = _peopleVisible(friends.isNotEmpty ? friends : suggestions, prefs);
    final friendIds = friendPool.map((u) => u.id).toSet();
    final talentPool = _peopleVisible(talents, prefs).where((t) => !friendIds.contains(t.id)).toList();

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

    // Bande compacte historique — conservée pour le filtre « opps ».
    // ✅ slicing corrigé via _slice (plus de répétition des 6 mêmes profils).
    MixEntry sugg(int slice) => (c) {
      final users = _slice(suggestions, slice, 6);
      if (users.isEmpty) return const SizedBox.shrink();
      return MixSuggestionsBand(users: users, onConnect: onConnect, onOpenProfile: (id) => c.push('/network/profile/$id'));
    };

    // ✅ NOUVEAU — capture 1 : grandes cartes talents (badge, Voir le profil, Profil, …).
    MixEntry talentBand(int slice) => (c) {
      final users = _slice(talentPool, slice, 8);
      if (users.isEmpty) return const SizedBox.shrink();
      return MixTalentsBand(users: users, onConnect: onConnect,
        onOpenProfile: (id) => c.push('/network/profile/$id'),
        onDismiss: onDismissPeople,
        onSeeAll: () => c.push(peopleSeeAllRoute));
    };

    // ✅ NOUVEAU — capture 2 : grand avatar, ×, preuve sociale, bouton pleine largeur.
    MixEntry friendBand(int slice) => (c) {
      final users = _slice(friendPool, slice, 8);
      if (users.isEmpty) return const SizedBox.shrink();
      return MixFriendSuggestionsBand(users: users, onConnect: onConnect,
        onOpenProfile: (id) => c.push('/network/profile/$id'),
        onDismiss: onDismissPeople,
        onSeeAll: () => c.push(peopleSeeAllRoute));
    };

    MixEntry carousel(String title, IconData icon, Color color, List<HubMixItem> items, String route) =>
        (c) => MixCarouselBand(title: title, icon: icon, color: color, items: items, onOpen: (it) => showMixQuickSheet(c, it), seeAllRoute: route);

    if (filter == 'all') {
      // ✅ Réordonné : l'élément k de la queue passe après le post 2k.
      // Ancien ordre : sugg(0) était 6ᵉ → visible seulement après le 12ᵉ post.
      queue.add((c) => const MixWeatherCard());   // slot 1 → après post 2
      queue.add(friendBand(0));                   // slot 2 → après post 4  ✅ amis tôt dans le fil
      addCard(at(info, 0));
      queue.add(reels(0));
      queue.add(talentBand(0));                   // ✅ talents ≈ après post 8–10
      if (market.length >= 3) { queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market')); }
      else { addCard(at(market, 0)); }
      addCard(at(opps, 0));
      // ⛔ SUPPRIMÉ : queue.add(sugg(0)); → remplacé par friendBand(0) + talentBand(0) en tête.
      addCard(at(events, 0));
      addCard(at(polls, 0));
      addCard(at(formations, 0));
      final learn = [...events.skip(1), ...formations.skip(1)];
      if (learn.length >= 3) queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      addCard(at(info, 1));
      queue.add(reels(1));
      addCard(at(opps, 1));
      queue.add(friendBand(1));                   // ⛔ remplace : queue.add(sugg(1)); (même profondeur)
      addCard(at(market, 1));
      addCard(at(events, 1));
      addCard(at(polls, 1));
      addCard(at(formations, 1));
      for (var i = 2; i < info.length || i < opps.length || i < market.length || i < events.length; i++) {
        addCard(at(info, i)); addCard(at(opps, i)); addCard(at(market, i)); addCard(at(events, i));
        if (i % 4 == 3) queue.add(reels(i ~/ 4 + 1));
        if (i % 6 == 5) queue.add(talentBand(1 + i ~/ 6)); // ✅ rotation talents en profondeur (tranches 1, 2, 3…)
      }
    } else if (filter == 'news') {
      for (final it in info) { addCard(it); }
      addCard(at(polls, 0));
    } else if (filter == 'market') {
      if (market.length >= 3) queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      for (final it in market) { addCard(it); }
    } else if (filter == 'opps') {
      for (final it in opps) { addCard(it); }
      queue.add(sugg(0)); // conservé : bande compacte historique (mets friendBand(0) si tu veux le nouveau format ici aussi)
    } else if (filter == 'learning') {
      final learn = [...events, ...formations];
      if (learn.length >= 3) queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      for (final it in learn) { addCard(it); }
    } else if (filter == 'videos') {
      queue.add(reels(0));
      if (videos.length + visPosts.length > 8) queue.add(reels(1));
    }

    // Interleaving existant : 1 injection toutes les 2 publications.
    final includePosts = filter == 'all' || filter == 'news' || filter == 'videos';
    final entries = <MixEntry>[];
    var q = 0;
    if (includePosts) {
      for (var i = 0; i < visPosts.length; i++) {
        final p = visPosts[i];
        final first = entries.isEmpty;
        entries.add((c) => postBuilder(c, p, first));
        final injectedQueue = (i + 1) % 2 == 0 && q < queue.length;
        if (injectedQueue) entries.add(queue[q++]);
        // Extension découverte (null-safe) : uniquement filtre « Tout »,
        // jamais juste après une carte du mix (pas de 2 promos de suite).
        // Les bandes personnes passent par la queue → cette règle reste vraie.
        if (discoveryBuilder != null && filter == 'all' && (i + 1) % 3 == 0 && !injectedQueue) {
          final idx = i;
          entries.add((c) => discoveryBuilder!(c, idx) ?? const SizedBox.shrink());
        }
      }
    }
    while (q < queue.length) { entries.add(queue[q++]); }
    return entries;
  }
}
