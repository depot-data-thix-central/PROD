// lib/presentation/network/widgets/mix/smart_mix_sliver.dart
// Moteur du « Mix Intelligent » : éditorial, personnes, services, APIs externes.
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
import 'mix_people_bands.dart';
import 'mix_service_cards.dart';
import 'mix_extra_bands.dart';
import 'mix_quick_sheet.dart';

typedef MixEntry = Widget Function(BuildContext);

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
    final entries = _compose(filter, src, prefs, ref);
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

  List<T> _turn<T>(List<T> l, int by) {
    if (l.length < 2) return l;
    final d = by % l.length;
    return [...l.skip(d), ...l.take(d)];
  }

  List<NetworkConnection> _peopleVisible(List<NetworkConnection> l, FeedPrefs prefs) =>
      l.where((u) => !prefs.isHidden('user:${u.id}')).toList();

  List<NetworkConnection> _slice(List<NetworkConnection> l, int slice, int size) =>
      l.skip(slice * size).take(size).toList();

  List<MixEntry> _compose(String filter, HubMixSources src, FeedPrefs prefs, WidgetRef ref) {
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

    // ── Services internes ──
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

    // ── Cartes services (rotation quotidienne) ──
    final services = _turn(
      <(String, MixEntry)>[
        ('svc:sos', (c) => MixSosPromoCard(onHide: () => hide('svc:sos'))),
        ('svc:country', (c) => MixCountryCard(country: mixCountryOfDay(), onHide: () => hide('svc:country'))),
        ('svc:vault', (c) => MixVaultCard(stats: vault, onHide: () => hide('svc:vault'))),
        ('svc:authorities', (c) => MixAuthoritiesBand(authorities: authorities, onHide: () => hide('svc:authorities'))),
        ('svc:money', (c) => MixMoneyCard(wallet: wallet, onHide: () => hide('svc:money'))),
        ('svc:thidia', (c) => MixThidiaVideosBand(videos: thidia, onHide: () => hide('svc:thidia'))),
        ('svc:afcon', (c) => MixAfconCard(onHide: () => hide('svc:afcon'))),
        ('svc:sos_alert', (c) => MixSosAlertCard(onHide: () => hide('svc:sos_alert'))),
        ('svc:biz', (c) => MixOpportunitiesLinkCard(onHide: () => hide('svc:biz'))),
      ].where((s) => !prefs.isHidden(s.$1)).toList(),
      day,
    );
    var svcIdx = 0;
    void addSvc() {
      if (services.isEmpty) return;
      queue.add(services[svcIdx++ % services.length].$2);
    }

    // ── APIs externes (rotation quotidienne) ──
    final externals = _turn(
      <(String, MixEntry)>[
        ('ext:prayer', (c) => MixPrayerCard(onDismiss: () => hide('ext:prayer'))),
        ('ext:health', (c) => MixHealthCard(onDismiss: () => hide('ext:health'))),
        ('ext:economy', (c) => MixEconomyCard(onDismiss: () => hide('ext:economy'))),
        ('ext:sun', (c) => MixSunCard(onDismiss: () => hide('ext:sun'))),
        ('ext:recipe', (c) => MixRecipeCard(onDismiss: () => hide('ext:recipe'))),
        ('ext:ephem', (c) => MixEphemerisCard(onDismiss: () => hide('ext:ephem'))),
        ('ext:quake', (c) => MixEarthquakeCard(onDismiss: () => hide('ext:quake'))),
        ('ext:apod', (c) => MixNasaApodCard(onDismiss: () => hide('ext:apod'))),
        ('ext:media', (c) => MixTrendingMediaStrip(onDismiss: () => hide('ext:media'))),
      ].where((e) => !prefs.isHidden(e.$1)).toList(),
      day * 3,
    );
    var extIdx = 0;
    void addExt() {
      // Chaque carte externe n'apparaît qu'une fois.
      if (extIdx < externals.length) queue.add(externals[extIdx++].$2);
    }

    void addCurrency() {
      if (!prefs.isHidden('ext:currency')) queue.add((c) => MixCurrencyCard(onDismiss: () => hide('ext:currency')));
    }

    void addMatches() {
      if (!prefs.isHidden('ext:matches')) queue.add((c) => MixMatchesStrip(onDismiss: () => hide('ext:matches')));
    }

    if (filter == 'all') {
      queue.add((c) => const MixWeatherCard());
      addCurrency();
      addMatches();
      queue.add(friendBand(0));
      addCard(at(info, 0));
      addExt();
      queue.add(reels(0));
      queue.add(talentBand(0));
      addExt();
      if (market.length >= 3) {
        queue.add(carousel('THIX Market · À la une', Icons.storefront_rounded, Ent.green, market.take(8).toList(), '/market'));
      } else {
        addCard(at(market, 0));
      }
      addExt();
      addCard(at(opps, 0));
      addSvc();
      addCard(at(events, 0));
      addCard(at(polls, 0));
      addCard(at(formations, 0));
      final learn = [...events.skip(1), ...formations.skip(1)];
      if (learn.length >= 3) {
        queue.add(carousel('Événements & Formations', Icons.event_rounded, Ent.greenDeep, learn.take(8).toList(), '/thix-event'));
      }
      addExt();
      addCard(at(info, 1));
      queue.add(reels(1));
      addCard(at(opps, 1));
      queue.add(friendBand(1));
      addExt();
      addCard(at(market, 1));
      addCard(at(events, 1));
      addCard(at(polls, 1));
      addCard(at(formations, 1));
      queue.add((c) => const MixOpportunitiesHeroBand());
      addExt();
      addSvc();
      queue.add((c) => const MixOpportunitiesStripBand(limit: 5));
      addExt();
      queue.add(talentBand(1));
      addExt();
      queue.add((c) => const MixOpportunitiesGridBand());
      addSvc();
      addExt();

      for (var i = 2; i < info.length || i < opps.length || i < market.length || i < events.length; i++) {
        addCard(at(info, i));
        addCard(at(opps, i));
        addCard(at(market, i));
        addCard(at(events, i));
        if (i % 4 == 3) queue.add(reels(i ~/ 4 + 1));
        if (i % 6 == 5) queue.add(talentBand(1 + i ~/ 6));
        if (i % 3 == 2) addSvc();
      }
    } else if (filter == 'news') {
      for (final it in info) {
        addCard(it);
      }
      addCard(at(polls, 0));
      if (!prefs.isHidden('svc:afcon')) queue.add((c) => MixAfconCard(onHide: () => hide('svc:afcon')));
      addMatches();
      addExt();
    } else if (filter == 'market') {
      addCurrency();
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
      addExt();
    } else if (filter == 'videos') {
      queue.add(reels(0));
      if (!prefs.isHidden('svc:thidia')) {
        queue.add((c) => MixThidiaVideosBand(videos: thidia, onHide: () => hide('svc:thidia')));
      }
      addExt();
      if (videos.length + visPosts.length > 8) queue.add(reels(1));
    }

    // ── Une injection toutes les 2 publications ──
    final includePosts = filter == 'all' || filter == 'news' || filter == 'videos';
    final entries = <MixEntry>[];
    var q = 0;
    if (includePosts) {
      for (var i = 0; i < visPosts.length; i++) {
        final p = visPosts[i];
        final first = entries.isEmpty;
        entries.add((c) => postBuilder(c, p, first));
        final injected = (i + 1) % 2 == 0 && q < queue.length;
        if (injected) entries.add(queue[q++]);
        if (discoveryBuilder != null && filter == 'all' && (i + 1) % 3 == 0 && !injected) {
          entries.add((c) => discoveryBuilder!(c, i) ?? const SizedBox.shrink());
        }
      }
    }
    while (q < queue.length) {
      entries.add(queue[q++]);
    }
    return entries;
  }
}
