// ⚽ HUB « MATCHS & CALENDRIER » CAN 2027 — v2 (route inchangée).
// ✅ FIX CI : import du service notifications + AfconSearchSheet restauré
// (constructeur const, réutilisé par afcon_home_page.dart).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/afcon_match_theme.dart';
import '../models/afcon_bracket_model.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_favorites_provider.dart';
import '../providers/afcon_hub_provider.dart';
import '../providers/afcon_match_provider.dart';
import '../services/afcon_notification_service.dart';
import '../services/afcon_timezone_service.dart';
import '../widgets/match_card.dart';
import 'matches/bracket_page.dart';
import 'matches/match_schedule_page.dart';

class AfconMatchesPage extends ConsumerStatefulWidget {
  const AfconMatchesPage({super.key});

  @override
  ConsumerState<AfconMatchesPage> createState() => _AfconMatchesPageState();
}

class _AfconMatchesPageState extends ConsumerState<AfconMatchesPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController = TabController(length: 6, vsync: this);
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    Future.microtask(() {
      ref.read(afconNotifierProvider.notifier).ensureLoaded();
      ref.read(afconNotificationBridgeProvider);
      unawaited(ref.read(afconNotificationServiceProvider).init());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(afconNotifierProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.stopLiveRefresh();
    } else if (state == AppLifecycleState.resumed) {
      notifier.resumeLiveRefresh();
      notifier.refreshMatches();
      unawaited(ref.read(afconNotificationServiceProvider).resync());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final state = ref.read(afconNotifierProvider);
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 400 &&
        state.hasMoreMatches &&
        !state.isLoadingMore) {
      unawaited(ref.read(afconNotifierProvider.notifier).loadMoreMatches());
    }
  }

  void _openMatch(String id) {
    HapticFeedback.lightImpact();
    context.pushNamed('afconMatch', pathParameters: {'matchId': id});
  }

  void _openSchedule() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const MatchSchedulePage()));

  void _openBracket() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const BracketPage()));

  void _openSearch() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AfconSearchSheet(),
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final hub = ref.watch(afconHubProvider);

    return Scaffold(
      backgroundColor: AfconMatchTheme.midnightBlack,
      body: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, _) => [
          _HeroHeader(hub: hub, onSearch: _openSearch),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              child: Container(
                color: AfconMatchTheme.midnightBlack,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: AfconMatchTheme.primaryGold,
                  unselectedLabelColor: AfconMatchTheme.textFaint,
                  indicatorColor: AfconMatchTheme.primaryGold,
                  indicatorWeight: 3,
                  labelStyle: AfconMatchTheme.badge.copyWith(fontSize: 12),
                  tabs: [
                    Tab(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Text('En Direct'),
                        if (hub.hasLive) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AfconMatchTheme.liveRed,
                              borderRadius:
                                  BorderRadius.circular(AfconMatchTheme.rPill),
                            ),
                            child: Text('${hub.liveCount}',
                                style: AfconMatchTheme.badge.copyWith(
                                    fontSize: 8, color: Colors.white)),
                          ),
                        ],
                      ]),
                    ),
                    const Tab(text: 'Calendrier'),
                    const Tab(text: 'Mes matchs'),
                    const Tab(text: 'Groupes'),
                    const Tab(text: 'Tableau'),
                    const Tab(text: 'Buteurs'),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: RefreshIndicator(
          color: AfconMatchTheme.primaryGold,
          onRefresh: () =>
              ref.read(afconNotifierProvider.notifier).refreshMatches(),
          child: state.isLoading && state.matches.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AfconMatchTheme.primaryGold))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _LiveTab(hub: hub, state: state, onOpen: _openMatch),
                    _CalendarTab(
                        hub: hub,
                        state: state,
                        onOpen: _openMatch,
                        onFull: _openSchedule),
                    _MyMatchesTab(hub: hub, state: state, onOpen: _openMatch),
                    _GroupsTab(state: state, onOpen: _openMatch),
                    _BracketTab(
                        state: state, onOpen: _openMatch, onFull: _openBracket),
                    _ScorersTab(hub: hub, state: state),
                  ],
                ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔎 RECHERCHE GLOBALE (publique, const — réutilisée par le home)
