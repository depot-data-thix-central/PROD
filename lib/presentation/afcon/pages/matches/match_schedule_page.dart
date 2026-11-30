// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/match_schedule_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📅 CALENDRIER COMPLET CAN 2027
// ─ Vue par semaine / par journée / par équipe
// ─ Filtres : Groupe, Stade, Pays hôte, Statut
// ─ Timeline verticale avec séparateurs de dates
// ─ Export iCal (future feature) + Partage
// ─ Optimisé : pagination, lazy loading, virtualization
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import 'match_detail_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

enum ScheduleView { byDay, byWeek, byTeam }
enum ScheduleFilter { all, groupStage, knockout, hostsOnly }

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class MatchSchedulePage extends ConsumerStatefulWidget {
  final String? initialTeamId;

  const MatchSchedulePage({super.key, this.initialTeamId});

  @override
  ConsumerState<MatchSchedulePage> createState() => _MatchSchedulePageState();
}

class _MatchSchedulePageState extends ConsumerState<MatchSchedulePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  ScheduleView _viewMode = ScheduleView.byDay;
  ScheduleFilter _stageFilter = ScheduleFilter.all;
  AfconCountry? _hostCountryFilter;
  String? _teamIdFilter;

  // Dates du tournoi CAN 2027 (exemple : 9 Juin - 7 Juillet)
  static final DateTime _tournamentStart = DateTime(2027, 6, 9);
  static final DateTime _tournamentEnd = DateTime(2027, 7, 7);

  @override
  void initState() {
    super.initState();
    _teamIdFilter = widget.initialTeamId;
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    switch (_tabController.index) {
      case 0: setState(() => _viewMode = ScheduleView.byDay); break;
      case 1: setState(() => _viewMode = ScheduleView.byWeek); break;
      case 2: setState(() => _viewMode = ScheduleView.byTeam); break;
    }
    HapticFeedback.selectionClick();
  }

  List<AfconMatch> _getFilteredMatches(AfconState state) {
    var matches = List<AfconMatch>.from(state.matches);

    // Filtre par phase
    switch (_stageFilter) {
      case ScheduleFilter.groupStage:
        matches = matches.where((m) => m.stage == CompetitionStage.groupStage).toList();
        break;
      case ScheduleFilter.knockout:
        matches = matches.where((m) => m.stage != CompetitionStage.groupStage).toList();
        break;
      case ScheduleFilter.hostsOnly:
        final hostTeamIds = state.teamsById.values
            .where((t) => t.country.isHost)
            .map((t) => t.id)
            .toSet();
        matches = matches.where((m) =>
            hostTeamIds.contains(m.homeTeamId) ||
            hostTeamIds.contains(m.awayTeamId)).toList();
        break;
      case ScheduleFilter.all:
        break;
    }

    // Filtre par pays hôte
    if (_hostCountryFilter != null) {
      final hostStadiumIds = state.stadiumsById.values
          .where((s) => s.country == _hostCountryFilter)
          .map((s) => s.id)
          .toSet();
      matches = matches.where((m) => hostStadiumIds.contains(m.stadiumId)).toList();
    }

    // Filtre par équipe
    if (_teamIdFilter != null) {
      matches = matches.where((m) =>
          m.homeTeamId == _teamIdFilter ||
          m.awayTeamId == _teamIdFilter).toList();
    }

    // Tri par date
    matches.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final matches = _getFilteredMatches(state);

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Calendrier CAN 2027',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: _kGold),
            onPressed: () => _showFilterSheet(context, state),
            tooltip: 'Filtres',
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: _kGold,
          unselectedLabelColor: Colors.white54,
          indicatorColor: _kGold,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'Par jour'),
            Tab(text: 'Par semaine'),
            Tab(text: 'Par équipe'),
          ],
        ),
      ),
      body: state.isLoading && state.matches.isEmpty
          ? const _ScheduleLoadingSkeleton()
          : matches.isEmpty
              ? const _EmptySchedule()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _ByDayView(matches: matches, state: state),
                    _ByWeekView(matches: matches, state: state),
                    _ByTeamView(matches: matches, state: state),
                  ],
                ),
    );
  }

  void _showFilterSheet(BuildContext context, AfconState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ScheduleFilterSheet(
        currentFilter: _stageFilter,
        hostCountryFilter: _hostCountryFilter,
        teamIdFilter: _teamIdFilter,
        teams: state.teamsById.values.toList(),
        onFilterChanged: (filter) {
          setState(() => _stageFilter = filter);
        },
        onHostCountryChanged: (country) {
          setState(() => _hostCountryFilter = country);
        },
        onTeamChanged: (teamId) {
          setState(() => _teamIdFilter = teamId);
        },
        onReset: () {
          setState(() {
            _stageFilter = ScheduleFilter.all;
            _hostCountryFilter = null;
            _teamIdFilter = null;
          });
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 VUE PAR JOUR (Timeline verticale)
// ═══════════════════════════════════════════════════════════════════════════

class _ByDayView extends StatelessWidget {
  final List<AfconMatch> matches;
  final AfconState state;

  const _ByDayView({required this.matches, required this.state});

  @override
  Widget build(BuildContext context) {
    // Regrouper par date
    final matchesByDate = <DateTime, List<AfconMatch>>{};
    for (final match in matches) {
      final dateKey = DateTime(
        match.scheduledAt.year,
        match.scheduledAt.month,
        match.scheduledAt.day,
      );
      matchesByDate.putIfAbsent(dateKey, () => []).add(match);
    }

    final sortedDates = matchesByDate.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final date = sortedDates[index];
        final dayMatches = matchesByDate[date]!;
        final isToday = _isSameDate(date, DateTime.now());

        return _DaySection(
          date: date,
          matches: dayMatches,
          state: state,
          isToday: isToday,
        );
      },
    );
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DaySection extends StatelessWidget {
  final DateTime date;
  final List<AfconMatch> matches;
  final AfconState state;
  final bool isToday;

  const _DaySection({
    required this.date,
    required this.matches,
    required this.state,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ═══ HEADER DATE ═══
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isToday ? _kGold.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isToday
                ? Border.all(color: _kGold.withOpacity(0.5))
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 24,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: isToday ? _kGold : Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE', 'fr_FR').format(date),
                      style: TextStyle(
                        color: isToday ? _kGold : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      DateFormat('dd MMMM yyyy', 'fr_FR').format(date),
                      style: TextStyle(
                        color: isToday ? _kGold.withOpacity(0.7) : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'AUJOURD\'HUI',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${matches.length} match${matches.length > 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ),
            ],
          ),
        ),

        // ═══ MATCHS DU JOUR ═══
        ...matches.map((match) {
          final homeTeam = state.teamById(match.homeTeamId);
          final awayTeam = state.teamById(match.awayTeamId);
          final stadium = state.stadiumById(match.stadiumId);

          return _ScheduleMatchCard(
            match: match,
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            stadium: stadium,
            onTap: () => _navigateToMatch(context, match.id),
          );
        }),

        const SizedBox(height: 16),
      ],
    );
  }

  void _navigateToMatch(BuildContext context, String matchId) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MatchDetailPage(matchId: matchId)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📆 VUE PAR SEMAINE
// ═══════════════════════════════════════════════════════════════════════════

class _ByWeekView extends StatelessWidget {
  final List<AfconMatch> matches;
  final AfconState state;

  const _ByWeekView({required this.matches, required this.state});

  @override
  Widget build(BuildContext context) {
    // Regrouper par semaine (ISO week)
    final matchesByWeek = <String, List<AfconMatch>>{};
    for (final match in matches) {
      final weekKey = _getWeekKey(match.scheduledAt);
      matchesByWeek.putIfAbsent(weekKey, () => []).add(match);
    }

    final sortedWeeks = matchesByWeek.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedWeeks.length,
      itemBuilder: (context, index) {
        final weekKey = sortedWeeks[index];
        final weekMatches = matchesByWeek[weekKey]!;
        final firstDay = weekMatches.first.scheduledAt;
        final lastDay = weekMatches.last.scheduledAt;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: _kCardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header semaine
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _kSurface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_view_week, color: _kGold, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Semaine ${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${DateFormat('dd MMM').format(firstDay)} - ${DateFormat('dd MMM yyyy').format(lastDay)}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kGold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${weekMatches.length} matchs',
                        style: const TextStyle(
                          color: _kGold,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Matchs de la semaine (compact)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: weekMatches.take(6).map((match) {
                    final homeTeam = state.teamById(match.homeTeamId);
                    final awayTeam = state.teamById(match.awayTeamId);

                    return _CompactMatchRow(
                      match: match,
                      homeTeam: homeTeam,
                      awayTeam: awayTeam,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MatchDetailPage(matchId: match.id),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ),

              // Voir plus si > 6 matchs
              if (weekMatches.length > 6)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Center(
                    child: TextButton(
                      onPressed: () {
                        // Navigation vers vue détaillée de la semaine
                      },
                      child: Text(
                        '+ ${weekMatches.length - 6} autres matchs',
                        style: const TextStyle(color: _kGold, fontSize: 12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _getWeekKey(DateTime date) {
    // Clé semaine : Année-Semaine ISO
    final dayOfYear = int.parse(DateFormat('D').format(date));
    final weekNumber = ((dayOfYear - date.weekday + 10) / 7).floor();
    return '${date.year}-W$weekNumber';
  }
}

class _CompactMatchRow extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback onTap;

  const _CompactMatchRow({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.white.withOpacity(0.06),
            ),
          ),
        ),
        child: Row(
          children: [
            // Heure / Score
            SizedBox(
              width: 50,
              child: isLive
                  ? const Text(
                      'LIVE',
                      style: TextStyle(
                        color: _kRed,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    )
                  : Text(
                      DateFormat('HH:mm').format(match.scheduledAt),
                      style: const TextStyle(color: _kGold, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
            ),
            const SizedBox(width: 8),

            // Équipes
            Expanded(
              child: Row(
                children: [
                  if (homeTeam != null)
                    Text(homeTeam!.country.flagEmoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      homeTeam?.shortName ?? '---',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    match.status == MatchStatus.upcoming ? 'vs' : match.displayScore,
                    style: TextStyle(
                      color: isLive ? _kRed : Colors.white54,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      awayTeam?.shortName ?? '---',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (awayTeam != null)
                    Text(awayTeam!.country.flagEmoji, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),

            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.white24, size: 16),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 VUE PAR ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _ByTeamView extends StatelessWidget {
  final List<AfconMatch> matches;
  final AfconState state;

  const _ByTeamView({required this.matches, required this.state});

  @override
  Widget build(BuildContext context) {
    // Regrouper par équipe
    final matchesByTeam = <String, List<AfconMatch>>{};
    for (final match in matches) {
      matchesByTeam.putIfAbsent(match.homeTeamId, () => []).add(match);
      matchesByTeam.putIfAbsent(match.awayTeamId, () => []).add(match);
    }

    final teamsWithMatches = matchesByTeam.entries
        .map((e) => (team: state.teamById(e.key), matches: e.value))
        .where((e) => e.team != null)
        .toList()
      ..sort((a, b) => a.team!.name.compareTo(b.team!.name));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: teamsWithMatches.length,
      itemBuilder: (context, index) {
        final entry = teamsWithMatches[index];
        final team = entry.team!;
        final teamMatches = entry.matches..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

        return _TeamScheduleCard(
          team: team,
          matches: teamMatches,
          state: state,
        );
      },
    );
  }
}

class _TeamScheduleCard extends StatelessWidget {
  final AfconTeam team;
  final List<AfconMatch> matches;
  final AfconState state;

  const _TeamScheduleCard({
    required this.team,
    required this.matches,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          // Header équipe
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _kSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: team.flagUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: Colors.white12,
                        child: Center(
                          child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 18)),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Center(
                        child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        team.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${matches.length} match${matches.length > 1 ? 's' : ''} au programme',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (team.country.isHost)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kGold.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '🏟️ HÔTE',
                      style: TextStyle(
                        color: _kGold,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Matchs de l'équipe
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: matches.map((match) {
                final opponent = match.homeTeamId == team.id
                    ? state.teamById(match.awayTeamId)
                    : state.teamById(match.homeTeamId);
                final isHome = match.homeTeamId == team.id;

                return _TeamMatchRow(
                  match: match,
                  opponent: opponent,
                  isHome: isHome,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MatchDetailPage(matchId: match.id),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamMatchRow extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? opponent;
  final bool isHome;
  final VoidCallback onTap;

  const _TeamMatchRow({
    required this.match,
    required this.opponent,
    required this.isHome,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
          ),
        ),
        child: Row(
          children: [
            // Date
            SizedBox(
              width: 60,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('dd/MM').format(match.scheduledAt),
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    DateFormat('HH:mm').format(match.scheduledAt),
                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Adversaire
            Expanded(
              child: Row(
                children: [
                  Text(
                    isHome ? 'vs' : '@',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                  const SizedBox(width: 6),
                  if (opponent != null)
                    Text(opponent!.country.flagEmoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      opponent?.shortName ?? '---',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Score / Statut
            if (match.status.isLive)
              const Text(
                'LIVE',
                style: TextStyle(color: _kRed, fontWeight: FontWeight.bold, fontSize: 11),
              )
            else if (match.status.isCompleted)
              Text(
                match.displayScore,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              )
            else
              Text(
                isHome ? 'Domicile' : 'Extérieur',
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),

            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.white24, size: 16),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ CARTE MATCH (Vue par jour)
// ═══════════════════════════════════════════════════════════════════════════

class _ScheduleMatchCard extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final AfconStadium? stadium;
  final VoidCallback onTap;

  const _ScheduleMatchCard({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
    required this.stadium,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;
    final isFinished = match.status.isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isLive ? _kRed.withOpacity(0.08) : _kCardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLive ? _kRed.withOpacity(0.4) : Colors.white12,
              ),
            ),
            child: Column(
              children: [
                // Ligne 1 : Heure + Stade
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isLive
                            ? _kRed
                            : isFinished
                                ? _kGreen.withOpacity(0.2)
                                : _kGold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isLive
                            ? "LIVE ${match.currentMinute ?? 0}'"
                            : isFinished
                                ? 'TERMINÉ'
                                : DateFormat('HH:mm').format(match.scheduledAt),
                        style: TextStyle(
                          color: isLive ? Colors.white : isFinished ? _kGreen : _kGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (stadium != null)
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Icon(Icons.location_on, color: Colors.white38, size: 12),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${stadium?.name ?? 'Stade'} · ${stadium?.city ?? '—'}',
                                style: const TextStyle(color: Colors.white38, fontSize: 10),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Ligne 2 : Équipes + Score
                Row(
                  children: [
                    // Domicile
                    Expanded(
                      child: _ScheduleTeamRow(
                        team: homeTeam,
                        score: match.homeScore,
                        isWinner: isFinished && (match.homeScore ?? 0) > (match.awayScore ?? 0),
                      ),
                    ),

                    // Score central
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          match.status == MatchStatus.upcoming
                              ? 'VS'
                              : '${match.homeScore ?? 0} - ${match.awayScore ?? 0}',
                          style: TextStyle(
                            color: isLive ? _kRed : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),

                    // Extérieur
                    Expanded(
                      child: _ScheduleTeamRow(
                        team: awayTeam,
                        score: match.awayScore,
                        isWinner: isFinished && (match.awayScore ?? 0) > (match.homeScore ?? 0),
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleTeamRow extends StatelessWidget {
  final AfconTeam? team;
  final int? score;
  final bool isWinner;
  final bool alignEnd;

  const _ScheduleTeamRow({
    required this.team,
    required this.score,
    required this.isWinner,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Text('---', style: TextStyle(color: Colors.white38));
    }

    return Row(
      mainAxisAlignment: alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!alignEnd) ...[
          Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            team!.shortName,
            style: TextStyle(
              color: isWinner ? _kGold : Colors.white,
              fontWeight: isWinner ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          ),
        ),
        if (alignEnd) ...[
          const SizedBox(width: 8),
          Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 22)),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔍 BOTTOM SHEET FILTRES
// ═══════════════════════════════════════════════════════════════════════════

class _ScheduleFilterSheet extends StatelessWidget {
  final ScheduleFilter currentFilter;
  final AfconCountry? hostCountryFilter;
  final String? teamIdFilter;
  final List<AfconTeam> teams;
  final ValueChanged<ScheduleFilter> onFilterChanged;
  final ValueChanged<AfconCountry?> onHostCountryChanged;
  final ValueChanged<String?> onTeamChanged;
  final VoidCallback onReset;

  const _ScheduleFilterSheet({
    required this.currentFilter,
    required this.hostCountryFilter,
    required this.teamIdFilter,
    required this.teams,
    required this.onFilterChanged,
    required this.onHostCountryChanged,
    required this.onTeamChanged,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: _kDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Titre
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.filter_list, color: _kGold),
                const SizedBox(width: 8),
                const Text(
                  'Filtres du calendrier',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onReset,
                  child: const Text(
                    'Réinitialiser',
                    style: TextStyle(color: _kRed),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                // ═══ PHASE DE COMPÉTITION ═══
                const _FilterSectionTitle(title: 'Phase de compétition'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOption(
                      label: 'Toutes phases',
                      isSelected: currentFilter == ScheduleFilter.all,
                      onTap: () => onFilterChanged(ScheduleFilter.all),
                    ),
                    _FilterOption(
                      label: 'Phase de groupes',
                      isSelected: currentFilter == ScheduleFilter.groupStage,
                      onTap: () => onFilterChanged(ScheduleFilter.groupStage),
                    ),
                    _FilterOption(
                      label: 'Phase à élimination',
                      isSelected: currentFilter == ScheduleFilter.knockout,
                      onTap: () => onFilterChanged(ScheduleFilter.knockout),
                    ),
                    _FilterOption(
                      label: '🏟️ Pays hôtes uniquement',
                      isSelected: currentFilter == ScheduleFilter.hostsOnly,
                      onTap: () => onFilterChanged(ScheduleFilter.hostsOnly),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ═══ PAYS HÔTE ═══
                const _FilterSectionTitle(title: 'Pays hôte (stade)'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOption(
                      label: 'Tous les stades',
                      isSelected: hostCountryFilter == null,
                      onTap: () => onHostCountryChanged(null),
                    ),
                    _FilterOption(
                      label: '🇰🇪 Kenya',
                      isSelected: hostCountryFilter == AfconCountry.kenya,
                      onTap: () => onHostCountryChanged(
                        hostCountryFilter == AfconCountry.kenya ? null : AfconCountry.kenya,
                      ),
                    ),
                    _FilterOption(
                      label: '🇺🇬 Ouganda',
                      isSelected: hostCountryFilter == AfconCountry.uganda,
                      onTap: () => onHostCountryChanged(
                        hostCountryFilter == AfconCountry.uganda ? null : AfconCountry.uganda,
                      ),
                    ),
                    _FilterOption(
                      label: '🇹🇿 Tanzanie',
                      isSelected: hostCountryFilter == AfconCountry.tanzania,
                      onTap: () => onHostCountryChanged(
                        hostCountryFilter == AfconCountry.tanzania ? null : AfconCountry.tanzania,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ═══ ÉQUIPE SPÉCIFIQUE ═══
                const _FilterSectionTitle(title: 'Équipe spécifique'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  value: teamIdFilter,
                  decoration: InputDecoration(
                    hintText: 'Sélectionner une équipe',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.08),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _kGold),
                    ),
                  ),
                  dropdownColor: _kSurface,
                  icon: const Icon(Icons.arrow_drop_down, color: _kGold),
                  style: const TextStyle(color: Colors.white),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Toutes les équipes')),
                    ...teams.map((t) => DropdownMenuItem(
                      value: t.id,
                      child: Text('${t.country.flagEmoji} ${t.name}'),
                    )),
                  ],
                  onChanged: onTeamChanged,
                ),
              ],
            ),
          ),

          // Bouton appliquer
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGold,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Appliquer les filtres',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  final String title;
  const _FilterSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _FilterOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _kGold : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _kGold : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTATS
// ═══════════════════════════════════════════════════════════════════════════

class _ScheduleLoadingSkeleton extends StatelessWidget {
  const _ScheduleLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        height: 120,
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kGold, strokeWidth: 2),
        ),
      ),
    );
  }
}

class _EmptySchedule extends StatelessWidget {
  const _EmptySchedule();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_busy, size: 72, color: Colors.white24),
          const SizedBox(height: 16),
          const Text(
            'Aucun match trouvé',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Modifiez vos filtres pour voir plus de matchs',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
