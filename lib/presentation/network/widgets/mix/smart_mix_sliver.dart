// lib/presentation/network/widgets/mix/smart_mix_sliver.dart
// Moteur du « Mix Intelligent » v2 :
//  - Placement ALÉATOIRE stable pendant le scroll (seed de session), remélangé au refresh.
//  - Cartes répétées jusqu'à 3× (SOS inclus), espacées, tailles compact/normal/grand.
//  - Vagues infinies : plus de "dump" en fin de liste → les cartes continuent à l'infini.
//  - 17 nouvelles cartes branchées sur des APIs gratuites (voir HubExternalApisService).
//  - 🎚️ Densité réglable (mixDensityProvider) + 🎲 reshuffle (mixReshuffleProvider).
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/models/hub_external_data.dart';
import 'package:thix_id/services/hub_external_apis_service.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
import '../../ent_kit.dart';
import 'mix_cards.dart';
import 'mix_bands.dart';
import 'mix_people_bands.dart';
import 'mix_service_cards.dart';
import 'mix_extra_bands.dart';
import 'mix_quick_sheet.dart';

typedef MixEntry = Widget Function(BuildContext);

/// Incrémenter pour forcer un nouveau mélange (pull-to-refresh, onglet, radar…).
final mixReshuffleProvider = StateProvider<int>((ref) => 0);

/// 🎚️ Densité de cartes : 0.25 (rares) → 0.85 (fréquentes). Persistée côté home.
final mixDensityProvider = StateProvider<double>((ref) => 0.6);

enum MixCardSize { compact, normal, large }

class MixCardSpec {
  final String id, hideKey;
  final int weight, max, gap;
  final bool recycle;
  final List<MixCardSize> sizes;
  const MixCardSpec(this.id, {
    required this.hideKey,
    this.weight = 8,
    this.max = 3,
    this.gap = 10,
    this.recycle = true,
    this.sizes = const [MixCardSize.normal, MixCardSize.normal, MixCardSize.compact, MixCardSize.large],
  });
}

class _MixSlot {
  final String id;
  final MixCardSize size;
  final int nth; // occurrence globale → varie le contenu (citation, pays, quiz…)
  const _MixSlot(this.id, this.size, this.nth);
}

/// Planificateur déterministe : même seed → même préfixe (stable pendant loadMore).
class _MixEngine {
  _MixEngine({required this.specs, required this.seed, this.density = 0.6});
  final List<MixCardSpec> specs;
  final int seed;
  final double density;

  List<_MixSlot?> plan(int n) {
    final rng = Random(seed);
    final counts = <String, int>{};
    final totals = <String, int>{};
    final last = <String, int>{};
    final out = List<_MixSlot?>.filled(n, null);
    List<MixCardSpec> eligible(int i) => specs
        .where((s) => (counts[s.id] ?? 0) < s.max && i - (last[s.id] ?? -1000) >= s.gap)
        .toList();
    for (var i = 0; i < n; i++) {
      if (i != 1 && rng.nextDouble() >= density) continue; // 1ère carte garantie tôt
      var ok = eligible(i);
      if (ok.isEmpty) {
        // Nouvelle vague : on recycle les cartes ambiantes (pas l'éditorial).
        var recycled = false;
        for (final s in specs) {
          if (s.recycle && (counts[s.id] ?? 0) >= s.max) {
            counts[s.id] = 0;
            recycled = true;
          }
        }
        if (!recycled) continue;
        ok = eligible(i);
        if (ok.isEmpty) continue;
      }
      final w = ok.fold<int>(0, (a, s) => a + s.weight);
      var r = rng.nextInt(w);
      var pick = ok.last;
      for (final s in ok) {
        r -= s.weight;
        if (r < 0) {
          pick = s;
          break;
        }
      }
      final nth = totals[pick.id] ?? 0;
      counts[pick.id] = (counts[pick.id] ?? 0) + 1;
      totals[pick.id] = nth + 1;
      last[pick.id] = i;
      out[i] = _MixSlot(pick.id, pick.sizes[rng.nextInt(pick.sizes.length)], nth);
    }
    return out;
  }
}

