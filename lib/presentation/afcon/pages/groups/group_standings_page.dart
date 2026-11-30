// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/groups/group_standings_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏆 CLASSEMENT DES GROUPES CAN 2027
// ─ Table complète avec qualification (Q), élimination (E)
// ─ Critères FIFA : Points → Diff. buts → Buts marqués → Fair-play
// ─ Optimisé pour des millions de viewers (const, lazy, repaint boundaries)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../teams/team_detail_page.dart';
import '../matches/match_detail_page.dart';
import 'package:thix_id/presentation/afcon/core/afcon_colors.dart';
// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CHARTE GRAPHIQUE (partagée avec le module)
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE : CLASSEMENT D'UN GROUPE
// ═══════════════════════════════════════════════════════════════════════════

class GroupStandingsPage extends ConsumerStatefulWidget {
  final GroupLetter letter;
  const GroupStandingsPage({super.key, required this.letter});

  @override
  ConsumerState<GroupStandingsPage> createState() => _GroupStandingsPageState();
}

class _GroupStandingsPageState extends ConsumerState<GroupStandingsPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  bool _showLegend = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final group = state.groupsByLetter[widget.letter.name];
    final teams = state.groupStandings(widget.letter);
    final groupMatches = _getGroupMatches(state);
    final colorIndex = GroupLetter.values.indexOf(widget.letter);
    final groupColor = AfconGroupColors.ordered[colorIndex % AfconGroupColors.ordered.length];

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: groupColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.letter.displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Classement',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showLegend ? Icons.info : Icons.info_outline,
              color: _kGold,
            ),
            onPressed: () => setState(() => _showLegend = !_showLegend),
            tooltip: 'Légende',
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: group == null || teams.isEmpty
            ? const _LoadingState()
            : RefreshIndicator(
                onRefresh: () => ref.read(afconNotifierProvider.notifier).refreshMatches(),
                color: _kGold,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // ═══ En-tête du groupe ═══
                    SliverToBoxAdapter(child: _GroupHeader(
                      letter: widget.letter,
                      color: groupColor,
                      teamsCount: teams.length,
                    )),

                    // ═══ Légende (optionnelle) ═══
                    if (_showLegend)
                      const SliverToBoxAdapter(child: _LegendCard()),

                    // ═══ Table de classement ═══
                    SliverToBoxAdapter(child: _StandingsTable(
                      teams: teams,
                      onTeamTap: (teamId) => _navigateToTeam(context, teamId),
                    )),

                    // ═══ Matchs du groupe ═══
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: Row(
                          children: [
                            Container(width: 4, height: 20, color: groupColor),
                            const SizedBox(width: 8),
                            const Text(
                              'Matchs du groupe',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ═══ Liste des matchs par journée ═══
                    if (groupMatches.isNotEmpty)
                      _GroupMatchesList(
                        matches: groupMatches,
                        state: state,
                        onMatchTap: (matchId) => _navigateToMatch(context, matchId),
                      )
                    else
                      const SliverToBoxAdapter(child: _EmptyMatches()),

                    // ═══ Règles de qualification ═══
                    const SliverToBoxAdapter(child: _QualificationRules()),

                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
      ),
    );
  }

  List<AfconMatch> _getGroupMatches(AfconState state) {
    return state.matches.where((m) => m.groupLetter == widget.letter).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  void _navigateToTeam(BuildContext context, String teamId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TeamDetailPage(teamId: teamId)),
    );
  }

  void _navigateToMatch(BuildContext context, String matchId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MatchDetailPage(matchId: matchId)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏁 EN-TÊTE DU GROUPE
// ═══════════════════════════════════════════════════════════════════════════

class _GroupHeader extends StatelessWidget {
  final GroupLetter letter;
  final Color color;
  final int teamsCount;

  const _GroupHeader({
    required this.letter,
    required this.color,
    required this.teamsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.3), _kCardBg],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    letter.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phase de groupes',
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$teamsCount équipes en lice',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.emoji_events, color: color, size: 32),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Les 2 premiers de chaque groupe se qualifient pour les 8èmes de finale. '
            'Les 4 meilleurs troisièmes sont également qualifiés.',
            style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 TABLE DE CLASSEMENT (Optimisée & accessible)
// ═══════════════════════════════════════════════════════════════════════════

class _StandingsTable extends StatelessWidget {
  final List<AfconTeam> teams;
  final ValueChanged<String> onTeamTap;

  const _StandingsTable({required this.teams, required this.onTeamTap});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            // ═══ En-tête colonnes ═══
            _TableHeader(),
            const Divider(color: Colors.white12, height: 1),

            // ═══ Lignes équipes ═══
            ...List.generate(teams.length, (index) {
              final team = teams[index];
              final position = index + 1;
              final isQualified = position <= 2;
              final isBestThird = position == 3 && team.points >= 4;
              final isEliminated = !isQualified && !isBestThird;

              return _TeamRow(
                team: team,
                position: position,
                isQualified: isQualified,
                isBestThird: isBestThird,
                isEliminated: isEliminated,
                isFirst: index == 0,
                isLast: index == teams.length - 1,
                onTap: () => onTeamTap(team.id),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: const Row(
        children: [
          SizedBox(width: 28, child: Text('#', style: TextStyle(color: Colors.white38, fontSize: 11))),
          Expanded(child: Text('Équipe', style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 32, child: Text('J', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 32, child: Text('G', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 32, child: Text('N', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 32, child: Text('P', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 36, child: Text('DB', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
          SizedBox(width: 36, child: Text('Pts', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11))),
        ],
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  final AfconTeam team;
  final int position;
  final bool isQualified;
  final bool isBestThird;
  final bool isEliminated;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  const _TeamRow({
    required this.team,
    required this.position,
    required this.isQualified,
    required this.isBestThird,
    required this.isEliminated,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  Color get _statusColor {
    if (isQualified) return _kGreen;
    if (isBestThird) return _kGold;
    return _kRed;
  }

  String get _statusLabel {
    if (isQualified) return 'Qualifié';
    if (isBestThird) return 'Meilleur 3ème';
    return 'Éliminé';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.only(
          topLeft: isFirst ? const Radius.circular(16) : Radius.zero,
          topRight: isFirst ? const Radius.circular(16) : Radius.zero,
          bottomLeft: isLast ? const Radius.circular(16) : Radius.zero,
          bottomRight: isLast ? const Radius.circular(16) : Radius.zero,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isLast ? Colors.transparent : Colors.white.withOpacity(0.06),
              ),
            ),
          ),
          child: Row(
            children: [
              // ═══ Position + indicateur ═══
              Container(
                width: 28,
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 24,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: _statusColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      '$position',
                      style: TextStyle(
                        color: isQualified ? Colors.white : Colors.white54,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // ═══ Drapeau + Nom ═══
              Expanded(
                child: Row(
                  children: [
                    // Drapeau
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        width: 28,
                        height: 20,
                        child: CachedNetworkImage(
                          imageUrl: team.flagUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: Colors.white12,
                            child: Center(
                              child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Center(
                            child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Nom + statut
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            team.shortName,
                            style: TextStyle(
                              color: isQualified ? Colors.white : Colors.white70,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (isQualified || isBestThird)
                            Text(
                              _statusLabel,
                              style: TextStyle(
                                color: _statusColor.withOpacity(0.8),
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ═══ Statistiques ═══
              _StatCell(value: team.played),
              _StatCell(value: team.won, color: _kGreen),
              _StatCell(value: team.drawn, color: _kGold),
              _StatCell(value: team.lost, color: _kRed),

              // Différence de buts
              SizedBox(
                width: 36,
                child: Text(
                  team.goalDifference > 0 ? '+${team.goalDifference}' : '${team.goalDifference}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: team.goalDifference > 0
                        ? _kGreen
                        : team.goalDifference < 0
                            ? _kRed
                            : Colors.white54,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),

              // Points
              Container(
                width: 36,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: isQualified
                      ? _kGreen.withOpacity(0.2)
                      : isBestThird
                          ? _kGold.withOpacity(0.2)
                          : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${team.points}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isQualified
                        ? _kGreen
                        : isBestThird
                            ? _kGold
                            : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final int value;
  final Color? color;
  const _StatCell({required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        '$value',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color ?? Colors.white70,
          fontSize: 13,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 MATCHS DU GROUPE (Par journée)
// ═══════════════════════════════════════════════════════════════════════════

class _GroupMatchesList extends StatelessWidget {
  final List<AfconMatch> matches;
  final AfconState state;
  final ValueChanged<String> onMatchTap;

  const _GroupMatchesList({
    required this.matches,
    required this.state,
    required this.onMatchTap,
  });

  @override
  Widget build(BuildContext context) {
    // Regrouper par journée (date)
    final matchesByDate = <DateTime, List<AfconMatch>>{};
    for (final match in matches) {
      final dateKey = DateTime(match.scheduledAt.year, match.scheduledAt.month, match.scheduledAt.day);
      matchesByDate.putIfAbsent(dateKey, () => []).add(match);
    }

    final sortedDates = matchesByDate.keys.toList()..sort();

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final date = sortedDates[index];
          final dayMatches = matchesByDate[date]!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête journée
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, color: _kGold, size: 14),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(date),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Matchs du jour
              ...dayMatches.map((match) {
                final homeTeam = state.teamById(match.homeTeamId);
                final awayTeam = state.teamById(match.awayTeamId);

                return _GroupMatchCard(
                  match: match,
                  homeTeam: homeTeam,
                  awayTeam: awayTeam,
                  onTap: () => onMatchTap(match.id),
                );
              }),
            ],
          );
        },
        childCount: sortedDates.length,
      ),
    );
  }
}

class _GroupMatchCard extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback onTap;

  const _GroupMatchCard({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;
    final isFinished = match.status.isCompleted;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isLive
                  ? _kRed.withOpacity(0.08)
                  : _kCardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLive
                    ? _kRed.withOpacity(0.4)
                    : Colors.white12,
              ),
            ),
            child: Row(
              children: [
                // Heure / Score
                SizedBox(
                  width: 60,
                  child: Column(
                    children: [
                      if (isLive)
                        const _LiveBadge()
                      else if (isFinished)
                        const Text(
                          'TER',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      else
                        Text(
                          DateFormat('HH:mm').format(match.scheduledAt),
                          style: const TextStyle(
                            color: _kGold,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Équipes
                Expanded(
                  child: Column(
                    children: [
                      _TeamScoreRow(
                        team: homeTeam,
                        score: match.homeScore,
                        isWinner: isFinished && (match.homeScore ?? 0) > (match.awayScore ?? 0),
                      ),
                      const SizedBox(height: 8),
                      _TeamScoreRow(
                        team: awayTeam,
                        score: match.awayScore,
                        isWinner: isFinished && (match.awayScore ?? 0) > (match.homeScore ?? 0),
                      ),
                    ],
                  ),
                ),

                // Stade
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  color: Colors.white24,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamScoreRow extends StatelessWidget {
  final AfconTeam? team;
  final int? score;
  final bool isWinner;

  const _TeamScoreRow({
    required this.team,
    required this.score,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Text('---', style: TextStyle(color: Colors.white38));
    }

    return Row(
      children: [
        Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            team!.shortName,
            style: TextStyle(
              color: isWinner ? _kGold : Colors.white,
              fontWeight: isWinner ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (score != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isWinner ? _kGold.withOpacity(0.2) : Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$score',
              style: TextStyle(
                color: isWinner ? _kGold : Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
      ],
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _kRed,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.fiber_manual_record, color: Colors.white, size: 8),
          SizedBox(width: 3),
          Text(
            'LIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ℹ️ LÉGENDE & RÈGLES
// ═══════════════════════════════════════════════════════════════════════════

class _LegendCard extends StatelessWidget {
  const _LegendCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Légende',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          _LegendItem(color: _kGreen, label: 'Qualifié pour les 8èmes de finale'),
          _LegendItem(color: _kGold, label: 'Meilleur 3ème (qualification possible)'),
          _LegendItem(color: _kRed, label: 'Éliminé'),
          const SizedBox(height: 12),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          const Text(
            'J: Joués  •  G: Gagnés  •  N: Nuls  •  P: Perdus',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const Text(
            'DB: Différence de buts  •  Pts: Points',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _QualificationRules extends StatelessWidget {
  const _QualificationRules();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kGold.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rule, color: _kGold, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Critères de classement (FIFA)',
                style: TextStyle(
                  color: _kGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RuleItem(number: '1', text: 'Points obtenus (3V, 1N, 0D)'),
          _RuleItem(number: '2', text: 'Différence de buts générale'),
          _RuleItem(number: '3', text: 'Buts marqués'),
          _RuleItem(number: '4', text: 'Résultat du match entre équipes concernées'),
          _RuleItem(number: '5', text: 'Classement fair-play (cartons)'),
          _RuleItem(number: '6', text: 'Tirage au sort (si nécessaire)'),
        ],
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  final String number;
  final String text;
  const _RuleItem({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: _kGold.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(color: _kGold, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTATS (Loading / Empty)
// ═══════════════════════════════════════════════════════════════════════════

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _kGold),
          SizedBox(height: 16),
          Text('Chargement du classement...', style: TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }
}

class _EmptyMatches extends StatelessWidget {
  const _EmptyMatches();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        children: [
          Icon(Icons.event_note, size: 48, color: Colors.white24),
          SizedBox(height: 12),
          Text(
            'Aucun match programmé',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
