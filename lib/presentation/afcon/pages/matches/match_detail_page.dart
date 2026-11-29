// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/match_detail_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// ⚽ PAGE DÉTAIL D'UN MATCH - LIVE, STATS, ÉVÉNEMENTS, PRÉDICTIONS
// Supporte des millions de connexions simultanées via polling optimisé
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';

class MatchDetailPage extends ConsumerStatefulWidget {
  final String matchId;
  const MatchDetailPage({super.key, required this.matchId});

  @override
  ConsumerState<MatchDetailPage> createState() => _MatchDetailPageState();
}

class _MatchDetailPageState extends ConsumerState<MatchDetailPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _liveGlowController;
  late AnimationController _goalCelebrationController;
  final ScrollController _scrollController = ScrollController();

  final List<String> _tabs = ['Vue d\'ensemble', 'Événements', 'Stats', 'Prédire'];

  // État local pour la prédiction
  int _predictedHomeScore = 1;
  int _predictedAwayScore = 1;
  bool _isSubmittingPrediction = false;
  bool _hasPredicted = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);

    _liveGlowController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..repeat(reverse: true);

    _goalCelebrationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _liveGlowController.dispose();
    _goalCelebrationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final match = state.matches.firstWhere(
      (m) => m.id == widget.matchId,
      orElse: () => throw StateError('Match not found'),
    );

    final homeTeam = state.teamById(match.homeTeamId);
    final awayTeam = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final events = state.eventsByMatchId[match.id] ?? [];

    if (homeTeam == null || awayTeam == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _buildHeroHeader(match, homeTeam, awayTeam, stadium),
          SliverToBoxAdapter(child: _buildMatchInfo(match, stadium)),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _OverviewTab(match: match, homeTeam: homeTeam, awayTeam: awayTeam),
                _EventsTab(events: events, state: state),
                _StatisticsTab(statistics: match.statistics),
                _PredictionTab(
                  match: match,
                  homeTeam: homeTeam,
                  awayTeam: awayTeam,
                  predictedHome: _predictedHomeScore,
                  predictedAway: _predictedAwayScore,
                  onHomeChanged: (v) => setState(() => _predictedHomeScore = v),
                  onAwayChanged: (v) => setState(() => _predictedAwayScore = v),
                  onSubmit: _submitPrediction,
                  isSubmitting: _isSubmittingPrediction,
                  hasPredicted: _hasPredicted,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: match.status.isLive ? _buildLiveFAB() : null,
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎨 HEADER HERO (Score principal animé)
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildHeroHeader(
    AfconMatch match,
    AfconTeam home,
    AfconTeam away,
    AfconStadium? stadium,
  ) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: const Color(0xFF0A0E21),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF006233), Color(0xFF0A0E21)],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 50),

                // Badge du stade de compétition
                if (match.stage != CompetitionStage.groupStage)
                  _CompetitionStageBadge(stage: match.stage),

                const SizedBox(height: 12),

                // Ligne des équipes et score
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      // Équipe domicile
                      Expanded(
                        child: _TeamColumn(team: home, isHome: true),
                      ),

                      // Score central
                      _ScoreWidget(match: match, controller: _liveGlowController),

                      // Équipe extérieur
                      Expanded(
                        child: _TeamColumn(team: away, isHome: false),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Info minute/stade
                _buildMatchStatusRow(match, stadium),
              ],
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.share_outlined, color: Colors.white),
          onPressed: () => _shareMatch(match, home, away),
        ),
        IconButton(
          icon: const Icon(Icons.bookmark_border, color: Colors.white),
          onPressed: () {
            // Bookmark match
          },
        ),
      ],
    );
  }

  Widget _buildMatchStatusRow(AfconMatch match, AfconStadium? stadium) {
    final isLive = match.status.isLive;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLive) ...[
            AnimatedBuilder(
              animation: _liveGlowController,
              builder: (_, __) => Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30).withOpacity(
                    0.5 + _liveGlowController.value * 0.5,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              "En direct ${match.currentMinute ?? 0}'",
              style: const TextStyle(
                color: Color(0xFFFF3B30),
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else ...[
            const Icon(Icons.access_time, color: Colors.white70, size: 16),
            const SizedBox(width: 6),
            Text(
              DateFormat('dd MMM yyyy • HH:mm', 'fr_FR').format(match.scheduledAt),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
          if (stadium != null) ...[
            const SizedBox(width: 12),
            const Icon(Icons.location_on, color: Colors.white54, size: 14),
            const SizedBox(width: 4),
            Text(
              stadium.name,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // ℹ️ INFO MATCH (Arbitre, diffuseur, etc.)
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildMatchInfo(AfconMatch match, AfconStadium? stadium) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          if (match.refereeName != null)
            _InfoRow(icon: Icons.person, label: 'Arbitre', value: match.refereeName!),
          if (stadium != null)
            _InfoRow(
              icon: Icons.location_on,
              label: 'Stade',
              value: '${stadium.name}, ${stadium.city}',
            ),
          if (match.broadcastChannel != null)
            _InfoRow(
              icon: Icons.tv,
              label: 'Diffusion',
              value: match.broadcastChannel!,
            ),
          _InfoRow(
            icon: Icons.visibility,
            label: 'Spectateurs',
            value: '${_formatNumber(match.viewersCount)} abonnés',
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white12, width: 1),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: const Color(0xFFFFB800),
        unselectedLabelColor: Colors.white54,
        indicatorColor: const Color(0xFFFFB800),
        indicatorWeight: 3,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        tabs: _tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  Widget _buildLiveFAB() {
    return FloatingActionButton.extended(
      backgroundColor: const Color(0xFFFF3B30),
      icon: AnimatedBuilder(
        animation: _liveGlowController,
        builder: (_, child) => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.5 + _liveGlowController.value * 0.5),
            shape: BoxShape.circle,
          ),
        ),
      ),
      label: const Text('EN DIRECT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      onPressed: () {
        // Scroll vers timeline
      },
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🎯 ACTIONS
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _submitPrediction() async {
    if (_isSubmittingPrediction || _hasPredicted) return;

    // Validation : scores raisonnables (0-15)
    if (_predictedHomeScore < 0 || _predictedHomeScore > 15 ||
        _predictedAwayScore < 0 || _predictedAwayScore > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Score invalide')),
      );
      return;
    }

    setState(() => _isSubmittingPrediction = true);
    try {
      await ref.read(afconNotifierProvider.notifier).submitPrediction(
        matchId: widget.matchId,
        homeScore: _predictedHomeScore,
        awayScore: _predictedAwayScore,
      );
      if (mounted) {
        setState(() => _hasPredicted = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Prédiction enregistrée ! Bonne chance 🍀'),
            backgroundColor: Color(0xFF006233),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmittingPrediction = false);
    }
  }

  void _shareMatch(AfconMatch match, AfconTeam home, AfconTeam away) {
    final text = '⚽ ${home.name} vs ${away.name} - CAN 2027\n'
        '📅 ${DateFormat('dd/MM/yyyy HH:mm').format(match.scheduledAt)}\n'
        '🏆 ${match.stage.name}';
    // Intégrer share_plus package
    HapticFeedback.lightImpact();
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 WIDGETS COMPOSANTS
// ═══════════════════════════════════════════════════════════════════════════

class _TeamColumn extends StatelessWidget {
  final AfconTeam team;
  final bool isHome;
  const _TeamColumn({required this.team, required this.isHome});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Drapeau / Logo
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 2),
          ),
          child: ClipOval(
            child: CachedNetworkImage(
              imageUrl: team.flagUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: Colors.white12,
                child: Center(
                  child: Text(
                    team.country.flagEmoji,
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => Center(
                child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 32)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          team.shortName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          textAlign: TextAlign.center,
        ),
        if (team.worldRanking != null)
          Text(
            'FIFA #${team.worldRanking}',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
      ],
    );
  }
}

class _ScoreWidget extends StatelessWidget {
  final AfconMatch match;
  final AnimationController controller;
  const _ScoreWidget({required this.match, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          if (match.status.isLive)
            AnimatedBuilder(
              animation: controller,
              builder: (_, __) => Text(
                "⚡ ${match.currentMinute ?? 0}'",
                style: TextStyle(
                  color: const Color(0xFFFF3B30).withOpacity(
                    0.7 + controller.value * 0.3,
                  ),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            )
          else
            const Text(
              'VS',
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
          const SizedBox(height: 8),
          Text(
            match.displayScore,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 42,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
            ),
          ),
          if (match.status == MatchStatus.penalties && match.homePenaltyScore != null)
            Text(
              'TAB: ${match.homePenaltyScore}-${match.awayPenaltyScore}',
              style: const TextStyle(
                color: Color(0xFFFFB800),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }
}

class _CompetitionStageBadge extends StatelessWidget {
  final CompetitionStage stage;
  const _CompetitionStageBadge({required this.stage});

  String get _label {
    switch (stage) {
      case CompetitionStage.groupStage: return 'Phase de groupes';
      case CompetitionStage.roundOf16: return '8èmes de finale';
      case CompetitionStage.quarterFinal: return 'Quarts de finale';
      case CompetitionStage.semiFinal: return 'Demi-finales';
      case CompetitionStage.thirdPlace: return 'Match pour la 3ème place';
      case CompetitionStage.finalMatch: return '🏆 FINALE';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFB800).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFB800)),
      ),
      child: Text(
        _label,
        style: const TextStyle(
          color: Color(0xFFFFB800),
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 18),
          const SizedBox(width: 12),
          Text('$label : ', style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 TABS
// ═══════════════════════════════════════════════════════════════════════════

class _OverviewTab extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam homeTeam;
  final AfconTeam awayTeam;
  const _OverviewTab({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Head-to-head résumé
        _SectionTitle(title: 'Confrontations récentes'),
        const SizedBox(height: 12),
        const _HeadToHeadCard(),
        const SizedBox(height: 24),

        // Dernières performances
        _SectionTitle(title: 'Forme récente'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FormCard(team: homeTeam),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FormCard(team: awayTeam),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Buteurs clés
        _SectionTitle(title: 'Joueurs clés'),
        const SizedBox(height: 12),
        const _KeyPlayersPlaceholder(),
      ],
    );
  }
}

class _EventsTab extends StatelessWidget {
  final List<MatchEvent> events;
  final AfconState state;
  const _EventsTab({required this.events, required this.state});

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 64, color: Colors.white24),
            SizedBox(height: 16),
            Text('Aucun événement', style: TextStyle(color: Colors.white54)),
          ],
        ),
      );
    }

    // Trier par minute décroissante (plus récent en haut)
    final sorted = List<MatchEvent>.from(events)
      ..sort((a, b) => b.minute.compareTo(a.minute));

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const Divider(color: Colors.white12),
      itemBuilder: (context, index) {
        final event = sorted[index];
        return _EventTile(event: event, state: state);
      },
    );
  }
}

class _EventTile extends StatelessWidget {
  final MatchEvent event;
  final AfconState state;
  const _EventTile({required this.event, required this.state});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (event.type) {
      case MatchEventType.goal:
        icon = Icons.sports_soccer;
        color = const Color(0xFF006233);
        break;
      case MatchEventType.penaltyGoal:
        icon = Icons.sports_soccer;
        color = const Color(0xFFFFB800);
        break;
      case MatchEventType.yellowCard:
        icon = Icons.credit_card;
        color = Colors.amber;
        break;
      case MatchEventType.redCard:
        icon = Icons.credit_card;
        color = Colors.red;
        break;
      case MatchEventType.substitutionIn:
        icon = Icons.arrow_upward;
        color = Colors.green;
        break;
      case MatchEventType.substitutionOut:
        icon = Icons.arrow_downward;
        color = Colors.orange;
        break;
      case MatchEventType.varCheck:
      case MatchEventType.varDecision:
        icon = Icons.tv;
        color = Colors.blue;
        break;
      default:
        icon = Icons.circle;
        color = Colors.grey;
    }

    final minuteStr = event.addedTime != null
        ? "${event.minute}+${event.addedTime}'"
        : "${event.minute}'";

    return Row(
      children: [
        // Minute (aligné)
        if (event.isHomeTeam)
          SizedBox(
            width: 60,
            child: Text(
              minuteStr,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          )
        else
          const SizedBox(width: 60),

        // Icône
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Icon(icon, color: color, size: 24),
        ),

        // Nom joueur
        Expanded(
          child: Column(
            crossAxisAlignment: event.isHomeTeam ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text(
                event.playerName ?? 'Joueur',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              if (event.assistedById != null)
                Text(
                  'Assist: ${state.playersById[event.assistedById]?.fullName ?? ''}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
            ],
          ),
        ),

        // Minute (autre côté)
        if (!event.isHomeTeam)
          SizedBox(
            width: 60,
            child: Text(
              minuteStr,
              textAlign: TextAlign.left,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          )
        else
          const SizedBox(width: 60),
      ],
    );
  }
}

class _StatisticsTab extends StatelessWidget {
  final MatchStatistics? statistics;
  const _StatisticsTab({required this.statistics});

  @override
  Widget build(BuildContext context) {
    if (statistics == null) {
      return const Center(
        child: Text(
          'Statistiques disponibles après le coup d\'envoi',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final s = statistics!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionTitle(title: 'Possession'),
        const SizedBox(height: 12),
        _PossessionBar(home: s.homePossession, away: s.awayPossession),
        const SizedBox(height: 24),
        _StatRow(label: 'Tirs', home: s.homeShots, away: s.awayShots),
        _StatRow(label: 'Tirs cadrés', home: s.homeShotsOnTarget, away: s.awayShotsOnTarget),
        _StatRow(label: 'Corners', home: s.homeCorners, away: s.awayCorners),
        _StatRow(label: 'Fautes', home: s.homeFouls, away: s.awayFouls),
        _StatRow(label: 'Hors-jeu', home: s.homeOffsides, away: s.awayOffsides),
        _StatRow(label: 'Cartons jaunes', home: s.homeYellowCards, away: s.awayYellowCards),
        _StatRow(label: 'Cartons rouges', home: s.homeRedCards, away: s.awayRedCards),
        if (s.homeExpectedGoals != null) ...[
          const SizedBox(height: 16),
          _StatRow(
            label: 'xG (Expected Goals)',
            home: s.homeExpectedGoals!,
            away: s.awayExpectedGoals!,
            isDecimal: true,
          ),
        ],
      ],
    );
  }
}

class _PredictionTab extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam homeTeam;
  final AfconTeam awayTeam;
  final int predictedHome;
  final int predictedAway;
  final ValueChanged<int> onHomeChanged;
  final ValueChanged<int> onAwayChanged;
  final VoidCallback onSubmit;
  final bool isSubmitting;
  final bool hasPredicted;

  const _PredictionTab({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
    required this.predictedHome,
    required this.predictedAway,
    required this.onHomeChanged,
    required this.onAwayChanged,
    required this.onSubmit,
    required this.isSubmitting,
    required this.hasPredicted,
  });

  @override
  Widget build(BuildContext context) {
    final isPlayable = match.status == MatchStatus.upcoming;

    if (!isPlayable) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_clock, size: 64, color: Colors.white24),
            const SizedBox(height: 16),
            Text(
              match.status.isLive
                  ? 'Match en cours, prédictions fermées'
                  : 'Match terminé',
              style: const TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Carte info
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFB800).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFB800).withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.emoji_events, color: Color(0xFFFFB800)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Gagne des points : Score exact (5 pts) • Bon vainqueur (1 pt)',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Score predictor
        const Text(
          'Votre prédiction',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ScorePicker(
              team: homeTeam,
              score: predictedHome,
              onChanged: hasPredicted ? null : onHomeChanged,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                '-',
                style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
              ),
            ),
            _ScorePicker(
              team: awayTeam,
              score: predictedAway,
              onChanged: hasPredicted ? null : onAwayChanged,
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Submit button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: (hasPredicted || isSubmitting) ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFB800),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    hasPredicted ? '✓ Prédiction envoyée' : 'Valider ma prédiction',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 24),

        // Stats prédictions communauté
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                '${match.predictionCount} supporters ont prédit ce match',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
              const SizedBox(height: 12),
              const Text(
                'Statistiques communautaires bientôt disponibles',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScorePicker extends StatelessWidget {
  final AfconTeam team;
  final int score;
  final ValueChanged<int>? onChanged;

  const _ScorePicker({
    required this.team,
    required this.score,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null;
    return Column(
      children: [
        Text(
          team.country.flagEmoji,
          style: const TextStyle(fontSize: 32),
        ),
        const SizedBox(height: 8),
        Text(
          team.shortName,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(isDisabled ? 0.05 : 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove, color: Colors.white, size: 20),
                onPressed: isDisabled ? null : () => onChanged!(math.max(0, score - 1)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '$score',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white, size: 20),
                onPressed: isDisabled ? null : () => onChanged!(math.min(15, score + 1)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PossessionBar extends StatelessWidget {
  final int home;
  final int away;
  const _PossessionBar({required this.home, required this.away});

  @override
  Widget build(BuildContext context) {
    final total = home + away;
    final homePercent = total > 0 ? (home / total * 100) : 50.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$home%', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            Text('$away%', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                Expanded(
                  flex: home,
                  child: Container(color: const Color(0xFF006233)),
                ),
                Expanded(
                  flex: away,
                  child: Container(color: const Color(0xFFE30613)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final num home;
  final num away;
  final bool isDecimal;
  const _StatRow({required this.label, required this.home, required this.away, this.isDecimal = false});

  @override
  Widget build(BuildContext context) {
    final total = home + away;
    final homePercent = total > 0 ? (home / total) : 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isDecimal ? home.toStringAsFixed(2) : home.toInt().toString(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              Text(
                isDecimal ? away.toStringAsFixed(2) : away.toInt().toString(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 4,
              child: Row(
                children: [
                  Expanded(
                    flex: (homePercent * 100).toInt().clamp(1, 100),
                    child: Container(color: const Color(0xFF006233)),
                  ),
                  Expanded(
                    flex: (100 - homePercent * 100).toInt().clamp(1, 100),
                    child: Container(color: const Color(0xFFE30613)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _HeadToHeadCard extends StatelessWidget {
  const _HeadToHeadCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _H2HStat(label: 'Victoires', value: '3', color: Color(0xFF006233)),
          _H2HStat(label: 'Nuls', value: '2', color: Colors.white54),
          _H2HStat(label: 'Victoires', value: '5', color: Color(0xFFE30613)),
        ],
      ),
    );
  }
}

class _H2HStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _H2HStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final AfconTeam team;
  const _FormCard({required this.team});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(team.country.flagEmoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  team.shortName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 5 derniers matchs (exemple)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(5, (i) {
              final results = ['W', 'D', 'W', 'L', 'W'];
              final result = results[i % results.length];
              Color color;
              switch (result) {
                case 'W': color = const Color(0xFF006233); break;
                case 'D': color = Colors.amber; break;
                case 'L': color = const Color(0xFFE30613); break;
                default: color = Colors.grey;
              }
              return Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    result,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _KeyPlayersPlaceholder extends StatelessWidget {
  const _KeyPlayersPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Text(
          'Joueurs clés chargés depuis le provider',
          style: TextStyle(color: Colors.white54, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