/// Cartes « ambiantes » : répétées (max 3/vague), dispersées, masquables.
/// Les hideKey existants (ext:*, svc:*) restent compatibles avec tes prefs.
List<MixCardSpec> _ambientSpecs(FeedPrefs prefs) {
  const all = <MixCardSpec>[
    MixCardSpec('weather', hideKey: 'ext:weather', weight: 13, sizes: [MixCardSize.normal]),
    MixCardSpec('matches', hideKey: 'ext:matches', weight: 12, sizes: [MixCardSize.normal]),
    MixCardSpec('quote', hideKey: 'amb:quote', weight: 12),
    MixCardSpec('sos', hideKey: 'svc:sos_alert', weight: 9, gap: 6, sizes: [MixCardSize.normal]),
    MixCardSpec('prayer', hideKey: 'ext:prayer', weight: 10, sizes: [MixCardSize.normal]),
    MixCardSpec('verse', hideKey: 'amb:verse', weight: 10),
    MixCardSpec('story', hideKey: 'amb:story', weight: 10, sizes: [MixCardSize.large, MixCardSize.normal]),
    MixCardSpec('country', hideKey: 'amb:country', weight: 10, sizes: [MixCardSize.large, MixCardSize.normal]),
    MixCardSpec('jobs', hideKey: 'amb:jobs', weight: 10),
    MixCardSpec('currency', hideKey: 'ext:currency', weight: 8, sizes: [MixCardSize.normal]),
    MixCardSpec('sun', hideKey: 'ext:sun', weight: 8, sizes: [MixCardSize.normal]),
    MixCardSpec('economy', hideKey: 'amb:economy', weight: 8),
    MixCardSpec('recipe', hideKey: 'ext:recipe', weight: 8, sizes: [MixCardSize.normal]),
    MixCardSpec('menu', hideKey: 'amb:menu', weight: 8),
    MixCardSpec('culture', hideKey: 'amb:culture', weight: 8),
    MixCardSpec('stats', hideKey: 'amb:stats', weight: 8),
    MixCardSpec('leaders', hideKey: 'amb:leaders', weight: 8, sizes: [MixCardSize.normal]),
    MixCardSpec('quiz', hideKey: 'amb:quiz', weight: 8),
    MixCardSpec('currency2', hideKey: 'amb:crypto', weight: 6),
    MixCardSpec('air', hideKey: 'amb:air', weight: 6),
    MixCardSpec('joke', hideKey: 'amb:joke', weight: 6),
    MixCardSpec('tech', hideKey: 'amb:tech', weight: 6),
    MixCardSpec('ephem', hideKey: 'ext:ephem', weight: 6, sizes: [MixCardSize.normal]),
    MixCardSpec('apod', hideKey: 'ext:apod', weight: 6, sizes: [MixCardSize.large, MixCardSize.normal]),
    MixCardSpec('media', hideKey: 'ext:media', weight: 6, sizes: [MixCardSize.normal]),
    MixCardSpec('holidays', hideKey: 'amb:holidays', weight: 5),
    MixCardSpec('iss', hideKey: 'amb:iss', weight: 5),
    MixCardSpec('quake', hideKey: 'ext:quake', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('money', hideKey: 'svc:money', weight: 6, sizes: [MixCardSize.normal]),
    MixCardSpec('vault', hideKey: 'svc:vault', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('authorities_local', hideKey: 'svc:authorities', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('country_local', hideKey: 'svc:country', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('thidia', hideKey: 'svc:thidia', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('sos_promo', hideKey: 'svc:sos', weight: 5, max: 2, sizes: [MixCardSize.normal]),
    MixCardSpec('biz', hideKey: 'svc:biz', weight: 5, sizes: [MixCardSize.normal]),
    MixCardSpec('afcon', hideKey: 'svc:afcon', weight: 4, max: 2, sizes: [MixCardSize.normal]),
    MixCardSpec('health', hideKey: 'ext:health', weight: 4, max: 2, sizes: [MixCardSize.normal]),
  ];
  return all.where((s) => !prefs.isHidden(s.hideKey)).toList();
}

class SmartMixSliver extends ConsumerWidget {
  final List<NetworkPost> posts;
  final List<NetworkConnection> suggestions;
  final String currentUserId;
  final Widget Function(BuildContext, NetworkPost, bool isFirst) postBuilder;
  final void Function(NetworkConnection) onConnect;
  final Widget emptyState;
  final Widget? Function(BuildContext, int)? discoveryBuilder;
  final List<NetworkConnection> talents;
  final List<NetworkConnection> friends;
  final void Function(String id)? onDismissPeople;
  final String peopleSeeAllRoute;

  const SmartMixSliver({
    super.key,
    required this.posts,
    required this.suggestions,
    required this.currentUserId,
    required this.postBuilder,
    required this.onConnect,
    required this.emptyState,
    this.discoveryBuilder,
    this.talents = const [],
    this.friends = const [],
    this.onDismissPeople,
    this.peopleSeeAllRoute = '/network/discover',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(mixFilterProvider);
    final src = ref.watch(hubMixSourcesProvider).valueOrNull ?? const HubMixSources();
    final prefs = ref.watch(feedPrefsProvider).valueOrNull ?? const FeedPrefs();
    final bump = ref.watch(mixReshuffleProvider);
    // Seed stable pendant le scroll ; change quand les sources sont re-fetchées
    // (pull-to-refresh invalide hubMixSourcesProvider → nouvelle instance → nouveau mélange).
    final seed = (identityHashCode(src) ^
            (posts.isNotEmpty ? posts.first.id.hashCode : 0) ^
            filter.hashCode ^
            (bump * 0x9E3779B1)) &
        0x7fffffff;
    final entries = _compose(filter, src, prefs, ref, seed);
    if (entries.isEmpty) return SliverToBoxAdapter(child: emptyState);
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (c, i) => RepaintBoundary(
        key: ValueKey('mix_${filter}_${seed}_$i'),
        child: entries[i](c),
      ),
    );
  }

  List<HubMixItem> _visible(List<HubMixItem> items, MixKind kind, FeedPrefs prefs) {
    if (prefs.isMuted(kind.name)) return const [];
    return items.where((e) => !prefs.isHidden(e.saveKey)).toList();
  }

  List<T> _turn<T>(List<T> l, int by) {
    if (l.length < 2) return l;
    final d = by % l.length;
    return [...l.skip(d), ...l.take(d)];
  }

  List<NetworkConnection> _peopleVisible(List<NetworkConnection> l, FeedPrefs prefs) =>
      l.where((u) => !prefs.isHidden('user:${u.id}')).toList();

  List<NetworkConnection> _slice(List<NetworkConnection> l, int slice, int size) =>
      l.skip(slice * size).take(size).toList();

  List<MixEntry> _compose(String filter, HubMixSources src, FeedPrefs prefs, WidgetRef ref, int seed) {
    final day = DateTime.now().day;

    // ── Sources éditoriales ──
    final market = _visible(src.market, MixKind.market, prefs);
    final info = _turn(_visible(src.info, MixKind.info, prefs), day);
    final events = _visible(src.events, MixKind.event, prefs);
    final formations = _visible(src.formations, MixKind.formation, prefs);
    final opps = _turn(_visible(src.opportunities, MixKind.opportunity, prefs), day);
    final polls = _visible(src.polls, MixKind.poll, prefs);
    final videos = _visible(src.videos, MixKind.video, prefs);

    var visPosts = posts.where((p) => !prefs.isHidden('post:${p.id}')).toList();
    if (filter == 'videos') {
      visPosts = visPosts.where((p) => p.hasVideos && p.videoUrls.isNotEmpty).toList();
    }

    // ── Personnes ──
    final friendPool = _peopleVisible(friends.isNotEmpty ? friends : suggestions, prefs);
    final friendIds = friendPool.map((u) => u.id).toSet();
    final talentPool = _peopleVisible(talents, prefs).where((t) => !friendIds.contains(t.id)).toList();

    // ── Services internes (données Supabase existantes) ──
    final vault = ref.watch(mixVaultStatsProvider).valueOrNull;
    final wallet = ref.watch(mixWalletProvider).valueOrNull;
    final authorities = ref.watch(mixAuthoritiesProvider).valueOrNull ?? const [];
    final thidia = ref.watch(mixThidiaVideosProvider).valueOrNull ?? const [];

    MixEntry card(HubMixItem it) => (c) => switch (it.kind) {
          MixKind.market => MixMarketCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
          MixKind.info => MixInfoCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
          MixKind.event || MixKind.formation => MixEventCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
          MixKind.opportunity => MixOpportunityCard(item: it, onOpen: () => showMixQuickSheet(c, it)),
          MixKind.poll => MixPollCard(item: it),
          MixKind.video => const SizedBox.shrink(),
        };

    final queue = <MixEntry>[];
    void addCard(HubMixItem? it) {
      if (it != null) queue.add(card(it));
    }

    HubMixItem? at(List<HubMixItem> l, int i) => i < l.length ? l[i] : null;

    MixEntry reels(int band) => (c) => MixReelsBand(posts: visPosts, thidia: videos, offset: band * 8);

    MixEntry sugg(int slice) => (c) {
          final users = _slice(suggestions, slice, 6);
          if (users.isEmpty) return const SizedBox.shrink();
          return MixSuggestionsBand(users: users, onConnect: onConnect, onOpenProfile: (id) => c.push('/network/profile/$id'));
        };

    MixEntry talentBand(int slice) => (c) {
          final users = _slice(talentPool, slice, 8);
          if (users.isEmpty) return const SizedBox.shrink();
          return MixTalentsBand(
            users: users,
            onConnect: onConnect,
            onOpenProfile: (id) => c.push('/network/profile/$id'),
            onDismiss: onDismissPeople,
            onSeeAll: () => c.push(peopleSeeAllRoute),
          );
        };

    MixEntry friendBand(int slice) => (c) {
          final users = _slice(friendPool, slice, 8);
          if (users.isEmpty) return const SizedBox.shrink();
          return MixFriendSuggestionsBand(
            users: users,
            onConnect: onConnect,
            onOpenProfile: (id) => c.push('/network/profile/$id'),
            onDismiss: onDismissPeople,
            onSeeAll: () => c.push(peopleSeeAllRoute),
          );
        };

    MixEntry carousel(String title, IconData icon, Color color, List<HubMixItem> items, String route) =>
        (c) => MixCarouselBand(title: title, icon: icon, color: color, items: items, onOpen: (it) => showMixQuickSheet(c, it), seeAllRoute: route);

    void hide(String key) => ref.read(feedPrefsProvider.notifier).hide(key);

    // ── Constructeur des cartes ambiantes (existantes + nouvelles) ──
    MixEntry ambient(_MixSlot s) {
      final sz = s.size;
      final n = s.nth;
      switch (s.id) {
        case 'weather': return (c) => const MixWeatherCard();
        case 'currency': return (c) => MixCurrencyCard(onDismiss: () => hide('ext:currency'));
        case 'matches': return (c) => MixMatchesStrip(onDismiss: () => hide('ext:matches'));
        case 'prayer': return (c) => MixPrayerCard(onDismiss: () => hide('ext:prayer'));
        case 'health': return (c) => MixHealthCard(onDismiss: () => hide('ext:health'));
        case 'sun': return (c) => MixSunCard(onDismiss: () => hide('ext:sun'));
        case 'recipe': return (c) => MixRecipeCard(onDismiss: () => hide('ext:recipe'));
        case 'ephem': return (c) => MixEphemerisCard(onDismiss: () => hide('ext:ephem'));
        case 'quake': return (c) => MixEarthquakeCard(onDismiss: () => hide('ext:quake'));
        case 'apod': return (c) => MixNasaApodCard(onDismiss: () => hide('ext:apod'));
        case 'media': return (c) => MixTrendingMediaStrip(onDismiss: () => hide('ext:media'));
        case 'sos': return (c) => MixSosAlertCard(onHide: () => hide('svc:sos_alert'));
        case 'sos_promo': return (c) => MixSosPromoCard(onHide: () => hide('svc:sos'));
        case 'country_local': return (c) => MixCountryCard(country: mixCountryOfDay(), onHide: () => hide('svc:country'));
        case 'vault': return (c) => MixVaultCard(stats: vault, onHide: () => hide('svc:vault'));
        case 'authorities_local': return (c) => MixAuthoritiesBand(authorities: authorities, onHide: () => hide('svc:authorities'));
        case 'money': return (c) => MixMoneyCard(wallet: wallet, onHide: () => hide('svc:money'));
        case 'thidia': return (c) => MixThidiaVideosBand(videos: thidia, onHide: () => hide('svc:thidia'));
        case 'afcon': return (c) => MixAfconCard(onHide: () => hide('svc:afcon'));
        case 'biz': return (c) => MixOpportunitiesLinkCard(onHide: () => hide('svc:biz'));
        case 'economy': return (c) => MixEconomyDynamicCard(size: sz, onDismiss: () => hide('amb:economy'));
        case 'quote': return (c) => MixQuoteCard(size: sz, variant: n, onDismiss: () => hide('amb:quote'));
        case 'verse': return (c) => MixVerseOfDayCard(size: sz, onDismiss: () => hide('amb:verse'));
        case 'story': return (c) => MixStoryCard(size: sz, variant: n, onDismiss: () => hide('amb:story'));
        case 'country': return (c) => MixDiscoverCountryCard(size: sz, variant: n, onDismiss: () => hide('amb:country'));
        case 'culture': return (c) => MixCultureCard(size: sz, variant: n, onDismiss: () => hide('amb:culture'));
        case 'stats': return (c) => MixCountryStatsCard(size: sz, onDismiss: () => hide('amb:stats'));
        case 'leaders': return (c) => MixWorldLeadersBand(size: sz, onDismiss: () => hide('amb:leaders'));
        case 'jobs': return (c) => MixRemoteJobsCard(size: sz, variant: n, onDismiss: () => hide('amb:jobs'));
        case 'menu': return (c) => MixMenuOfDayCard(size: sz, onDismiss: () => hide('amb:menu'));
        case 'air': return (c) => MixAirQualityCard(size: sz, onDismiss: () => hide('amb:air'));
        case 'holidays': return (c) => MixHolidaysCard(size: sz, onDismiss: () => hide('amb:holidays'));
        case 'quiz': return (c) => MixQuizCard(size: sz, variant: n, onDismiss: () => hide('amb:quiz'));
        case 'joke': return (c) => MixJokeCard(size: sz, variant: n, onDismiss: () => hide('amb:joke'));
        case 'iss': return (c) => MixIssCard(size: sz, onDismiss: () => hide('amb:iss'));
        case 'currency2': return (c) => MixCryptoCard(size: sz, onDismiss: () => hide('amb:crypto'));
        case 'tech': return (c) => MixTechNewsCard(size: sz, variant: n, onDismiss: () => hide('amb:tech'));
      }
      return (c) => const SizedBox.shrink();
    }

    // ── File ÉDITORIALE (finie) : cartes, carrousels, personnes, reels ──
    if (filter == 'all') {
      queue.add(friendBand(0));
      addCard(at(info, 0));
      queue.add(reels(0));
      queue.add(talentBand(0));
      if (market.length >= 3) {
        queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      } else {
        addCard(at(market, 0));
      }
      addCard(at(opps, 0));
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
      queue.add(friendBand(1));
      addCard(at(market, 1));
      addCard(at(events, 1));
      addCard(at(polls, 1));
      addCard(at(formations, 1));
      queue.add((c) => const MixOpportunitiesHeroBand());
      queue.add((c) => const MixOpportunitiesStripBand(limit: 5));
      queue.add(talentBand(1));
      queue.add((c) => const MixOpportunitiesGridBand());
      for (var i = 2; i < info.length || i < opps.length || i < market.length || i < events.length; i++) {
        addCard(at(info, i));
        addCard(at(opps, i));
        addCard(at(market, i));
        addCard(at(events, i));
        if (i % 4 == 3) queue.add(reels(i ~/ 4 + 1));
        if (i % 6 == 5) queue.add(talentBand(1 + i ~/ 6));
      }
    } else if (filter == 'news') {
      for (final it in info) {
        addCard(it);
      }
      addCard(at(polls, 0));
    } else if (filter == 'market') {
      if (!prefs.isHidden('ext:currency')) queue.add((c) => MixCurrencyCard(onDismiss: () => hide('ext:currency')));
      if (market.length >= 3) {
        queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      }
      for (final it in market) {
        addCard(it);
      }
      if (!prefs.isHidden('svc:money')) queue.add((c) => MixMoneyCard(wallet: wallet, onHide: () => hide('svc:money')));
      queue.add((c) => const MixOpportunitiesHeroBand());
    } else if (filter == 'opps') {
      for (final it in opps) {
        addCard(it);
      }
      queue.add(sugg(0));
      queue.add((c) => const MixOpportunitiesHeroBand());
      queue.add((c) => const MixOpportunitiesStripBand(limit: 5));
      queue.add((c) => const MixOpportunitiesGridBand());
    } else if (filter == 'learning') {
      final learn = [...events, ...formations];
      if (learn.length >= 3) {
        queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      }
      for (final it in learn) {
        addCard(it);
      }
    } else if (filter == 'videos') {
      queue.add(reels(0));
      if (!prefs.isHidden('svc:thidia')) {
        queue.add((c) => MixThidiaVideosBand(videos: thidia, onHide: () => hide('svc:thidia')));
      }
      if (videos.length + visPosts.length > 8) queue.add(reels(1));
    }

    // ── Injection : éditorial (fini) + ambiant (infini, aléatoire, jusqu'à 3×) ──
    final includePosts = filter == 'all' || filter == 'news' || filter == 'videos';
    final entries = <MixEntry>[];
    if (includePosts && visPosts.isNotEmpty) {
      final specs = <MixCardSpec>[
        if (queue.isNotEmpty)
          MixCardSpec('editorial', hideKey: '', weight: 46, max: queue.length, gap: 1, recycle: false, sizes: const [MixCardSize.normal]),
        ..._ambientSpecs(prefs),
      ];
      // 🎚️ Densité pilotée par le slider (persistée côté home).
      final baseDensity = ref.watch(mixDensityProvider);
      final plan = _MixEngine(
        specs: specs,
        seed: seed,
        density: filter == 'videos' ? (baseDensity * 0.75) : baseDensity,
      ).plan(visPosts.length);
      var q = 0;
      for (var i = 0; i < visPosts.length; i++) {
        final p = visPosts[i];
        final first = entries.isEmpty;
        entries.add((c) => postBuilder(c, p, first));
        final slot = plan[i];
        if (slot != null) {
          if (slot.id == 'editorial') {
            if (q < queue.length) entries.add(queue[q++]);
          } else {
            entries.add(ambient(slot));
          }
        } else if (discoveryBuilder != null && filter == 'all' && (i + 1) % 3 == 0) {
          entries.add((c) => discoveryBuilder!(c, i) ?? const SizedBox.shrink());
        }
      }
      // ❌ Plus de dump du reste de la file : les cartes ambiantes continuent à l'infini.
    } else {
      entries.addAll(queue); // onglets-listing (market/opps/learning) ou fallback sans posts
    }
    return entries;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PROVIDERS des nouvelles cartes (autoDispose → légers)
// ═══════════════════════════════════════════════════════════════════════════
final _extSvcProvider = Provider<HubExternalApisService>((ref) {
  ref.watch(mixReshuffleProvider); // 🎲 bump → nouvelle instance → toutes les cartes refetch
  return HubExternalApisService();
});

final _geoProvider = FutureProvider.autoDispose<HubGeoSpot?>((ref) => ref.watch(_extSvcProvider).fetchGeo());
final _quoteProvider = FutureProvider.autoDispose.family<HubQuote?, int>((ref, v) => ref.watch(_extSvcProvider).fetchQuote(variant: v % 4));
final _verseProvider = FutureProvider.autoDispose<HubVerse?>((ref) => ref.watch(_extSvcProvider).fetchVerseOfTheDay());
final _storyProvider = FutureProvider.autoDispose.family<HubStory?, int>((ref, v) => ref.watch(_extSvcProvider).fetchRandomStory(variant: v % 4));
final _countryPickProvider = FutureProvider.autoDispose.family<HubCountryInfo?, int>((ref, v) => ref.watch(_extSvcProvider).fetchCountryOfDay(variant: v % 5));
final _cultureProvider = FutureProvider.autoDispose.family<HubStory?, String>((ref, name) => ref.watch(_extSvcProvider).fetchCountryCulture(name));
final _statsProvider = FutureProvider.autoDispose.family<List<HubCountryStat>, String>((ref, cc) => ref.watch(_extSvcProvider).fetchCountryStats(cc));
final _leadersProvider = FutureProvider.autoDispose<List<HubWorldLeader>>((ref) => ref.watch(_extSvcProvider).fetchWorldLeaders());
final _jobsProvider = FutureProvider.autoDispose<List<HubRemoteJob>>((ref) => ref.watch(_extSvcProvider).fetchRemoteJobs());
final _menuProvider = FutureProvider.autoDispose<List<HubExternalCard>>((ref) => ref.watch(_extSvcProvider).fetchMenuOfTheDay());
final _airProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final g = await ref.watch(_geoProvider.future);
  if (g == null) return null;
  return ref.watch(_extSvcProvider).fetchAirQuality(lat: g.lat, lng: g.lng);
});
final _holidaysProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, cc) => ref.watch(_extSvcProvider).fetchNextHolidays(cc));
final _quizProvider = FutureProvider.autoDispose.family<HubQuiz?, int>((ref, v) => ref.watch(_extSvcProvider).fetchQuiz(variant: v % 4));
final _jokeProvider = FutureProvider.autoDispose.family<String?, int>((ref, v) => ref.watch(_extSvcProvider).fetchJoke(variant: v % 4));
final _issProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) => ref.watch(_extSvcProvider).fetchIssPosition());
final _cryptoProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) => ref.watch(_extSvcProvider).fetchCryptoPrices());
final _techProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) => ref.watch(_extSvcProvider).fetchTechHeadlines());
final _econDynProvider = FutureProvider.autoDispose<List<HubEconomyIndicator>>((ref) async {
  final g = await ref.watch(_geoProvider.future);
  final cc = (g != null && g.countryCode.isNotEmpty) ? g.countryCode : 'CD';
  return ref.watch(_extSvcProvider).fetchEconomy(cc);
});

