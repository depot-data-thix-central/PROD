// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_matches_page.dart
// ⚽ HUB « MATCHS & CALENDRIER » — CHARTE CLAIRE PRO (maquettes thix Hub)
// ─ Hero navy + countdown J−X + dates du tournoi (dérivées des données)
// ─ Grille de rubriques : Matchs · Calendrier · Groupes & Classements ·
//   Tableau Final · Buteurs · Statistiques
// ─ Chaque rubrique = carte blanche pro consultable inline (aucun noir)
// ─ AfconSearchSheet conservé (const, réutilisé par afcon_home_page)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../core/afcon_light_theme.dart';
import '../models/afcon_bracket_model.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_favorites_provider.dart';
import '../providers/afcon_hub_provider.dart';
import '../providers/afcon_match_provider.dart';
import '../services/afcon_notification_service.dart';
import '../services/afcon_timezone_service.dart';

enum _Rubrique { matchs, calendrier, groupes, tableau, buteurs, stats }

class AfconMatchesPage extends ConsumerStatefulWidget {
  const AfconMatchesPage({super.key});

  @override
  ConsumerState<AfconMatchesPage> createState() => _AfconMatchesPageState();
}

class _AfconMatchesPageState extends ConsumerState<AfconMatchesPage>
    with WidgetsBindingObserver {
  _Rubrique _rubrique = _Rubrique.matchs;
  int _phase = 0; // 0 tous · 1 groupes · 2 phase finale
  DateTime _selectedDay =
      AfconTimezoneService.dayKey(DateTime.now(), AfconClockMode.eat);
  bool _showAllDays = false;
  final Set<GroupLetter> _expandedGroups = {};
  String? _parcoursTeam;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(AfconTimezoneService.ensureInitialized());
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
    super.dispose();
  }

  void _openMatch(String id) {
    HapticFeedback.lightImpact();
    context.pushNamed('afconMatch', pathParameters: {'matchId': id});
  }

  String _fmt(String pattern, DateTime d) {
    try {
      return DateFormat(pattern, 'fr_FR').format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final hub = ref.watch(afconHubProvider);

    return Scaffold(
      backgroundColor: AfconLight.background,
      appBar: AppBar(
        backgroundColor: AfconLight.background,
        elevation: 0,
        centerTitle: false,
        title: const Text('Matchs & Calendrier', style: AfconLight.appBarTitle),
        actions: [
          IconButton(
            tooltip: 'Rechercher',
            icon: const Icon(Icons.search, color: AfconLight.navy),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const AfconSearchSheet(),
            ),
          ),
          IconButton(
            tooltip: 'Partager',
            icon: const Icon(Icons.ios_share, color: AfconLight.navy),
            onPressed: () => Share.share(
                'CAN 2027 — Matchs & Calendrier\n'
                'Kenya 🇰🇪 · Ouganda 🇺🇬 · Tanzanie 🇹🇿\n'
                'https://depot-data-thix-central.github.io/PROD/afcon'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AfconLight.royal,
        onRefresh: () =>
            ref.read(afconNotifierProvider.notifier).refreshMatches(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _Hero(hub: hub, fmt: _fmt),
            const SizedBox(height: 16),
            _RubriqueGrid(
              liveCount: hub.liveCount,
              selected: _rubrique,
              onSelect: (r) => setState(() => _rubrique = r),
            ),
            const SizedBox(height: 20),
            switch (_rubrique) {
              _Rubrique.matchs =>
                _MatchsSection(hub: hub, state: state, onOpen: _openMatch),
              _Rubrique.calendrier => _CalendrierSection(
                  state: state,
                  phase: _phase,
                  onPhase: (i) => setState(() => _phase = i),
                  selectedDay: _selectedDay,
                  onSelectDay: (d) => setState(() => _selectedDay = d),
                  showAll: _showAllDays,
                  onToggleAll: () =>
                      setState(() => _showAllDays = !_showAllDays),
                  onOpen: _openMatch,
                  fmt: _fmt,
                ),
              _Rubrique.groupes => _GroupesSection(
                  expanded: _expandedGroups,
                  onToggle: (l) => setState(() {
                    if (!_expandedGroups.remove(l)) _expandedGroups.add(l);
                  }),
                  scorers: hub.scorers,
                  state: state,
                ),
              _Rubrique.tableau => _TableauSection(
                  state: state,
                  parcours: _parcoursTeam,
                  onParcours: (id) => setState(() => _parcoursTeam = id),
                  onOpen: _openMatch,
                ),
              _Rubrique.buteurs =>
                _ButeursSection(hub: hub, state: state),
              _Rubrique.stats => _StatsSection(state: state),
            },
            const SizedBox(height: 24),
            _AutresServices(
              onStades: () => context.pushNamed('afconStadiums'),
              onEquipes: () => context.pushNamed('afconTeams'),
              onTableau: () => setState(() => _rubrique = _Rubrique.tableau),
              onButeurs: () => setState(() => _rubrique = _Rubrique.buteurs),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎬 HERO NAVY + COUNTDOWN
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends ConsumerWidget {
  const _Hero({required this.hub, required this.fmt});
  final AfconHubSnapshot hub;
  final String Function(String, DateTime) fmt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(afconNowProvider);
    final opening = hub.openingMatch;
    final last = hub.upcomingMatches.isEmpty
        ? opening
        : hub.upcomingMatches.last;
    final countdown = opening == null
        ? 'J−—'
        : AfconTimezoneService.countdown(opening.scheduledAt, now);
    final range = opening == null
        ? 'Dates à confirmer'
        : '${fmt('dd MMM', opening.scheduledAt)} – '
            '${fmt('dd MMM yyyy', (last ?? opening).scheduledAt)}';

    return Container(
      decoration: BoxDecoration(
        gradient: AfconLight.hero,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AfconLight.softShadow,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: AfconLight.gold, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CAF · COUPE D\'AFRIQUE DES NATIONS',
                        style: AfconLight.badge.copyWith(
                            color: Colors.white70, fontSize: 9)),
                    const Text('CAN 2027', style: AfconLight.heroTitle),
                  ],
                ),
              ),
              if (hub.hasLive)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AfconLight.liveRed,
                    borderRadius: BorderRadius.circular(AfconLight.rPill),
                  ),
                  child: Text('🔴 ${hub.liveCount} LIVE',
                      style: AfconLight.badge
                          .copyWith(color: Colors.white, fontSize: 9)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: AfconLight.goldPill,
                  borderRadius: BorderRadius.circular(AfconLight.rPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_outlined,
                        size: 16, color: AfconLight.navy),
                    const SizedBox(width: 6),
                    Text(countdown,
                        style: AfconLight.cardTitle.copyWith(
                            color: AfconLight.navy,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(range,
                        style: AfconLight.caption
                            .copyWith(color: Colors.white70)),
                    const SizedBox(height: 2),
                    const Text('Kenya 🇰🇪 · Ouganda 🇺🇬 · Tanzanie 🇹🇿',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 GRILLE DE RUBRIQUES
// ═══════════════════════════════════════════════════════════════════════════

class _RubriqueGrid extends StatelessWidget {
  const _RubriqueGrid({
    required this.liveCount,
    required this.selected,
    required this.onSelect,
  });

  final int liveCount;
  final _Rubrique selected;
  final ValueChanged<_Rubrique> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget tile(_Rubrique r, IconData icon, String label, Color tint,
            {int badge = 0}) =>
        AfconServiceTile(
          icon: icon,
          label: label,
          tint: selected == r ? AfconLight.sky : tint,
          badgeCount: badge,
          onTap: () => onSelect(r),
        );

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.95,
      children: [
        tile(_Rubrique.matchs, Icons.sports_soccer, 'Matchs',
            AfconLight.mint, badge: liveCount),
        tile(_Rubrique.calendrier, Icons.calendar_month, 'Calendrier Complet',
            AfconLight.sky),
        tile(_Rubrique.groupes, Icons.table_chart, 'Groupes & Classements',
            AfconLight.cream),
        tile(_Rubrique.tableau, Icons.account_tree, 'Tableau Final',
            AfconLight.purpleTint),
        tile(_Rubrique.buteurs, Icons.sports, 'Buteurs', AfconLight.yellowTint),
        tile(_Rubrique.stats, Icons.insights, 'Statistiques',
            AfconLight.redTint),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ RUBRIQUE MATCHS
// ═══════════════════════════════════════════════════════════════════════════

class _MatchsSection extends StatelessWidget {
  const _MatchsSection(
      {required this.hub, required this.state, required this.onOpen});
  final AfconHubSnapshot hub;
  final AfconState state;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    final list = [...hub.liveMatches, ...hub.upcomingMatches.take(4)];
    return AfconLightCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                const Icon(Icons.emoji_events,
                    color: AfconLight.goldDeep, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                    child: Text('Prochains Matchs',
                        style: AfconLight.sectionTitle)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: AfconLight.goldPill,
                    borderRadius: BorderRadius.circular(AfconLight.rPill),
                  ),
                  child: Text('Aujourd\'hui',
                      style: AfconLight.badge
                          .copyWith(color: AfconLight.navy, fontSize: 9)),
                ),
              ],
            ),
          ),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Aucun match programmé pour le moment.',
                  style: AfconLight.body, textAlign: TextAlign.center),
            )
          else
            for (final m in list)
              _LightMatchRow(match: m, state: state, onOpen: onOpen),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AfconLight.royal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AfconLight.rChip)),
                ),
                onPressed: list.isEmpty
                    ? null
                    : () => onOpen(list.first.id),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('Voir le détail',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LightMatchRow extends StatelessWidget {
  const _LightMatchRow(
      {required this.match, required this.state, required this.onOpen});
  final AfconMatch match;
  final AfconState state;
  final void Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final live = match.status.isLive;
    final finished = match.status.isCompleted;

    return InkWell(
      onTap: () => onOpen(match.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AfconLight.outline)),
        ),
        child: Row(
          children: [
            Text(home?.country.flagEmoji ?? '🏳️',
                style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (live)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AfconLight.liveRed,
                            borderRadius:
                                BorderRadius.circular(AfconLight.rPill),
                          ),
                          child: Text('LIVE',
                              style: AfconLight.badge.copyWith(
                                  fontSize: 8, color: Colors.white)),
                        ),
                      Text(
                        finished || live
                            ? match.displayScore
                            : AfconTimezoneService.hourLabel(
                                    match.scheduledAt,
                                    const AfconTimezonePrefs())
                                .split(' · ')
                                .first,
                        style: AfconLight.time.copyWith(
                            color: live
                                ? AfconLight.liveRed
                                : AfconLight.navy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stadium == null
                        ? '${home?.shortName ?? '?'} · ${away?.shortName ?? '?'}'
                        : '${stadium.name}, ${stadium.city}',
                    style: AfconLight.caption,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(away?.country.flagEmoji ?? '🏳️',
                style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right,
                color: AfconLight.royal, size: 20),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 RUBRIQUE CALENDRIER
// ═══════════════════════════════════════════════════════════════════════════

class _CalendrierSection extends ConsumerWidget {
  const _CalendrierSection({
    required this.state,
    required this.phase,
    required this.onPhase,
    required this.selectedDay,
    required this.onSelectDay,
    required this.showAll,
    required this.onToggleAll,
    required this.onOpen,
    required this.fmt,
  });

  final AfconState state;
  final int phase;
  final ValueChanged<int> onPhase;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelectDay;
  final bool showAll;
  final VoidCallback onToggleAll;
  final void Function(String) onOpen;
  final String Function(String, DateTime) fmt;

  List<AfconMatch> _filtered() {
    return state.matches.where((m) {
      if (phase == 1) return m.stage == CompetitionStage.groupStage;
      if (phase == 2) return m.stage != CompetitionStage.groupStage;
      return true;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;
    final matches = _filtered();
    final days = <DateTime>{
      for (final m in matches) AfconTimezoneService.dayKey(m.scheduledAt, mode),
    }.toList()
      ..sort();
    final dayMatches = matches
        .where((m) =>
            AfconTimezoneService.dayKey(m.scheduledAt, mode) == selectedDay)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AfconSegmented(
          labels: const ['Tous', 'Phase de groupes', 'Phase finale'],
          index: phase,
          onChanged: onPhase,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final d = days[i];
              final selected = d == selectedDay;
              return InkWell(
                borderRadius: BorderRadius.circular(AfconLight.rChip),
                onTap: () => onSelectDay(d),
                child: Container(
                  width: 64,
                  decoration: BoxDecoration(
                    color: selected ? AfconLight.royal : AfconLight.card,
                    borderRadius: BorderRadius.circular(AfconLight.rChip),
                    border: Border.all(
                        color: selected
                            ? AfconLight.royal
                            : AfconLight.outline),
                    boxShadow: selected ? null : AfconLight.softShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(fmt('EEE', d),
                          style: AfconLight.badge.copyWith(
                              fontSize: 9,
                              color: selected
                                  ? Colors.white70
                                  : AfconLight.muted)),
                      Text(fmt('dd', d),
                          style: AfconLight.cardTitle.copyWith(
                              fontSize: 17,
                              color: selected
                                  ? Colors.white
                                  : AfconLight.textDark)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        AfconLightCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AfconNavyHeader(
                title: 'Matchs du ${fmt('dd MMMM yyyy', selectedDay)}',
              ),
              if (dayMatches.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Aucun match ce jour.',
                      style: AfconLight.body),
                )
              else
                for (final m in dayMatches)
                  _LightMatchRow(match: m, state: state, onOpen: onOpen),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AfconLight.royal,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AfconLight.rChip)),
            ),
            onPressed: onToggleAll,
            icon: Icon(
                showAll ? Icons.expand_less : Icons.calendar_month,
                size: 16),
            label: Text(
                showAll ? 'Réduire le calendrier' : 'Voir tout le calendrier',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        if (showAll) ...[
          const SizedBox(height: 14),
          for (final d in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AfconLightCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    AfconNavyHeader(title: fmt('EEEE dd MMMM', d)),
                    for (final m in matches.where((m) =>
                        AfconTimezoneService.dayKey(m.scheduledAt, mode) == d))
                      _LightMatchRow(match: m, state: state, onOpen: onOpen),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 RUBRIQUE GROUPES & CLASSEMENTS
// ═══════════════════════════════════════════════════════════════════════════

class _GroupesSection extends ConsumerWidget {
  const _GroupesSection({
    required this.expanded,
    required this.onToggle,
    required this.scorers,
    required this.state,
  });

  final Set<GroupLetter> expanded;
  final ValueChanged<GroupLetter> onToggle;
  final List<AfconScorerRow> scorers;
  final AfconState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qual = ref.watch(afconQualificationProvider);
    final letters = qual.standings.keys.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final bestThirdIds = qual.bestThirds.map((r) => r.team.id).toSet();

    return Column(
      children: [
        for (final letter in letters) ...[
          AfconLightCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AfconNavyHeader(
                  title: 'Groupe ${letter.name.toUpperCase()}',
                  actionLabel:
                      expanded.contains(letter) ? 'Réduire' : 'Voir plus',
                  onAction: () => onToggle(letter),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      const SizedBox(width: 22, child: Text('#', style: AfconLight.caption)),
                      const Expanded(child: Text('Équipe', style: AfconLight.caption)),
                      for (final h in ['MJ', 'V', 'N', 'D', 'Pts'])
                        SizedBox(
                            width: 28,
                            child: Text(h,
                                style: AfconLight.caption,
                                textAlign: TextAlign.center)),
                    ],
                  ),
                ),
                for (var i = 0;
                    i <
                        (expanded.contains(letter)
                            ? qual.standings[letter]!.length
                            : 2);
                    i++)
                  _StandingLine(
                    row: qual.standings[letter]![i],
                    rank: i + 1,
                    leader: i == 0,
                    bestThird: i == 2 &&
                        bestThirdIds.contains(qual.standings[letter]![i].team.id),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        AfconLightCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              const AfconNavyHeader(title: 'Meilleurs Buteurs'),
              if (scorers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aucun but pour le moment.',
                      style: AfconLight.body),
                )
              else
                for (var i = 0; i < scorers.take(3).length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Text(i == 0 ? '🥇' : i == 1 ? '🥈' : '🥉',
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(scorers[i].name,
                                  style: AfconLight.cardTitle),
                              Text(
                                  state.teamById(scorers[i].teamId)?.name ??
                                      '—',
                                  style: AfconLight.caption),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AfconLight.sky,
                            borderRadius:
                                BorderRadius.circular(AfconLight.rPill),
                          ),
                          child: Text('⚽ ${scorers[i].goals} buts',
                              style: AfconLight.badge
                                  .copyWith(color: AfconLight.royal)),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StandingLine extends StatelessWidget {
  const _StandingLine({
    required this.row,
    required this.rank,
    required this.leader,
    required this.bestThird,
  });

  final AfconGroupStandingRow row;
  final int rank;
  final bool leader, bestThird;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: leader
          ? AfconLight.yellowTint
          : bestThird
              ? AfconLight.cream
              : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
              width: 22,
              child: Text('$rank',
                  style: AfconLight.caption
                      .copyWith(color: AfconLight.textDark))),
          Expanded(
            child: Row(
              children: [
                Text(row.team.country.flagEmoji,
                    style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(row.team.shortName,
                      style: AfconLight.cardTitle.copyWith(fontSize: 13),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          for (final v in [
            row.played,
            row.wins,
            row.draws,
            row.losses,
          ])
            SizedBox(
                width: 28,
                child: Text('$v',
                    style: AfconLight.caption
                        .copyWith(color: AfconLight.textDark),
                    textAlign: TextAlign.center)),
          SizedBox(
              width: 28,
              child: Text('${row.points}',
                  style: AfconLight.cardTitle.copyWith(
                      fontSize: 13, color: AfconLight.royal),
                  textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 RUBRIQUE TABLEAU FINAL (arbre clair + parcours)
// ═══════════════════════════════════════════════════════════════════════════

class _TableauSection extends ConsumerWidget {
  const _TableauSection({
    required this.state,
    required this.parcours,
    required this.onParcours,
    required this.onOpen,
  });

  final AfconState state;
  final String? parcours;
  final ValueChanged<String?> onParcours;
  final void Function(String) onOpen;

  static const double _colW = 150;
  static const double _colGap = 36;
  static const double _slotH = 78;
  static const double _nodeH = 64;
  static const double _headerH = 30;
  static const double _pad = 12;

  double _colX(int c) => _pad + c * (_colW + _colGap);
  double _nodeY(int c, int i) =>
      _headerH + _pad + (i + 0.5) * (1 << c) * _slotH - _nodeH / 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bracket = ref.watch(afconBracketProvider);
    final teams = state.teamsById.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final canvasW = _pad * 2 + 4 * _colW + 3 * _colGap;
    final canvasH = _headerH + 8 * _slotH + _pad * 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AfconLightCard(
          child: Row(
            children: [
              const Icon(Icons.filter_alt_outlined,
                  color: AfconLight.royal, size: 18),
              const SizedBox(width: 8),
              const Text('Parcours :', style: AfconLight.cardTitle),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String?>(
                  value: parcours,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  hint: const Text('Toutes les équipes',
                      style: AfconLight.caption),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('Toutes les équipes')),
                    for (final t in teams)
                      DropdownMenuItem(
                          value: t.id,
                          child: Text(
                              '${t.country.flagEmoji} ${t.shortName}')),
                  ],
                  onChanged: onParcours,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AfconLightCard(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            height: 420,
            child: InteractiveViewer(
              constrained: false,
              boundaryMargin: const EdgeInsets.all(160),
              minScale: 0.4,
              maxScale: 2.2,
              child: SizedBox(
                width: canvasW,
                height: canvasH,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _LightConnectors(
                          bracket: bracket,
                          colX: _colX,
                          nodeY: _nodeY,
                          colW: _colW,
                          nodeH: _nodeH,
                          highlight: parcours,
                        ),
                      ),
                    ),
                    for (var c = 0; c < AfconKnockoutRound.values.length; c++)
                      Positioned(
                        left: _colX(c),
                        top: 6,
                        width: _colW,
                        child: Text(
                          AfconKnockoutRound.values[c].label,
                          textAlign: TextAlign.center,
                          style: AfconLight.badge
                              .copyWith(color: AfconLight.muted, fontSize: 9),
                        ),
                      ),
                    for (var c = 0; c < AfconKnockoutRound.values.length; c++)
                      for (final node
                          in bracket.nodesOf(AfconKnockoutRound.values[c]))
                        Positioned(
                          left: _colX(c),
                          top: _nodeY(c, node.index),
                          width: _colW,
                          height: _nodeH,
                          child: _LightNode(
                            node: node,
                            isFinal:
                                node.round == AfconKnockoutRound.finalMatch,
                            dimmed: parcours != null &&
                                !node.involves(parcours!),
                            highlighted: parcours != null &&
                                node.involves(parcours!),
                            onTap: () {
                              if (node.match != null) onOpen(node.match!.id);
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: AfconLight.goldPill,
            borderRadius: BorderRadius.circular(AfconLight.rPill),
          ),
          child: Column(
            children: [
              const Text('🏆 FINALE',
                  style: AfconLight.badge),
              Text(
                bracket.finalMatch == null
                    ? 'Date à confirmer'
                    : AfconTimezoneService.kickoffLabel(
                        bracket.finalMatch!.scheduledAt,
                        const AfconTimezonePrefs()),
                style: AfconLight.cardTitle.copyWith(
                    color: AfconLight.navy, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LightNode extends StatelessWidget {
  const _LightNode({
    required this.node,
    required this.isFinal,
    required this.dimmed,
    required this.highlighted,
    required this.onTap,
  });

  final AfconBracketNode node;
  final bool isFinal, dimmed, highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = node.match;
    final winner = node.winnerId;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.3 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: isFinal ? AfconLight.yellowTint : AfconLight.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlighted
                  ? AfconLight.royal
                  : isFinal
                      ? AfconLight.goldDeep
                      : AfconLight.outline,
              width: highlighted || isFinal ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final side in [node.home, node.away])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text(side.flag, style: const TextStyle(fontSize: 11)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          side.displayLabel,
                          overflow: TextOverflow.ellipsis,
                          style: AfconLight.badge.copyWith(
                            fontSize: 9,
                            color: winner != null && winner == side.teamId
                                ? AfconLight.royal
                                : side.isReal
                                    ? AfconLight.textDark
                                    : AfconLight.faint,
                            fontStyle: side.isPropagated
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                      if (m != null)
                        Text(
                          '${side == node.home ? m.homeScore ?? '-' : m.awayScore ?? '-'}',
                          style: AfconLight.badge.copyWith(
                              fontSize: 9, color: AfconLight.textDark),
                        ),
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

class _LightConnectors extends CustomPainter {
  const _LightConnectors({
    required this.bracket,
    required this.colX,
    required this.nodeY,
    required this.colW,
    required this.nodeH,
    this.highlight,
  });

  final AfconBracket bracket;
  final double Function(int) colX;
  final double Function(int, int) nodeY;
  final double colW, nodeH;
  final String? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    for (var c = 1; c < AfconKnockoutRound.values.length; c++) {
      final prev = AfconKnockoutRound.values[c - 1];
      for (final node in bracket.nodesOf(AfconKnockoutRound.values[c])) {
        for (final fi in [node.feeders.home, node.feeders.away]) {
          if (fi == null) continue;
          final feeder =
              bracket.nodesOf(prev).where((n) => n.index == fi).firstOrNull;
          if (feeder == null) continue;
          final x1 = colX(c - 1) + colW;
          final y1 = nodeY(c - 1, fi) + nodeH / 2;
          final x2 = colX(c);
          final y2 = nodeY(c, node.index) + nodeH / 2;
          final midX = (x1 + x2) / 2;
          final hot = highlight != null &&
              (node.involves(highlight!) || feeder.involves(highlight!));
          final paint = Paint()
            ..color = hot
                ? AfconLight.royal.withOpacity(0.8)
                : AfconLight.navy.withOpacity(0.15)
            ..strokeWidth = hot ? 1.8 : 1.1
            ..style = PaintingStyle.stroke;
          canvas.drawPath(
            Path()
              ..moveTo(x1, y1)
              ..lineTo(midX, y1)
              ..lineTo(midX, y2)
              ..lineTo(x2, y2),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LightConnectors old) =>
      old.highlight != highlight ||
      old.bracket.playedSlots != bracket.playedSlots;
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ RUBRIQUE BUTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _ButeursSection extends StatelessWidget {
  const _ButeursSection({required this.hub, required this.state});
  final AfconHubSnapshot hub;
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    if (hub.scorers.isEmpty) {
      return const AfconLightCard(
        child: Text('Aucun but marqué pour le moment.',
            style: AfconLight.body, textAlign: TextAlign.center),
      );
    }
    return AfconLightCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          const AfconNavyHeader(title: 'Classement des buteurs'),
          for (var i = 0; i < hub.scorers.length; i++)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: i == 0 ? AfconLight.yellowTint : Colors.transparent,
                border:
                    const Border(top: BorderSide(color: AfconLight.outline)),
              ),
              child: Row(
                children: [
                  SizedBox(
                      width: 30,
                      child: Text(
                          i == 0
                              ? '🥇'
                              : i == 1
                                  ? '🥈'
                                  : i == 2
                                      ? '🥉'
                                      : '${i + 1}',
                          style: TextStyle(
                              fontSize: i < 3 ? 18 : 12,
                              color: AfconLight.muted,
                              fontWeight: FontWeight.bold))),
                  Text(
                      state.teamById(hub.scorers[i].teamId)?.country.flagEmoji ??
                          '🏳️',
                      style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hub.scorers[i].name,
                            style: AfconLight.cardTitle),
                        Text(
                            state.teamById(hub.scorers[i].teamId)?.name ?? '—',
                            style: AfconLight.caption),
                      ],
                    ),
                  ),
                  if (hub.scorers[i].assists > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text('${hub.scorers[i].assists} PD',
                          style: AfconLight.caption
                              .copyWith(color: AfconLight.royal)),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AfconLight.sky,
                      borderRadius:
                          BorderRadius.circular(AfconLight.rPill),
                    ),
                    child: Text('⚽ ${hub.scorers[i].goals}',
                        style: AfconLight.badge
                            .copyWith(color: AfconLight.royal)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📈 RUBRIQUE STATISTIQUES (anneaux + résumé pro)
// ═══════════════════════════════════════════════════════════════════════════

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.state});
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    final finished =
        state.matches.where((m) => m.status.isCompleted).toList();
    final total = state.matches.length;
    var goals = 0, cleanSheets = 0, tabs = 0, reds = 0;
    for (final m in finished) {
      final h = m.homeScore ?? 0, a = m.awayScore ?? 0;
      goals += h + a;
      if (h == 0 || a == 0) cleanSheets++;
      if (m.homePenaltyScore != null) tabs++;
    }
    for (final events in state.eventsByMatchId.values) {
      for (final e in events) {
        if (e.type == MatchEventType.redCard ||
            e.type == MatchEventType.secondYellow) reds++;
      }
    }
    final avg = finished.isEmpty ? 0.0 : goals / finished.length;

    return Column(
      children: [
        AfconLightCard(
          child: Wrap(
            spacing: 18,
            runSpacing: 18,
            alignment: WrapAlignment.center,
            children: [
              AfconStatRing(
                  value: finished.length.toDouble(),
                  max: total.toDouble(),
                  label: 'Matchs joués'),
              AfconStatRing(
                  value: goals.toDouble(),
                  max: (finished.length * 4).toDouble().clamp(1, 999),
                  label: 'Buts marqués',
                  color: AfconLight.goldDeep),
              AfconStatRing(
                  value: avg,
                  max: 5,
                  display: avg.toStringAsFixed(1),
                  label: 'Buts / match',
                  color: AfconLight.success),
              AfconStatRing(
                  value: cleanSheets.toDouble(),
                  max: finished.isEmpty
                      ? 1.0
                      : finished.length.toDouble().clamp(1, 999),
                  label: 'Clean sheets',
                  color: AfconLight.violet),
              // ✅ FIX CI : finished.length (pas finished qui est une List)
              AfconStatRing(
                  value: tabs.toDouble(),
                  max: finished.isEmpty
                      ? 1.0
                      : finished.length.toDouble().clamp(1, 999),
                  label: 'Tirs au but',
                  color: AfconLight.amber),
              AfconStatRing(
                  value: reds.toDouble(),
                  max: (finished.length * 2).toDouble().clamp(1, 999),
                  label: 'Cartons rouges',
                  color: AfconLight.liveRed),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AfconLightCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Résumé du tournoi', style: AfconLight.sectionTitle),
              const SizedBox(height: 8),
              Text(
                finished.isEmpty
                    ? 'Le tournoi n\'a pas encore débuté. Les statistiques '
                        's\'alimenteront automatiquement dès les premiers '
                        'coups d\'envoi.'
                    : '${finished.length} matchs joués sur $total programmés, '
                        '$goals buts inscrits (moyenne '
                        '${avg.toStringAsFixed(2)} par match), '
                        '$cleanSheets clean sheets et $reds expulsions. '
                        '${tabs > 0 ? '$tabs matchs se sont décidés aux tirs au but.' : ''}',
                style: AfconLight.body,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 AUTRES SERVICES
// ═══════════════════════════════════════════════════════════════════════════

class _AutresServices extends StatelessWidget {
  const _AutresServices({
    required this.onStades,
    required this.onEquipes,
    required this.onTableau,
    required this.onButeurs,
  });

  final VoidCallback onStades, onEquipes, onTableau, onButeurs;

  @override
  Widget build(BuildContext context) {
    return AfconLightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Autres Services', style: AfconLight.sectionTitle),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.85,
            children: [
              AfconServiceTile(
                  icon: Icons.stadium,
                  label: 'Stades',
                  tint: AfconLight.mint,
                  iconColor: AfconLight.success,
                  onTap: onStades),
              AfconServiceTile(
                  icon: Icons.flag,
                  label: 'Équipes',
                  tint: AfconLight.sky,
                  onTap: onEquipes),
              AfconServiceTile(
                  icon: Icons.account_tree,
                  label: 'Tableau',
                  tint: AfconLight.purpleTint,
                  iconColor: AfconLight.violet,
                  onTap: onTableau),
              AfconServiceTile(
                  icon: Icons.sports,
                  label: 'Buteurs',
                  tint: AfconLight.yellowTint,
                  iconColor: AfconLight.goldDeep,
                  onTap: onButeurs),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔎 RECHERCHE GLOBALE (publique, const — réutilisée par afcon_home_page)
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
  late String _query = widget.initialQuery.trim().toLowerCase();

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
          color: AfconLight.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AfconLight.outline,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              style: const TextStyle(color: AfconLight.textDark),
              decoration: InputDecoration(
                hintText: 'Équipe, match, stade, ville…',
                hintStyle: AfconLight.caption,
                prefixIcon:
                    const Icon(Icons.search, color: AfconLight.royal),
                filled: true,
                fillColor: AfconLight.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AfconLight.rChip),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) =>
                  setState(() => _query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: q.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Tapez pour rechercher parmi les équipes, '
                          'matchs et stades hôtes.',
                          style: AfconLight.body,
                          textAlign: TextAlign.center),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        if (teams.isNotEmpty) ...[
                          const Text('Équipes', style: AfconLight.caption),
                          for (final t in teams)
                            ListTile(
                              dense: true,
                              leading: Text(t.country.flagEmoji,
                                  style: const TextStyle(fontSize: 20)),
                              title: Text(t.name,
                                  style: AfconLight.cardTitle),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconTeam',
                                    pathParameters: {'teamId': t.id});
                              },
                            ),
                        ],
                        if (matches.isNotEmpty) ...[
                          const Text('Matchs', style: AfconLight.caption),
                          for (final m in matches)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.sports_soccer,
                                  color: AfconLight.royal, size: 20),
                              title: Text(
                                  '${state.teamById(m.homeTeamId)?.shortName ?? '?'} vs '
                                  '${state.teamById(m.awayTeamId)?.shortName ?? '?'}',
                                  style: AfconLight.cardTitle),
                              subtitle: Text(
                                  AfconTimezoneService.kickoffLabel(
                                      m.scheduledAt,
                                      const AfconTimezonePrefs()),
                                  style: AfconLight.caption),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconMatch',
                                    pathParameters: {'matchId': m.id});
                              },
                            ),
                        ],
                        if (stadiums.isNotEmpty) ...[
                          const Text('Stades', style: AfconLight.caption),
                          for (final s in stadiums)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.stadium,
                                  color: AfconLight.success, size: 20),
                              title:
                                  Text(s.name, style: AfconLight.cardTitle),
                              subtitle:
                                  Text(s.city, style: AfconLight.caption),
                              onTap: () {
                                Navigator.pop(context);
                                context.pushNamed('afconStadiums');
                              },
                            ),
                        ],
                        if (teams.isEmpty &&
                            matches.isEmpty &&
                            stadiums.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Aucun résultat.',
                                style: AfconLight.body,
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
