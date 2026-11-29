// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/live_match_card.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔴 WIDGET CARTE MATCH EN DIRECT - RÉUTILISABLE
// ─ Animation pulse LIVE (60fps optimisée)
// ─ Score temps réel + timeline dernier événement
// ─ Barre de possession animée
// ─ Boutons : Suivre / Notifications / Détails
// ─ RepaintBoundary pour millions de supports simultanés
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

// ═══════════════════════════════════════════════════════════════════════════
// 📦 WIDGET PRINCIPAL : LiveMatchCard
// ═══════════════════════════════════════════════════════════════════════════

class LiveMatchCard extends ConsumerStatefulWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final List<MatchEvent> events;
  final VoidCallback? onTap;
  final bool showPossessionBar;
  final bool showFollowButton;
  final bool compact; // Mode compact pour les listes

  const LiveMatchCard({
    super.key,
    required this.match,
    this.homeTeam,
    this.awayTeam,
    this.events = const [],
    this.onTap,
    this.showPossessionBar = true,
    this.showFollowButton = true,
    this.compact = false,
  });

  @override
  ConsumerState<LiveMatchCard> createState() => _LiveMatchCardState();
}

class _LiveMatchCardState extends ConsumerState<LiveMatchCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isFollowing = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    if (widget.match.status.isLive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(LiveMatchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.match.status.isLive && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.match.status.isLive && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  MatchEvent? get _latestKeyEvent {
    if (widget.events.isEmpty) return null;
    final keyEvents = widget.events.where((e) =>
      e.type == MatchEventType.goal ||
      e.type == MatchEventType.penaltyGoal ||
      e.type == MatchEventType.redCard ||
      e.type == MatchEventType.penaltyMissed
    ).toList();
    return keyEvents.isNotEmpty ? keyEvents.last : widget.events.last;
  }

  void _toggleFollow() {
    HapticFeedback.mediumImpact();
    setState(() => _isFollowing = !_isFollowing);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFollowing
              ? '🔔 Vous recevrez les alertes de ce match'
              : 'Alertes désactivées pour ce match',
        ),
        backgroundColor: _isFollowing ? _kGreen : Colors.grey[800],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    final isLive = match.status.isLive;

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap?.call();
          },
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
                        _kCardBg,
                      ],
                    )
                  : null,
              color: isLive ? null : _kCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isLive
                    ? _kRed.withOpacity(0.4)
                    : Colors.white.withOpacity(0.08),
              ),
              boxShadow: isLive
                  ? [
                      BoxShadow(
                        color: _kRed.withOpacity(0.15),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Column(
              children: [
                _buildHeader(isLive),
                if (!widget.compact) const Divider(color: Colors.white12, height: 1),
                _buildTeamsSection(),
                if (widget.showPossessionBar && match.statistics != null && isLive)
                  _buildPossessionBar(match.statistics!),
                if (_latestKeyEvent != null && !widget.compact)
                  _buildEventTicker(_latestKeyEvent!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎯 HEADER : Badge LIVE + Stade + Suivre
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildHeader(bool isLive) {
    final match = widget.match;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Badge statut
          if (isLive)
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (_, __) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.7 + _pulseAnimation.value * 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fiber_manual_record, color: Colors.white, size: 8),
                    const SizedBox(width: 4),
                    Text(
                      "LIVE ${match.currentMinute ?? 0}'",
                      style: const TextStyle(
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
          else if (match.status.isCompleted)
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

          const SizedBox(width: 10),

          // Stade
          Expanded(
            child: Text(
              widget.compact
                  ? _stageLabel(match.stage)
                  : '${_stageLabel(match.stage)}',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Bouton suivre
          if (widget.showFollowButton)
            GestureDetector(
              onTap: _toggleFollow,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _isFollowing
                      ? _kGold.withOpacity(0.2)
                      : Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isFollowing ? _kGold : Colors.white24,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isFollowing ? Icons.notifications_active : Icons.notifications_none,
                      color: _isFollowing ? _kGold : Colors.white54,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isFollowing ? 'Suivi' : 'Suivre',
                      style: TextStyle(
                        color: _isFollowing ? _kGold : Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 👥 SECTION ÉQUIPES + SCORE
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildTeamsSection() {
    final match = widget.match;
    final isFinished = match.status.isCompleted;
    final homeWins = isFinished && (match.homeScore ?? 0) > (match.awayScore ?? 0);
    final awayWins = isFinished && (match.awayScore ?? 0) > (match.homeScore ?? 0);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: widget.compact ? 10 : 14,
      ),
      child: Row(
        children: [
          // Équipe domicile
          Expanded(
            child: _TeamDisplay(
              team: widget.homeTeam,
              isHome: true,
              isWinner: homeWins,
              compact: widget.compact,
            ),
          ),

          // Score central
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 18,
              vertical: widget.compact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: match.status.isLive
                  ? _kRed.withOpacity(0.1)
                  : Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: match.status.isLive
                    ? _kRed.withOpacity(0.3)
                    : Colors.white.withOpacity(0.1),
              ),
            ),
            child: Column(
              children: [
                Text(
                  match.status == MatchStatus.upcoming
                      ? 'VS'
                      : '${match.homeScore ?? 0} - ${match.awayScore ?? 0}',
                  style: TextStyle(
                    color: match.status.isLive ? _kRed : Colors.white,
                    fontSize: widget.compact ? 20 : 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                if (match.status == MatchStatus.penalties &&
                    match.homePenaltyScore != null)
                  Text(
                    'TAB ${match.homePenaltyScore}-${match.awayPenaltyScore}',
                    style: const TextStyle(
                      color: _kGold,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),

          // Équipe extérieur
          Expanded(
            child: _TeamDisplay(
              team: widget.awayTeam,
              isHome: false,
              isWinner: awayWins,
              compact: widget.compact,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📊 BARRE DE POSSESSION
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildPossessionBar(MatchStatistics stats) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${stats.homePossession}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Possession',
                style: TextStyle(color: Colors.white38, fontSize: 10),
              ),
              Text(
                '${stats.awayPossession}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: stats.homePossession,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_kGreen, Color(0xFF00A86B)],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: stats.awayPossession,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_kRed, Color(0xFFFF6B6B)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📰 TICKER DERNIER ÉVÉNEMENT
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildEventTicker(MatchEvent event) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _eventIcon(event.type),
            color: _eventColor(event.type),
            size: 14,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              event.displayText,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔧 HELPERS
  // ═════════════════════════════════════════════════════════════════════

  String _stageLabel(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage: return 'Phase de groupes';
      case CompetitionStage.roundOf16: return '8èmes de finale';
      case CompetitionStage.quarterFinal: return 'Quarts de finale';
      case CompetitionStage.semiFinal: return 'Demi-finales';
      case CompetitionStage.thirdPlace: return 'Match 3ème place';
      case CompetitionStage.finalMatch: return '🏆 FINALE';
    }
  }

  IconData _eventIcon(MatchEventType type) {
    switch (type) {
      case MatchEventType.goal:
      case MatchEventType.penaltyGoal:
      case MatchEventType.ownGoal:
        return Icons.sports_soccer;
      case MatchEventType.yellowCard:
      case MatchEventType.redCard:
      case MatchEventType.secondYellow:
        return Icons.credit_card;
      case MatchEventType.substitutionIn:
      case MatchEventType.substitutionOut:
        return Icons.swap_horiz;
      case MatchEventType.varCheck:
      case MatchEventType.varDecision:
        return Icons.tv;
      case MatchEventType.penaltyMissed:
        return Icons.close;
      case MatchEventType.injury:
        return Icons.medical_services;
    }
  }

  Color _eventColor(MatchEventType type) {
    switch (type) {
      case MatchEventType.goal:
      case MatchEventType.penaltyGoal:
        return _kGreen;
      case MatchEventType.yellowCard:
        return Colors.amber;
      case MatchEventType.redCard:
      case MatchEventType.secondYellow:
      case MatchEventType.penaltyMissed:
        return _kRed;
      case MatchEventType.varCheck:
      case MatchEventType.varDecision:
        return Colors.blueAccent;
      default:
        return Colors.white54;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👤 AFFICHAGE ÉQUIPE (Drapeau + Nom)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamDisplay extends StatelessWidget {
  final AfconTeam? team;
  final bool isHome;
  final bool isWinner;
  final bool compact;

  const _TeamDisplay({
    required this.team,
    required this.isHome,
    required this.isWinner,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Center(
        child: Text('À déterminer', style: TextStyle(color: Colors.white38, fontSize: 11)),
      );
    }

    return Column(
      children: [
        // Drapeau avec bordure animée si gagnant
        Container(
          width: compact ? 44 : 56,
          height: compact ? 44 : 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isWinner ? _kGold : Colors.white.withOpacity(0.2),
              width: isWinner ? 2.5 : 1.5,
            ),
            boxShadow: isWinner
                ? [
                    BoxShadow(
                      color: _kGold.withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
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
                    style: TextStyle(fontSize: compact ? 20 : 26),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Center(
                child: Text(
                  team!.country.flagEmoji,
                  style: TextStyle(fontSize: compact ? 20 : 26),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Nom équipe
        Text(
          team!.shortName,
          style: TextStyle(
            color: isWinner ? _kGold : Colors.white,
            fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
            fontSize: compact ? 11 : 13,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Étoile si gagnant
        if (isWinner && !compact)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.star, color: _kGold, size: 12),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 WIDGET SECONDAIRE : UpcomingMatchCard
// ═══════════════════════════════════════════════════════════════════════════

class UpcomingMatchCard extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback? onTap;

  const UpcomingMatchCard({
    super.key,
    required this.match,
    this.homeTeam,
    this.awayTeam,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final timeUntil = match.timeUntilKickoff;

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap?.call();
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _kGold.withOpacity(0.08),
                  _kCardBg,
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _kGold.withOpacity(0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Compte à rebours
                Row(
                  children: [
                    const Icon(Icons.timer, color: _kGold, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      timeUntil != null
                          ? _formatDuration(timeUntil)
                          : 'Imminent',
                      style: const TextStyle(
                        color: _kGold,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat('dd MMM • HH:mm', 'fr_FR').format(match.scheduledAt),
                      style: const TextStyle(color: Colors.white54, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Équipes
                Row(
                  children: [
                    Expanded(
                      child: _MiniTeamDisplay(team: homeTeam),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        children: [
                          const Text(
                            'VS',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('HH:mm').format(match.scheduledAt),
                            style: const TextStyle(
                              color: _kGold,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _MiniTeamDisplay(team: awayTeam),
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

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return 'Dans ${d.inDays} jour${d.inDays > 1 ? 's' : ''}';
    if (d.inHours > 0) return 'Dans ${d.inHours}h ${d.inMinutes % 60}min';
    return 'Dans ${d.inMinutes} min';
  }
}

class _MiniTeamDisplay extends StatelessWidget {
  final AfconTeam? team;
  const _MiniTeamDisplay({required this.team});

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Center(
        child: Text('TBD', style: TextStyle(color: Colors.white38, fontSize: 10)),
      );
    }

    return Column(
      children: [
        Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(
          team!.shortName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