void _launch(String? url) {
  if (url == null || url.isEmpty) return;
  launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

Widget _cardLoading() => const SizedBox(height: 36,
    child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))));

// ═══════════════════════════════════════════════════════════════════════════
// COQUILLE COMMUNE (header icône + titre + source + fermer, 3 tailles)
// ═══════════════════════════════════════════════════════════════════════════
class _ApiShell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, source;
  final MixCardSize size;
  final VoidCallback? onDismiss, onTap;
  final Widget child;
  const _ApiShell({required this.icon, required this.color, required this.title,
    required this.source, required this.child, this.size = MixCardSize.normal,
    this.onDismiss, this.onTap});

  @override
  Widget build(BuildContext context) {
    final small = size == MixCardSize.compact;
    final big = size == MixCardSize.large;
    final pad = small ? 10.0 : (big ? 16.0 : 12.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: .18)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Icon(icon, color: color, size: small ? 16 : 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: small ? 13 : 15))),
              Text(source, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
              if (onDismiss != null)
                GestureDetector(onTap: onDismiss,
                    child: Padding(padding: const EdgeInsets.only(left: 8),
                        child: Icon(Icons.close, size: 16, color: Colors.grey.shade500))),
            ]),
            SizedBox(height: small ? 6 : 10),
            child,
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// NOUVELLES CARTES (APIs gratuites, aucune donnée codée en dur)
// ═══════════════════════════════════════════════════════════════════════════

class MixQuoteCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixQuoteCard({super.key, this.size = MixCardSize.normal, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_quoteProvider(variant));
    return a.when(
      loading: () => _ApiShell(icon: Icons.format_quote_rounded, color: Colors.deepPurple,
          title: 'Citation', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (q) => q == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.format_quote_rounded, color: Colors.deepPurple,
        title: 'Citation', source: q.source, size: size, onDismiss: onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('« ${q.text} »', style: TextStyle(fontStyle: FontStyle.italic,
              fontSize: size == MixCardSize.large ? 18 : 14)),
          const SizedBox(height: 6),
          Text('— ${q.author}', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class MixVerseOfDayCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixVerseOfDayCard({super.key, this.size = MixCardSize.normal, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_verseProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.menu_book_rounded, color: Colors.indigo,
          title: 'Verset du jour', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (v) => v == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.menu_book_rounded, color: Colors.indigo,
        title: 'Verset du jour', source: v.source, size: size, onDismiss: onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v.text, style: TextStyle(fontSize: size == MixCardSize.large ? 17 : 14)),
          const SizedBox(height: 6),
          Text(v.reference, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.indigo)),
        ]),
      ),
    );
  }
}

class MixStoryCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixStoryCard({super.key, this.size = MixCardSize.large, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_storyProvider(variant));
    return a.when(
      loading: () => _ApiShell(icon: Icons.auto_stories_rounded, color: Colors.teal,
          title: 'Conte & découverte', source: 'Wikipédia', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (s) => s == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.auto_stories_rounded, color: Colors.teal,
        title: 'Conte & découverte', source: 'Wikipédia FR', size: size,
        onDismiss: onDismiss, onTap: () => _launch(s.url),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (size == MixCardSize.large && s.imageUrl != null) ...[
            ClipRRect(borderRadius: BorderRadius.circular(12),
                child: Image.network(s.imageUrl!, height: 150, width: double.infinity,
                    fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
            const SizedBox(height: 8),
          ],
          Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text(s.extract, maxLines: size == MixCardSize.compact ? 2 : (size == MixCardSize.large ? 6 : 4),
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

class MixDiscoverCountryCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixDiscoverCountryCard({super.key, this.size = MixCardSize.large, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_countryPickProvider(variant));
    return a.when(
      loading: () => _ApiShell(icon: Icons.public_rounded, color: Colors.blue,
          title: 'Découvrir un pays', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (p) => p == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.public_rounded, color: Colors.blue,
        title: 'Découvrir un pays', source: 'REST Countries', size: size, onDismiss: onDismiss,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Image.network(p.flagUrl, width: 72, height: 48, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(width: 72, height: 48))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nameFr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('${p.capital} · ${p.region}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 4),
            Text('👥 ${(p.population / 1e6).toStringAsFixed(1)} M · 🗣 ${p.languages.take(2).join(', ')}',
                style: const TextStyle(fontSize: 12)),
            if (size != MixCardSize.compact && p.currencies.isNotEmpty)
              Text('💰 ${p.currencies.join(', ')}', style: const TextStyle(fontSize: 12)),
          ])),
        ]),
      ),
    );
  }
}

class MixCultureCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixCultureCard({super.key, this.size = MixCardSize.normal, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final country = ref.watch(_countryPickProvider(variant)).valueOrNull;
    if (country == null) return const SizedBox.shrink();
    final a = ref.watch(_cultureProvider(country.nameFr));
    return a.when(
      loading: () => _ApiShell(icon: Icons.theater_comedy_rounded, color: Colors.orange,
          title: 'Culture · ${country.nameFr}', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (s) => s == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.theater_comedy_rounded, color: Colors.orange,
        title: 'Culture · ${country.nameFr}', source: 'Wikipédia', size: size,
        onDismiss: onDismiss, onTap: () => _launch(s.url),
        child: Text(s.extract, maxLines: size == MixCardSize.large ? 8 : 4, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class MixCountryStatsCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixCountryStatsCard({super.key, this.size = MixCardSize.normal, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final geo = ref.watch(_geoProvider).valueOrNull;
    final cc = (geo != null && geo.countryCode.isNotEmpty) ? geo.countryCode : 'CD';
    final a = ref.watch(_statsProvider(cc));
    return a.when(
      loading: () => _ApiShell(icon: Icons.query_stats_rounded, color: Colors.green,
          title: 'Statistiques · ${geo?.country ?? cc}', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) => l.isEmpty ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.query_stats_rounded, color: Colors.green,
        title: 'Statistiques · ${geo?.country ?? cc}', source: 'Banque mondiale',
        size: size, onDismiss: onDismiss,
        child: Wrap(spacing: 8, runSpacing: 8, children: l.map((s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: Colors.green.withValues(alpha: .08), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(s.label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            Text(s.value, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${s.year}', style: TextStyle(fontSize: 9, color: Colors.grey.shade500)),
          ]),
        )).toList()),
      ),
    );
  }
}

class MixWorldLeadersBand extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixWorldLeadersBand({super.key, this.size = MixCardSize.normal, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_leadersProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.account_balance_rounded, color: Colors.blueGrey,
          title: 'Hautes autorités · Monde', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) => l.isEmpty ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.account_balance_rounded, color: Colors.blueGrey,
        title: 'Hautes autorités · Monde', source: 'Wikidata', size: size, onDismiss: onDismiss,
        child: SizedBox(height: 132, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: l.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) {
            final p = l[i];
            return SizedBox(width: 112, child: Column(children: [
              CircleAvatar(radius: 26,
                  backgroundImage: p.imageUrl != null ? NetworkImage(p.imageUrl!) : null,
                  child: p.imageUrl == null ? const Icon(Icons.person) : null),
              const SizedBox(height: 4),
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              Text(p.role, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (p.flagUrl != null)
                  Image.network(p.flagUrl!, width: 16, height: 11,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                const SizedBox(width: 4),
                Flexible(child: Text(p.country, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))),
              ]),
            ]));
          },
        )),
      ),
    );
  }
}

class MixRemoteJobsCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixRemoteJobsCard({super.key, this.size = MixCardSize.normal, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_jobsProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.work_rounded, color: Colors.deepOrange,
          title: 'Opportunités · Remote', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) {
        if (l.isEmpty) return const SizedBox.shrink();
        final take = size == MixCardSize.large ? 5 : 3;
        final start = (variant * take) % l.length;
        final slice = [...l.skip(start), ...l.take(start)].take(take).toList();
        return _ApiShell(
          icon: Icons.work_rounded, color: Colors.deepOrange,
          title: 'Opportunités · Remote', source: slice.first.source, size: size, onDismiss: onDismiss,
          child: Column(children: slice.map((j) => ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            leading: j.logoUrl != null && j.logoUrl!.isNotEmpty
                ? CircleAvatar(backgroundImage: NetworkImage(j.logoUrl!))
                : const CircleAvatar(child: Icon(Icons.work_outline)),
            title: Text(j.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text('${j.company} · ${j.location} · via ${j.source}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
            onTap: () => _launch(j.url),
          )).toList()),
        );
      },
    );
  }
}

class MixMenuOfDayCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixMenuOfDayCard({super.key, this.size = MixCardSize.normal, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_menuProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.restaurant_menu_rounded, color: Colors.redAccent,
          title: 'Menu du jour', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) => l.isEmpty ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.restaurant_menu_rounded, color: Colors.redAccent,
        title: 'Menu du jour', source: 'TheMealDB', size: size, onDismiss: onDismiss,
        child: Row(children: l.map((m) => Expanded(child: GestureDetector(
          onTap: () => _launch(m.ctaRoute),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Column(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10),
                child: Image.network(m.imageUrl ?? '', height: 70, width: double.infinity,
                    fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(height: 70, color: Colors.grey.shade200))),
            const SizedBox(height: 4),
            Text(m.title, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ])),
        ))).toList()),
      ),
    );
  }
}

class MixAirQualityCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixAirQualityCard({super.key, this.size = MixCardSize.compact, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_airProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.air_rounded, color: Colors.cyan,
          title: "Qualité de l'air", source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (m) {
        if (m == null || m['aqi'] == null) return const SizedBox.shrink();
        final aqi = (m['aqi'] as num).round();
        final label = aqi <= 20 ? 'Bon' : aqi <= 40 ? 'Moyen' : aqi <= 60 ? 'Dégradé' : 'Mauvais';
        final col = aqi <= 20 ? Colors.green : aqi <= 40 ? Colors.orange : Colors.red;
        return _ApiShell(
          icon: Icons.air_rounded, color: Colors.cyan,
          title: "Qualité de l'air", source: 'Open-Meteo', size: size, onDismiss: onDismiss,
          child: Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: col.withValues(alpha: .15), borderRadius: BorderRadius.circular(8)),
                child: Text('AQI $aqi · $label', style: TextStyle(fontWeight: FontWeight.w700, color: col))),
            const SizedBox(width: 10),
            Expanded(child: Text('PM2.5 ${m['pm25']} · PM10 ${m['pm10']} µg/m³',
                style: const TextStyle(fontSize: 12))),
          ]),
        );
      },
    );
  }
}

class MixHolidaysCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixHolidaysCard({super.key, this.size = MixCardSize.compact, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final geo = ref.watch(_geoProvider).valueOrNull;
    final cc = (geo != null && geo.countryCode.isNotEmpty) ? geo.countryCode : 'CD';
    final a = ref.watch(_holidaysProvider(cc));
    return a.when(
      loading: () => _ApiShell(icon: Icons.celebration_rounded, color: Colors.pink,
          title: 'Prochains jours fériés', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) => l.isEmpty ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.celebration_rounded, color: Colors.pink,
        title: 'Prochains jours fériés', source: 'Nager.Date', size: size, onDismiss: onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: l.map((h) => Padding(padding: const EdgeInsets.only(bottom: 3),
                child: Text('📅 ${h['date']} · ${h['localName']} (${h['cc']})',
                    style: const TextStyle(fontSize: 13)))).toList()),
      ),
    );
  }
}

