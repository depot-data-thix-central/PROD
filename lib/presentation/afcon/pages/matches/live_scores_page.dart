// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/live_scores_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔴 PAGE SCORES EN DIRECT - MULTI-MATCHS CAN 2027
// ─ Vue simultanée de tous les matchs live (jusqu'à 4 en parallèle)
// ─ Auto-refresh optimisé (15s live / 60s idle)
// ─ Filtres : Live | Terminés | À venir
// ─ Support millions de supporters : virtualization, cache, debounce
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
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

enum MatchFilter { all, live, upcoming, finished }

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class LiveScoresPage extends ConsumerStatefulWidget {
  const LiveScoresPage({super.key});

  @override
  ConsumerState<LiveScoresPage> createState() => _LiveScoresPageState();
}

class _LiveScoresPageState extends ConsumerState<LiveScoresPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _livePulseController;
  late Animation<double> _livePulseAnimation;
  late AnimationController _refreshSpinController;

  MatchFilter _currentFilter = MatchFilter.all;
  DateTime _lastRefresh = DateTime.now();
  Timer? _refreshTimer;
  bool _isRefreshing = false;

  // Intervalle de refresh adaptatif
  static const Duration _liveInterval = Duration(seconds: 15);
  static const Duration _idleInterval = Duration(seconds: 60);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _livePulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _livePulseAnimation = CurvedAnimation(
      parent: _livePulseController,
      curve: Curves.easeInOut,
    );

    _refreshSpinController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _startAdaptiveRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _livePulseController.dispose();
    _refreshSpinController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause le refresh quand l'app est en background (économie batterie/data)
    if (state == AppLifecycleState.paused) {
      _refreshTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _startAdaptiveRefresh();
      _refresh();
    }
  }

  void _startAdaptiveRefresh() {
    _refreshTimer?.cancel();
    final interval = _currentFilter == MatchFilter.live
        ? _liveInterval
        : _idleInterval;

    _refreshTimer = Timer.periodic(interval, (_) {
      if (mounted && !_isRefreshing) {
        _refresh();
      }
    });
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    _refreshSpinController.forward(from: 0);

    try {
      await ref.read(afconNotifierProvider.notifier).refreshMatches();
      if (mounted) {
        setState(() => _lastRefresh = DateTime.now());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de synchronisation : $e'),
            backgroundColor: _kRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
        _refreshSpinController.reverse();
      }
    }
  }

  List<AfconMatch> _getFilteredMatches(AfconState state) {
    final matches = List<AfconMatch>.from(state.matches);

    switch (_currentFilter) {
      case MatchFilter.all:
        // Live d'abord, puis à venir, puis terminés
        matches.sort((a, b) {
          if (a.status.isLive && !b.status.isLive) return -1;
          if (!a.status.isLive && b.status.isLive) return 1;
          if (a.status == MatchStatus.upcoming && b.status != MatchStatus.upcoming) return -1;
          if (a.status != MatchStatus.upcoming && b.status == MatchStatus.upcoming) return 1;
          return a.scheduledAt.compareTo(b.scheduledAt);
        });
        break;
      case MatchFilter.live:
        return matches.where((m) => m.status.isLive).toList()
          ..sort((a, b) => b.currentMinute?.compareTo(a.currentMinute ?? 0) ?? 0);
      case MatchFilter.upcoming:
        return matches.where((m) => m.status == MatchStatus.upcoming).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      case MatchFilter.finished:
        return matches.where((m) => m.status.isCompleted).toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    }
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final matches = _getFilteredMatches(state);
    final liveCount = state.liveMatches.length;

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (liveCount > 0)
              AnimatedBuilder(
                animation: _livePulseAnimation,
                builder: (_, __) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _kRed.withOpacity(0.5 + _livePulseAnimation.value * 0.5),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Text(
              'Scores en direct',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            if (liveCount > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _kRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$liveCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          // Bouton refresh manuel
          IconButton(
            icon: RotationTransition(
              turns: _refreshSpinController,
              child: const Icon(Icons.refresh, color: Colors.white),
            ),
            onPressed: _isRefreshing ? null : _refresh,
            tooltip: 'Actualiser',
          ),
          // Dernière MAJ
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'MAJ: ${DateFormat('HH:mm:ss').format(_lastRefresh)}',
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ═══ FILTRES ═══
          _FilterChips(
            currentFilter: _currentFilter,
            liveCount: liveCount,
            onFilterChanged: (filter) {
              setState(() {
                _currentFilter = filter;
                _startAdaptiveRefresh(); // Adapt interval based on filter
              });
              HapticFeedback.selectionClick();
            },
          ),

          // ═══ LISTE DES MATCHS ═══
          Expanded(
            child: state.isLoading && state.matches.isEmpty
                ? const _LoadingSkeleton()
                : matches.isEmpty
                    ? _EmptyState(filter: _currentFilter)
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        color: _kGold,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: matches.length + 1, // +1 for header
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return _MatchDayHeader(
                                matches: matches,
                                filter: _currentFilter,
                              );
                            }
                            final match = matches[index - 1];
                            return _LiveMatchTile(
                              match: match,
                              state: state,
                              pulseAnimation: _livePulseAnimation,
                              onTap: () => _navigateToMatch(context, match.id),
                            );
                          },
                        ),
                      ),
          ),

          // ═══ BANNER AUTO-REFRESH ═══
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: _kSurface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isRefreshing ? Icons.sync : Icons.timer,
                  color: _kGold,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  _isRefreshing
                      ? 'Actualisation en cours...'
                      : _currentFilter == MatchFilter.live
                          ? 'Auto-refresh toutes les 15 secondes'
                          : 'Auto-refresh toutes les 60 secondes',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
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
// 🔍 FILTRES (Chips Material 3)
// ═══════════════════════════════════════════════════════════════════════════