// ═══════════════════════════════════════════════════════════════════════════

class AfconSearchSheet extends ConsumerStatefulWidget {
  const AfconSearchSheet({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  ConsumerState<AfconSearchSheet> createState() => _AfconSearchSheetState();
}

class _AfconSearchSheetState extends ConsumerState<AfconSearchSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  String _query = '';

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim().toLowerCase();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final q = _query;

    final teams = q.isEmpty
        ? <AfconTeam>[]
        : state.teamsById.values
            .where((t) =>
                t.name.toLowerCase().contains(q) ||
                t.shortName.toLowerCase().contains(q))
            .take(6)
            .toList();
    final stadiums = q.isEmpty
        ? <AfconStadium>[]
        : state.stadiumsById.values
            .where((s) =>
                s.name.toLowerCase().contains(q) ||
                s.city.toLowerCase().contains(q))
            .take(4)
            .toList();
    final matches = q.isEmpty
        ? <AfconMatch>[]
        : state.matches.where((m) {
            final h = state.teamById(m.homeTeamId);
            final a = state.teamById(m.awayTeamId);
            return [h?.name, h?.shortName, a?.name, a?.shortName]
                .whereType<String>()
                .any((n) => n.toLowerCase().contains(q));
          }).take(6).toList();

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8),
        decoration: const BoxDecoration(
          color: AfconMatchTheme.midnightBlack,
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AfconMatchTheme.rSheet)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Équipe, match, stade, ville…',
                hintStyle: AfconMatchTheme.caption,
                prefixIcon: const Icon(Icons.search,
                    color: AfconMatchTheme.primaryGold),
                filled: true,
                fillColor: Colors.white.withOpacity(0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AfconMatchTheme.rButton),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => q.isEmpty ? _query = v.trim().toLowerCase() : _query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: q.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Tapez pour rechercher parmi les 24 équipes, '
                          '52 matchs et les stades hôtes.',
                          style: AfconMatchTheme.body,
                          textAlign: TextAlign.center),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        if (teams.isNotEmpty) ...[
                          const Text('Équipes',
                              style: AfconMatchTheme.caption),
                          for (final t in teams)
                            ListTile(
                              dense: true,
                              leading: Text(t.country.flagEmoji,
                                  style: const TextStyle(fontSize: 20)),
                              title: Text(t.name,
                                  style: AfconMatchTheme.cardTitle),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconTeam',
                                    pathParameters: {'teamId': t.id});
                              },
                            ),
                        ],
                        if (matches.isNotEmpty) ...[
                          const Text('Matchs', style: AfconMatchTheme.caption),
                          for (final m in matches)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.sports_soccer,
                                  color: AfconMatchTheme.primaryGold, size: 20),
                              title: Text(
                                  '${state.teamById(m.homeTeamId)?.shortName ?? '?'} '
                                  'vs '
                                  '${state.teamById(m.awayTeamId)?.shortName ?? '?'}',
                                  style: AfconMatchTheme.cardTitle),
                              subtitle: Text(
                                  AfconTimezoneService.kickoffLabel(
                                      m.scheduledAt,
                                      const AfconTimezonePrefs()),
                                  style: AfconMatchTheme.caption),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconMatch',
                                    pathParameters: {'matchId': m.id});
                              },
                            ),
                        ],
                        if (stadiums.isNotEmpty) ...[
                          const Text('Stades', style: AfconMatchTheme.caption),
                          for (final s in stadiums)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.stadium,
                                  color: AfconMatchTheme.blue, size: 20),
                              title: Text(s.name,
                                  style: AfconMatchTheme.cardTitle),
                              subtitle: Text(s.city,
                                  style: AfconMatchTheme.caption),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconStadiums');
                              },
                            ),
                        ],
                        if (teams.isEmpty && matches.isEmpty && stadiums.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Aucun résultat.',
                                style: AfconMatchTheme.body,
                                textAlign: TextAlign.center),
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