class MixQuizCard extends ConsumerStatefulWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixQuizCard({super.key, this.size = MixCardSize.normal, this.variant = 0, this.onDismiss});
  @override
  ConsumerState<MixQuizCard> createState() => _MixQuizCardState();
}

class _MixQuizCardState extends ConsumerState<MixQuizCard> {
  String? _picked;
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(_quizProvider(widget.variant));
    return a.when(
      loading: () => _ApiShell(icon: Icons.quiz_rounded, color: Colors.amber,
          title: 'Quiz', source: '…', size: widget.size, onDismiss: widget.onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (q) => q == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.quiz_rounded, color: Colors.amber,
        title: 'Quiz', source: 'OpenTDB', size: widget.size, onDismiss: widget.onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(q.question, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...q.answers.map((ans) {
            final ok = ans == q.correctAnswer;
            final sel = _picked == ans;
            return Padding(padding: const EdgeInsets.only(bottom: 6), child: GestureDetector(
              onTap: () => setState(() => _picked = ans),
              child: Container(width: double.infinity, padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                  color: _picked == null ? Colors.grey.withValues(alpha: .08)
                      : ok ? Colors.green.withValues(alpha: .2)
                      : sel ? Colors.red.withValues(alpha: .2) : Colors.grey.withValues(alpha: .05),
                  border: Border.all(color: _picked != null && ok ? Colors.green : Colors.transparent)),
                child: Text(ans, style: const TextStyle(fontSize: 13))),
            ));
          }),
        ]),
      ),
    );
  }
}

class MixJokeCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixJokeCard({super.key, this.size = MixCardSize.compact, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_jokeProvider(variant));
    return a.when(
      loading: () => _ApiShell(icon: Icons.sentiment_very_satisfied_rounded, color: Colors.amber,
          title: 'Blague', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (j) => j == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.sentiment_very_satisfied_rounded, color: Colors.amber,
        title: 'Blague', source: 'JokeAPI', size: size, onDismiss: onDismiss,
        child: Text(j, style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}

class MixIssCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixIssCard({super.key, this.size = MixCardSize.compact, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_issProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.rocket_launch_rounded, color: Colors.blueGrey,
          title: 'ISS en direct', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (m) => m == null ? const SizedBox.shrink() : _ApiShell(
        icon: Icons.rocket_launch_rounded, color: Colors.blueGrey,
        title: 'ISS en direct', source: 'wheretheiss.at', size: size, onDismiss: onDismiss,
        child: Text('🛰 Lat ${(m['lat'] as num).toStringAsFixed(2)}, Lon ${(m['lng'] as num).toStringAsFixed(2)}'
            ' · ${(m['vel'] as num).round()} km/h · alt ${(m['alt'] as num).round()} km',
            style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}

class MixCryptoCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixCryptoCard({super.key, this.size = MixCardSize.compact, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_cryptoProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.currency_bitcoin_rounded, color: Colors.amber,
          title: 'Crypto', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (m) {
        if (m == null) return const SizedBox.shrink();
        Widget row(String id, String sym) {
          final d = m[id];
          if (d is! Map) return const SizedBox.shrink();
          final ch = (d['usd_24h_change'] as num?)?.toDouble() ?? 0;
          return Padding(padding: const EdgeInsets.only(bottom: 2), child: Row(children: [
            SizedBox(width: 44, child: Text(sym, style: const TextStyle(fontWeight: FontWeight.w800))),
            Text('${d['usd']} \$', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            Text('${ch >= 0 ? '+' : ''}${ch.toStringAsFixed(1)} %',
                style: TextStyle(fontSize: 12, color: ch >= 0 ? Colors.green : Colors.red)),
          ]));
        }
        return _ApiShell(
          icon: Icons.currency_bitcoin_rounded, color: Colors.amber,
          title: 'Crypto', source: 'CoinGecko', size: size, onDismiss: onDismiss,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [row('bitcoin', 'BTC'), row('ethereum', 'ETH'), row('solana', 'SOL')]),
        );
      },
    );
  }
}

class MixTechNewsCard extends ConsumerWidget {
  final MixCardSize size; final int variant; final VoidCallback? onDismiss;
  const MixTechNewsCard({super.key, this.size = MixCardSize.normal, this.variant = 0, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(_techProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.memory_rounded, color: Colors.deepPurple,
          title: 'Tech · À la une', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) {
        if (l.isEmpty) return const SizedBox.shrink();
        final start = (variant * 2) % l.length;
        final slice = [...l.skip(start), ...l.take(start)].take(4).toList();
        return _ApiShell(
          icon: Icons.memory_rounded, color: Colors.deepPurple,
          title: 'Tech · À la une', source: 'Hacker News', size: size, onDismiss: onDismiss,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: slice.map((m) => GestureDetector(
                onTap: () => _launch(m['url']?.toString()),
                child: Padding(padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• ${m['title']} (${m['score']} pts)',
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
              )).toList()),
        );
      },
    );
  }
}

/// Économie DYNAMIQUE : pays détecté (IP) au lieu de 'CD' codé en dur,
/// dernières valeurs non vides (mrnev=1) avec l'année réelle → fin du "0.0 %".
class MixEconomyDynamicCard extends ConsumerWidget {
  final MixCardSize size; final VoidCallback? onDismiss;
  const MixEconomyDynamicCard({super.key, this.size = MixCardSize.normal, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_geoProvider); // rebuild quand la géo arrive
    final a = ref.watch(_econDynProvider);
    return a.when(
      loading: () => _ApiShell(icon: Icons.trending_up_rounded, color: Colors.blue,
          title: 'Économie', source: '…', size: size, onDismiss: onDismiss, child: _cardLoading()),
      error: (_, __) => const SizedBox.shrink(),
      data: (l) {
        if (l.isEmpty) return const SizedBox.shrink();
        final country = l.first.countryName;
        String fmt(HubEconomyIndicator e) {
          if (e.indicator == 'gdp') {
            return e.value >= 1e12 ? '${(e.value / 1e12).toStringAsFixed(1)} Bn \$'
                : '${(e.value / 1e9).toStringAsFixed(1)} Md \$';
          }
          return '${e.value.toStringAsFixed(1)} %';
        }
        String label(String k) => k == 'gdp' ? 'PIB' : k == 'inflation' ? 'Inflation' : 'Croissance';
        return _ApiShell(
          icon: Icons.trending_up_rounded, color: Colors.blue,
          title: 'Économie · $country', source: 'Banque mondiale', size: size, onDismiss: onDismiss,
          child: Row(children: l.map((e) => Expanded(child: Column(children: [
            Text('${label(e.indicator)} ${e.year}',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            const SizedBox(height: 2),
            Text(fmt(e), style: TextStyle(fontWeight: FontWeight.w800,
                fontSize: size == MixCardSize.large ? 18 : 15)),
          ]))).toList()),
        );
      },
    );
  }
}