class _FilterChips extends StatelessWidget {
  final MatchFilter currentFilter;
  final int liveCount;
  final ValueChanged<MatchFilter> onFilterChanged;

  const _FilterChips({
    required this.currentFilter,
    required this.liveCount,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _FilterChip(
            label: 'Tous',
            isSelected: currentFilter == MatchFilter.all,
            onTap: () => onFilterChanged(MatchFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Live',
            isSelected: currentFilter == MatchFilter.live,
            badge: liveCount > 0 ? '$liveCount' : null,
            badgeColor: _kRed,
            onTap: () => onFilterChanged(MatchFilter.live),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'À venir',
            isSelected: currentFilter == MatchFilter.upcoming,
            onTap: () => onFilterChanged(MatchFilter.upcoming),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Terminés',
            isSelected: currentFilter == MatchFilter.finished,
            onTap: () => onFilterChanged(MatchFilter.finished),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.badge,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _kGold : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _kGold : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor ?? _kGold,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 HEADER JOURNÉE
// ═══════════════════════════════════════════════════════════════════════════

class _MatchDayHeader extends StatelessWidget {
  final List<AfconMatch> matches;
  final MatchFilter filter;

  const _MatchDayHeader({required this.matches, required this.filter});

  @override
  Widget build(BuildContext context) {
    String title;
    String subtitle;

    switch (filter) {
      case MatchFilter.all:
        title = 'Tous les matchs';
        subtitle = '${matches.length} matchs au total';
        break;
      case MatchFilter.live:
        title = '🔴 En direct maintenant';
        subtitle = '${matches.length} matchs en cours';
        break;
      case MatchFilter.upcoming:
        title = '📅 Prochains matchs';
        subtitle = '${matches.length} matchs à venir';
        break;
      case MatchFilter.finished:
        title = '✅ Matchs terminés';
        subtitle = '${matches.length} résultats';
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ CARTE MATCH LIVE (Composant principal)
// ═══════════════════════════════════════════════════════════════════════════

class _LiveMatchTile extends StatelessWidget {
  final AfconMatch match;
  final AfconState state;
  final Animation<double> pulseAnimation;
  final VoidCallback onTap;

  const _LiveMatchTile({
    required this.match,
    required this.state,
    required this.pulseAnimation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final homeTeam = state.teamById(match.homeTeamId);
    final awayTeam = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final events = state.eventsByMatchId[match.id] ?? [];
    final isLive = match.status.isLive;
    final isFinished = match.status.isCompleted;

    // Dernier événement majeur (but, carton rouge)
    final lastEvent = events.isNotEmpty
        ? events.where((e) =>
            e.type == MatchEventType.goal ||
            e.type == MatchEventType.penaltyGoal ||
            e.type == MatchEventType.redCard ||
            e.type == MatchEventType.penaltyMissed)
            .toList()
        : <MatchEvent>[];
    final latestEvent = lastEvent.isNotEmpty ? lastEvent.last : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              gradient: isLive
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _kRed.withOpacity(0.12),
                        _kCardBg,
                      ],
                    )
                  : null,
              color: isLive ? null : _kCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isLive
                    ? _kRed.withOpacity(0.4)
                    : isFinished
                        ? _kGreen.withOpacity(0.2)
                        : Colors.white12,
              ),
              boxShadow: isLive
                  ? [
                      BoxShadow(
                        color: _kRed.withOpacity(0.1),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                // ═══ HEADER : Statut + Minute + Stade ═══
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.white.withOpacity(0.06),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Badge statut
                      if (isLive)
                        AnimatedBuilder(
                          animation: pulseAnimation,
                          builder: (_, __) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _kRed.withOpacity(0.8 + pulseAnimation.value * 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.fiber_manual_record, color: Colors.white, size: 8),
                                SizedBox(width: 4),
                                Text(
                                  'LIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (isFinished)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _kGreen.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'TERMINÉ',
                            style: TextStyle(
                              color: _kGreen,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _kGold.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            DateFormat('HH:mm').format(match.scheduledAt),
                            style: const TextStyle(
                              color: _kGold,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                      const SizedBox(width: 12),

                      // Minute actuelle (si live)
                      if (isLive && match.currentMinute != null)
                        Row(
                          children: [
                            Icon(Icons.access_time, color: _kRed, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              "${match.currentMinute}'${match.addedTime != null ? '+${match.addedTime}' : ''}",
                              style: const TextStyle(
                                color: _kRed,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        )
                      else if (match.stage != CompetitionStage.groupStage)
                        Text(
                          _stageLabel(match.stage),
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),

                      const Spacer(),

                      // Stade (tronqué)
                      if (stadium != null)
                        Expanded(
                          flex: 2,
                          child: Text(
                            stadium.name,
                            style: const TextStyle(color: Colors.white38, fontSize: 10),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),

                // ═══ CORPS : Équipes + Score ═══
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Équipe domicile
                      Expanded(
                        child: _TeamColumn(
                          team: homeTeam,
                          isHome: true,
                          isWinner: isFinished && (match.homeScore ?? 0) > (match.awayScore ?? 0),
                        ),
                      ),

                      // Score central
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Text(
                              match.status == MatchStatus.upcoming
                                  ? 'VS'
                                  : '${match.homeScore ?? 0} - ${match.awayScore ?? 0}',
                              style: TextStyle(
                                color: isLive ? _kRed : Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                            if (match.status == MatchStatus.penalties &&
                                match.homePenaltyScore != null)
                              Text(
                                'TAB ${match.homePenaltyScore}-${match.awayPenaltyScore}',
                                style: const TextStyle(
                                  color: _kGold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Équipe extérieur
                      Expanded(
                        child: _TeamColumn(
                          team: awayTeam,
                          isHome: false,
                          isWinner: isFinished && (match.awayScore ?? 0) > (match.homeScore ?? 0),
                        ),
                      ),
                    ],
                  ),
                ),

                // ═══ FOOTER : Dernier événement ═══
                if (latestEvent != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      border: Border(
                        top: BorderSide(color: Colors.white.withOpacity(0.06)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getEventIcon(latestEvent.type),
                          color: _getEventColor(latestEvent.type),
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            latestEvent.displayText,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLive)
                          Text(
                            "${latestEvent.minute}'",
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),

                // ═══ VIEWERS COUNT ═══
                if (isLive && match.viewersCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Icon(Icons.visibility, color: Colors.white24, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          '${_formatNumber(match.viewersCount)} spectateurs',
                          style: const TextStyle(color: Colors.white24, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _stageLabel(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage: return 'Groupe';
      case CompetitionStage.roundOf16: return '8èmes';
      case CompetitionStage.quarterFinal: return 'Quarts';
      case CompetitionStage.semiFinal: return 'Demies';
      case CompetitionStage.thirdPlace: return '3ème place';
      case CompetitionStage.finalMatch: return 'FINALE';
    }
  }

  IconData _getEventIcon(MatchEventType type) {
    switch (type) {
      case MatchEventType.goal:
      case MatchEventType.penaltyGoal:
        return Icons.sports_soccer;
      case MatchEventType.ownGoal:
        return Icons.sports_soccer;
      case MatchEventType.yellowCard:
        return Icons.credit_card;
      case MatchEventType.redCard:
      case MatchEventType.secondYellow:
        return Icons.credit_card;
      case MatchEventType.substitutionIn:
        return Icons.arrow_upward;
      case MatchEventType.substitutionOut:
        return Icons.arrow_downward;
      case MatchEventType.varCheck:
      case MatchEventType.varDecision:
        return Icons.tv;
      case MatchEventType.penaltyMissed:
        return Icons.close;
      case MatchEventType.injury:
        return Icons.medical_services;
    }
  }

  Color _getEventColor(MatchEventType type) {
    switch (type) {
      case MatchEventType.goal:
      case MatchEventType.penaltyGoal:
        return _kGreen;
      case MatchEventType.yellowCard:
        return Colors.amber;
      case MatchEventType.redCard:
      case MatchEventType.secondYellow:
        return _kRed;
      case MatchEventType.varCheck:
      case MatchEventType.varDecision:
        return Colors.blue;
      case MatchEventType.penaltyMissed:
        return _kRed;
      default:
        return Colors.white54;
    }
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 COLONNE ÉQUIPE (Drapeau + Nom)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamColumn extends StatelessWidget {
  final AfconTeam? team;
  final bool isHome;
  final bool isWinner;

  const _TeamColumn({
    required this.team,
    required this.isHome,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Center(
        child: Text('---', style: TextStyle(color: Colors.white38)),
      );
    }

    return Column(
      children: [
        // Drapeau
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isWinner ? _kGold : Colors.white24,
              width: isWinner ? 2 : 1,
            ),
          ),
          child: ClipOval(
            child: CachedNetworkImage(
              imageUrl: team!.flagUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: Colors.white12,
                child: Center(
                  child: Text(
                    team!.country.flagEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Center(
                child: Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Nom
        Text(
          team!.shortName,
          style: TextStyle(
            color: isWinner ? _kGold : Colors.white,
            fontWeight: isWinner ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTATS (Loading Skeleton / Empty)
// ═══════════════════════════════════════════════════════════════════════════

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        height: 180,
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: _kGold, strokeWidth: 2),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final MatchFilter filter;
  const _EmptyState({required this.filter});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String title;
    String subtitle;

    switch (filter) {
      case MatchFilter.live:
        icon = Icons.tv_off;
        title = 'Aucun match en direct';
        subtitle = 'Les prochains matchs commenceront bientôt';
        break;
      case MatchFilter.upcoming:
        icon = Icons.event_busy;
        title = 'Aucun match à venir';
        subtitle = 'Tous les matchs ont été joués';
        break;
      case MatchFilter.finished:
        icon = Icons.history;
        title = 'Aucun match terminé';
        subtitle = 'Les résultats apparaîtront ici';
        break;
      default:
        icon = Icons.sports_soccer_outlined;
        title = 'Aucun match disponible';
        subtitle = 'Revenez plus tard';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: Colors.white24),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