// ═══════════════════════════════════════════════════════════════════════════
// 🎬 HERO
// ═══════════════════════════════════════════════════════════════════════════

class _HeroHeader extends ConsumerWidget {
  const _HeroHeader({required this.hub, required this.onSearch});
  final AfconHubSnapshot hub;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final precise = ref.watch(afconPreciseClockProvider).value ?? DateTime.now();
    final prefs = ref.watch(afconTimezoneProvider);
    final opening = hub.openingMatch;
    final countdown = opening == null
        ? '—'
        : opening.scheduledAt.isAfter(precise)
            ? AfconTimezoneService.preciseCountdown(opening.scheduledAt, precise)
            : hub.phase.label;

    return SliverAppBar(
      expandedHeight: 210,
      pinned: true,
      elevation: 0,
      backgroundColor: AfconMatchTheme.midnightBlack,
      actions: [
        IconButton(
          tooltip: 'Rechercher',
          icon: const Icon(Icons.search, color: Colors.white),
          onPressed: onSearch,
        ),
        IconButton(
          tooltip: 'Calendrier complet',
          icon: const Icon(Icons.calendar_month, color: Colors.white),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const MatchSchedulePage())),
        ),
        IconButton(
          tooltip: 'Mode fuseau : ${prefs.mode.label}',
          icon: const Icon(Icons.public, color: AfconMatchTheme.primaryGold),
          onPressed: () {
            HapticFeedback.selectionClick();
            ref.read(afconTimezoneProvider.notifier).cycleMode();
          },
        ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration:
              const BoxDecoration(gradient: AfconMatchTheme.heroGradient),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: -30,
                bottom: -20,
                child: Opacity(
                  opacity: 0.15,
                  child: Icon(Icons.sports_soccer,
                      size: 200, color: AfconMatchTheme.primaryGold),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 64, 20, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: AfconMatchTheme.pill(
                              hub.hasLive
                                  ? AfconMatchTheme.liveRed
                                  : AfconMatchTheme.primaryGold,
                              opacity: 0.22),
                          child: Text(
                            hub.hasLive
                                ? '🔴 ${hub.liveCount} EN DIRECT'
                                : hub.phase.label,
                            style: AfconMatchTheme.badge.copyWith(
                              color: hub.hasLive
                                  ? AfconMatchTheme.liveRed
                                  : AfconMatchTheme.primaryGold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(countdown,
                            style: AfconMatchTheme.score
                                .copyWith(fontSize: 22, letterSpacing: 2)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(hub.phase.tagline,
                        style: AfconMatchTheme.caption.copyWith(
                            color: Colors.white70, letterSpacing: 1.1)),
                    const SizedBox(height: 2),
                    const Text('Kenya 🇰🇪 • Ouganda 🇺🇬 • Tanzanie 🇹🇿',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate({required this.child});
  final Widget child;

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(context, shrinkOffset, overlapsContent) => child;

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) =>
      oldDelegate.child != child;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴 ONGLET EN DIRECT
// ═══════════════════════════════════════════════════════════════════════════

class _LiveTab extends StatelessWidget {
  const _LiveTab(
      {required this.hub, required this.state, required this.onOpen});
  final AfconHubSnapshot hub;
  final AfconState state;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (hub.featuredMatch != null) ...[
          const Text('⭐ À la une', style: AfconMatchTheme.sectionTitle),
          const SizedBox(height: 10),
          AfconMatchCard(
            match: hub.featuredMatch!,
            homeTeam: state.teamById(hub.featuredMatch!.homeTeamId),
            awayTeam: state.teamById(hub.featuredMatch!.awayTeamId),
            stadium: state.stadiumById(hub.featuredMatch!.stadiumId),
            onTap: () => onOpen(hub.featuredMatch!.id),
          ),
          const SizedBox(height: 20),
        ],
        if (hub.hasLive) ...[
          Text('🔴 En direct (${hub.liveCount})',
              style: AfconMatchTheme.sectionTitle),
          const SizedBox(height: 10),
          for (final m in hub.liveMatches)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AfconMatchCard(
                match: m,
                homeTeam: state.teamById(m.homeTeamId),
                awayTeam: state.teamById(m.awayTeamId),
                stadium: state.stadiumById(m.stadiumId),
                onTap: () => onOpen(m.id),
              ),
            ),
        ] else
          Container(
            decoration: AfconMatchTheme.card(),
            padding: const EdgeInsets.all(24),
            child: const Column(
              children: [
                Icon(Icons.sports_soccer_outlined,
                    size: 48, color: AfconMatchTheme.textDisabled),
                SizedBox(height: 10),
                Text('Aucun match en direct',
                    style: AfconMatchTheme.sectionTitle),
                SizedBox(height: 4),
                Text('Les prochains coups d\'envoi arrivent bientôt.',
                    style: AfconMatchTheme.body, textAlign: TextAlign.center),
              ],
            ),
          ),
        if (hub.upcomingMatches.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Prochains matchs', style: AfconMatchTheme.sectionTitle),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: hub.upcomingMatches.take(6).length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final m = hub.upcomingMatches[i];
                return SizedBox(
                  width: 300,
                  child: AfconMatchCard(
                    match: m,
                    homeTeam: state.teamById(m.homeTeamId),
                    awayTeam: state.teamById(m.awayTeamId),
                    stadium: state.stadiumById(m.stadiumId),
                    showFooter: false,
                    onTap: () => onOpen(m.id),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 ONGLET CALENDRIER
// ═══════════════════════════════════════════════════════════════════════════

class _CalendarTab extends ConsumerWidget {
  const _CalendarTab(
      {required this.hub,
      required this.state,
      required this.onOpen,
      required this.onFull});
  final AfconHubSnapshot hub;
  final AfconState state;
  final void Function(String) onOpen;
  final VoidCallback onFull;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(afconTimezoneProvider);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(
                child:
                    Text('Aujourd\'hui', style: AfconMatchTheme.sectionTitle)),
            TextButton.icon(
              onPressed: onFull,
              icon: const Icon(Icons.open_in_new,
                  size: 14, color: AfconMatchTheme.primaryGold),
              label: const Text('Calendrier complet',
                  style: TextStyle(color: AfconMatchTheme.primaryGold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (hub.todayMatches.isEmpty)
          const Text('Aucun match aujourd\'hui.', style: AfconMatchTheme.body)
        else
          for (final m in hub.todayMatches)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AfconMatchCard(
                match: m,
                homeTeam: state.teamById(m.homeTeamId),
                awayTeam: state.teamById(m.awayTeamId),
                stadium: state.stadiumById(m.stadiumId),
                onTap: () => onOpen(m.id),
              ),
            ),
        const SizedBox(height: 18),
        Text(
            'Demain · ${AfconTimezoneService.dayHeader(DateTime.now().add(const Duration(days: 1)), prefs)}',
            style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 8),
        if (hub.tomorrowMatches.isEmpty)
          const Text('Aucun match demain.', style: AfconMatchTheme.body)
        else
          Container(
            decoration: AfconMatchTheme.card(),
            child: Column(
              children: [
                for (final m in hub.tomorrowMatches)
                  AfconMatchCard(
                    match: m,
                    homeTeam: state.teamById(m.homeTeamId),
                    awayTeam: state.teamById(m.awayTeamId),
                    variant: MatchCardVariant.compact,
                    onTap: () => onOpen(m.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⭐ ONGLET MES MATCHS
// ═══════════════════════════════════════════════════════════════════════════

class _MyMatchesTab extends ConsumerWidget {
  const _MyMatchesTab(
      {required this.hub, required this.state, required this.onOpen});
  final AfconHubSnapshot hub;
  final AfconState state;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favTeams = ref.watch(afconFavoriteTeamsProvider);
    if (hub.myMatches.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const Icon(Icons.star_border_rounded,
              size: 56, color: AfconMatchTheme.textDisabled),
          const SizedBox(height: 12),
          const Text('Votre tournoi, à votre façon',
              style: AfconMatchTheme.sectionTitle, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          const Text(
              'Suivez des matchs (🔔) ou ajoutez une équipe favorite (⭐) '
              'pour les retrouver ici avec vos rappels.',
              style: AfconMatchTheme.body,
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          if (favTeams.isEmpty)
            Center(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: AfconMatchTheme.primaryGold,
                    side:
                        const BorderSide(color: AfconMatchTheme.primaryGold)),
                onPressed: () => context.pushNamed('afconTeams'),
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: const Text('Choisir mon équipe'),
              ),
            ),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (favTeams.isNotEmpty) ...[
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: favTeams.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: AfconMatchTheme.pill(AfconMatchTheme.primaryGold),
                child: Text(
                    '${favTeams[i].country.flagEmoji} ${favTeams[i].shortName}',
                    style: AfconMatchTheme.badge
                        .copyWith(color: AfconMatchTheme.primaryGold)),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (final m in hub.myMatches)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AfconMatchCard(
              match: m,
              homeTeam: state.teamById(m.homeTeamId),
              awayTeam: state.teamById(m.awayTeamId),
              stadium: state.stadiumById(m.stadiumId),
              onTap: () => onOpen(m.id),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 ONGLET GROUPES
// ═══════════════════════════════════════════════════════════════════════════

class _GroupsTab extends ConsumerWidget {
  const _GroupsTab({required this.state, required this.onOpen});
  final AfconState state;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qual = ref.watch(afconQualificationProvider);
    final letters = qual.standings.keys.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    if (letters.isEmpty) {
      return const Center(
          child:
              Text('Groupes non encore publiés', style: AfconMatchTheme.body));
    }
    final bestThirdIds = qual.bestThirds.map((r) => r.team.id).toSet();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        for (final letter in letters) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                      color: AfconMatchTheme.forGroup(letter),
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 10),
                Text('Groupe ${letter.name.toUpperCase()}',
                    style: AfconMatchTheme.sectionTitle),
              ],
            ),
          ),
          Container(
            decoration: AfconMatchTheme.card(),
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                for (var i = 0; i < qual.standings[letter]!.length; i++)
                  _StandingRow(
                    row: qual.standings[letter]![i],
                    rank: i + 1,
                    qualified: i < 2,
                    bestThird: i == 2 &&
                        bestThirdIds.contains(qual.standings[letter]![i].team.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        const Text('🟢 Top 2 qualifié · 🟡 meilleur 3ᵉ repêché',
            style: AfconMatchTheme.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow(
      {required this.row,
      required this.rank,
      required this.qualified,
      required this.bestThird});
  final AfconGroupStandingRow row;
  final int rank;
  final bool qualified, bestThird;

  @override
  Widget build(BuildContext context) {
    final color = qualified
        ? AfconMatchTheme.greenLight
        : bestThird
            ? AfconMatchTheme.primaryGold
            : AfconMatchTheme.textDisabled;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
          Text('$rank', style: AfconMatchTheme.caption.copyWith(color: color)),
          const SizedBox(width: 8),
          Text(row.team.country.flagEmoji,
              style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(row.team.shortName,
                style: AfconMatchTheme.cardTitle,
                overflow: TextOverflow.ellipsis),
          ),
          SizedBox(
              width: 26,
              child: Text('${row.played}',
                  style: AfconMatchTheme.caption,
                  textAlign: TextAlign.center)),
          SizedBox(
              width: 30,
              child: Text('${row.goalDiff > 0 ? '+' : ''}${row.goalDiff}',
                  style: AfconMatchTheme.caption.copyWith(
                      color: row.goalDiff > 0
                          ? AfconMatchTheme.greenLight
                          : row.goalDiff < 0
                              ? AfconMatchTheme.passionateRed
                              : AfconMatchTheme.textFaint),
                  textAlign: TextAlign.center)),
          SizedBox(
              width: 30,
              child: Text('${row.points}',
                  style: AfconMatchTheme.cardTitle
                      .copyWith(color: AfconMatchTheme.primaryGold),
                  textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 ONGLET TABLEAU
// ═══════════════════════════════════════════════════════════════════════════

class _BracketTab extends ConsumerWidget {
  const _BracketTab(
      {required this.state, required this.onOpen, required this.onFull});
  final AfconState state;
  final void Function(String) onOpen;
  final VoidCallback onFull;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bracket = ref.watch(afconBracketProvider);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(
                child:
                    Text('Phase finale', style: AfconMatchTheme.sectionTitle)),
            TextButton.icon(
              onPressed: onFull,
              icon: const Icon(Icons.account_tree,
                  size: 14, color: AfconMatchTheme.primaryGold),
              label: const Text('Tableau interactif',
                  style: TextStyle(color: AfconMatchTheme.primaryGold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: bracket.progress,
            minHeight: 6,
            backgroundColor: Colors.white12,
            color: AfconMatchTheme.primaryGold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
            '${bracket.playedSlots}/${bracket.totalSlots} matchs à élimination joués',
            style: AfconMatchTheme.caption),
        const SizedBox(height: 14),
        for (final round in AfconKnockoutRound.values.reversed) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6, top: 6),
            child: Text(round.label,
                style: AfconMatchTheme.cardTitle
                    .copyWith(color: AfconMatchTheme.forStage(round.stage))),
          ),
          Container(
            decoration: AfconMatchTheme.card(
                isFeatured: round == AfconKnockoutRound.finalMatch),
            child: Column(
              children: [
                for (final node in bracket.nodesOf(round))
                  if (node.hasMatch)
                    AfconMatchCard(
                      match: node.match!,
                      homeTeam: state.teamById(node.match!.homeTeamId),
                      awayTeam: state.teamById(node.match!.awayTeamId),
                      variant: MatchCardVariant.compact,
                      onTap: () => onOpen(node.match!.id),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      child: Row(
                        children: [
                          SizedBox(
                              width: 56,
                              child: Text(node.title,
                                  style: AfconMatchTheme.badge.copyWith(
                                      fontSize: 8,
                                      color: AfconMatchTheme.textDisabled))),
                          Expanded(
                            child: Text(
                                '${node.home.displayLabel} vs ${node.away.displayLabel}',
                                style: AfconMatchTheme.caption
                                    .copyWith(fontStyle: FontStyle.italic),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ ONGLET BUTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _ScorersTab extends StatelessWidget {
  const _ScorersTab({required this.hub, required this.state});
  final AfconHubSnapshot hub;
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    if (hub.scorers.isEmpty) {
      return const Center(
          child: Text('Aucun but marqué pour le moment',
              style: AfconMatchTheme.body));
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: hub.scorers.length,
      separatorBuilder: (_, __) =>
          const Divider(color: AfconMatchTheme.outline),
      itemBuilder: (context, i) {
        final s = hub.scorers[i];
        final team = state.teamById(s.teamId);
        final medal = i == 0
            ? '🥇'
            : i == 1
                ? '🥈'
                : i == 2
                    ? '🥉'
                    : '${i + 1}';
        return Row(
          children: [
            SizedBox(
                width: 34,
                child: Text(medal,
                    style: TextStyle(
                        fontSize: i < 3 ? 20 : 13,
                        color: AfconMatchTheme.textFaint,
                        fontWeight: FontWeight.bold))),
            Text(team?.country.flagEmoji ?? '🏳️',
                style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: AfconMatchTheme.cardTitle,
                      overflow: TextOverflow.ellipsis),
                  Text(team?.name ?? '—', style: AfconMatchTheme.caption),
                ],
              ),
            ),
            if (s.assists > 0)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text('${s.assists} PD',
                    style: AfconMatchTheme.caption
                        .copyWith(color: AfconMatchTheme.blue)),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: AfconMatchTheme.pill(AfconMatchTheme.primaryGold),
              child: Text('⚽ ${s.goals}',
                  style: AfconMatchTheme.badge
                      .copyWith(color: AfconMatchTheme.primaryGold)),
            ),
          ],
        );
      },
    );
  }
}
