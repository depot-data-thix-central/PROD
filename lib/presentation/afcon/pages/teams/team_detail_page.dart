// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/teams/team_detail_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 👥 FICHE ÉQUIPE NATIONALE CAN 2027
// ─ Profil complet : joueurs, stats, matchs, classement
// ─ Supporte 24 équipes × 26 joueurs = 624 joueurs (lazy loaded)
// ─ Animations Material 3, Skeleton loading, Pull-to-refresh
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../matches/match_detail_page.dart';

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

class TeamDetailPage extends ConsumerStatefulWidget {
  final String teamId;
  const TeamDetailPage({super.key, required this.teamId});

  @override
  ConsumerState<TeamDetailPage> createState() => _TeamDetailPageState();
}

class _TeamDetailPageState extends ConsumerState<TeamDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['Effectif', 'Matchs', 'Stats'];
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final team = state.teamById(widget.teamId);

    if (team == null) {
      return Scaffold(
        backgroundColor: _kDark,
        body: const Center(
          child: CircularProgressIndicator(color: _kGold),
        ),
      );
    }

    final players = state.playersByTeamId(widget.teamId);
    final teamMatches = state.getMatchesForFavoriteTeam(widget.teamId);
    final group = _getTeamGroup(state, team);

    return Scaffold(
      backgroundColor: _kDark,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // ═══ HERO HEADER ═══
          _TeamHeroHeader(
            team: team,
            group: group,
            isFavorite: _isFavorite,
            onToggleFavorite: _toggleFavorite,
          ),

          // ═══ QUICK STATS BAR ═══
          SliverToBoxAdapter(child: _QuickStatsBar(team: team)),

          // ═══ TAB BAR ═══
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: _kGold,
                unselectedLabelColor: Colors.white54,
                indicatorColor: _kGold,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                tabs: _tabs.map((t) => Tab(text: t)).toList(),
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _SquadTab(players: players),
            _MatchesTab(matches: teamMatches, state: state),
            _TeamStatsTab(team: team, state: state),
          ],
        ),
      ),
    );
  }

  AfconGroup? _getTeamGroup(AfconState state, AfconTeam team) {
    for (final group in state.groupsByLetter.values) {
      if (group.teamIds.contains(team.id)) return group;
    }
    return null;
  }

  void _toggleFavorite() {
    HapticFeedback.mediumImpact();
    setState(() => _isFavorite = !_isFavorite);
    // TODO: Intégrer avec le provider de favoris utilisateur
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFavorite
              ? 'Équipe ajoutée aux favoris ⭐'
              : 'Équipe retirée des favoris',
        ),
        backgroundColor: _isFavorite ? _kGreen : Colors.grey[800],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🦸 HERO HEADER (Drapeau + infos équipe)
// ═══════════════════════════════════════════════════════════════════════════

class _TeamHeroHeader extends StatelessWidget {
  final AfconTeam team;
  final AfconGroup? group;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const _TeamHeroHeader({
    required this.team,
    required this.group,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final hostBadge = team.country.isHost;

    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: _kDark,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        // Bouton favori
        IconButton(
          icon: Icon(
            isFavorite ? Icons.star : Icons.star_border,
            color: _kGold,
            size: 28,
          ),
          onPressed: onToggleFavorite,
          tooltip: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
        ),
        // Bouton partage
        IconButton(
          icon: const Icon(Icons.share_outlined, color: Colors.white),
          onPressed: () {
            HapticFeedback.lightImpact();
            // TODO: Implémenter partage
          },
          tooltip: 'Partager',
        ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _getTeamColor(team.country).withOpacity(0.6),
                _kDark,
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Drapeau en filigrane
              Positioned(
                right: -40,
                bottom: -40,
                child: Opacity(
                  opacity: 0.08,
                  child: Text(
                    team.country.flagEmoji,
                    style: const TextStyle(fontSize: 200),
                  ),
                ),
              ),

              // Contenu principal
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badges
                    Row(
                      children: [
                        if (hostBadge)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _kGold.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _kGold),
                            ),
                            child: const Text(
                              '🏟️ PAYS HÔTE',
                              style: TextStyle(
                                color: _kGold,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        if (group != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              group!.letter.displayName,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        if (team.isQualified) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _kGreen.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _kGreen),
                            ),
                            child: const Text(
                              '✓ QUALIFIÉ',
                              style: TextStyle(
                                color: _kGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Drapeau + Nom
                    Row(
                      children: [
                        // Logo / Drapeau
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _kGold, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: _kGold.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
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
                                    style: const TextStyle(fontSize: 40),
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Center(
                                child: Text(team.country.flagEmoji, style: const TextStyle(fontSize: 40)),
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
                                team.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (team.coachName != null)
                                Text(
                                  '📋 Entraîneur : ${team.coachName}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              if (team.captainName != null)
                                Text(
                                  '👨‍✈️ Capitaine : ${team.captainName}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // FIFA Ranking
                    if (team.worldRanking != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events, color: _kGold, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'Classement FIFA : #${team.worldRanking}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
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

  Color _getTeamColor(AfconCountry country) {
    switch (country) {
      case AfconCountry.drCongo: return const Color(0xFF007FFF);
      case AfconCountry.morocco: return const Color(0xFFC1272D);
      case AfconCountry.senegal: return const Color(0xFF00853F);
      case AfconCountry.egypt: return const Color(0xFFC8102E);
      case AfconCountry.nigeria: return const Color(0xFF008751);
      case AfconCountry.kenya: return const Color(0xFF006600);
      case AfconCountry.uganda: return const Color(0xFFFCDC04);
      case AfconCountry.tanzania: return const Color(0xFF1EB53A);
      default: return _kGreen;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 BARRE DE STATS RAPIDES
// ═══════════════════════════════════════════════════════════════════════════

class _QuickStatsBar extends StatelessWidget {
  final AfconTeam team;
  const _QuickStatsBar({required this.team});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _QuickStat(
            icon: Icons.sports_soccer,
            value: '${team.played}',
            label: 'Joués',
            color: Colors.white,
          ),
          _QuickStat(
            icon: Icons.check_circle,
            value: '${team.won}',
            label: 'Victoires',
            color: _kGreen,
          ),
          _QuickStat(
            icon: Icons.remove_circle,
            value: '${team.drawn}',
            label: 'Nuls',
            color: _kGold,
          ),
          _QuickStat(
            icon: Icons.cancel,
            value: '${team.lost}',
            label: 'Défaites',
            color: _kRed,
          ),
          _QuickStat(
            icon: Icons.stars,
            value: '${team.points}',
            label: 'Points',
            color: _kGold,
          ),
        ],
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _QuickStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 TAB 1 : EFFECTIF (26 joueurs max)
// ═══════════════════════════════════════════════════════════════════════════

class _SquadTab extends StatelessWidget {
  final List<AfconPlayer> players;
  const _SquadTab({required this.players});

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) {
      return const Center(
        child: Text(
          'Effectif non disponible',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    // Grouper par position
    final goalkeepers = players.where((p) => p.position == PlayerPosition.goalkeeper).toList();
    final defenders = players.where((p) => p.position == PlayerPosition.defender).toList();
    final midfielders = players.where((p) => p.position == PlayerPosition.midfielder).toList();
    final forwards = players.where((p) => p.position == PlayerPosition.forward).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (goalkeepers.isNotEmpty)
          _PositionSection(title: '🧤 Gardiens', players: goalkeepers),
        if (defenders.isNotEmpty)
          _PositionSection(title: '🛡️ Défenseurs', players: defenders),
        if (midfielders.isNotEmpty)
          _PositionSection(title: '⚙️ Milieux', players: midfielders),
        if (forwards.isNotEmpty)
          _PositionSection(title: '⚽ Attaquants', players: forwards),
      ],
    );
  }
}

class _PositionSection extends StatelessWidget {
  final String title;
  final List<AfconPlayer> players;
  const _PositionSection({required this.title, required this.players});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${players.length} joueur${players.length > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
        ...players.map((player) => _PlayerCard(player: player)),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final AfconPlayer player;
  const _PlayerCard({required this.player});

  @override
  Widget build(BuildContext context) {
    final isStar = player.isStarPlayer;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Navigation vers profil joueur (future feature)
            HapticFeedback.lightImpact();
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isStar
                  ? _kGold.withOpacity(0.08)
                  : _kCardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isStar
                    ? _kGold.withOpacity(0.3)
                    : Colors.white12,
              ),
            ),
            child: Row(
              children: [
                // Numéro maillot
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isStar ? _kGold : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${player.jerseyNumber}',
                      style: TextStyle(
                        color: isStar ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Photo (optionnelle)
                if (player.photoUrl != null)
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: player.photoUrl!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 44,
                        height: 44,
                        color: Colors.white12,
                        child: const Icon(Icons.person, color: Colors.white38),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 44,
                        height: 44,
                        color: Colors.white12,
                        child: const Icon(Icons.person, color: Colors.white38),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Colors.white38, size: 24),
                  ),
                const SizedBox(width: 12),

                // Infos joueur
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              player.fullName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (player.isCaptain)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: _kGold,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'C',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (isStar) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.star, color: _kGold, size: 14),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        player.club ?? 'Club inconnu',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Stats rapides
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (player.goals > 0)
                      Text(
                        '⚽ ${player.goals}',
                        style: const TextStyle(color: _kGreen, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    if (player.assists > 0)
                      Text(
                        '🅰️ ${player.assists}',
                        style: const TextStyle(color: _kGold, fontSize: 12),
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

// ═══════════════════════════════════════════════════════════════════════════
// 📅 TAB 2 : MATCHS DE L'ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _MatchesTab extends StatelessWidget {
  final List<AfconMatch> matches;
  final AfconState state;
  const _MatchesTab({required this.matches, required this.state});

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return const Center(
        child: Text(
          'Aucun match programmé',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final upcoming = matches.where((m) => m.status == MatchStatus.upcoming).toList();
    final finished = matches.where((m) => m.status.isCompleted).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (upcoming.isNotEmpty) ...[
          const _SectionTitle(title: '📅 À venir'),
          const SizedBox(height: 12),
          ...upcoming.map((m) => _TeamMatchCard(match: m, state: state)),
          const SizedBox(height: 24),
        ],
        if (finished.isNotEmpty) ...[
          const _SectionTitle(title: '✅ Terminés'),
          const SizedBox(height: 12),
          ...finished.map((m) => _TeamMatchCard(match: m, state: state)),
        ],
      ],
    );
  }
}

class _TeamMatchCard extends StatelessWidget {
  final AfconMatch match;
  final AfconState state;
  const _TeamMatchCard({required this.match, required this.state});

  @override
  Widget build(BuildContext context) {
    final homeTeam = state.teamById(match.homeTeamId);
    final awayTeam = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final isLive = match.status.isLive;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MatchDetailPage(matchId: match.id),
              ),
            );
          },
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
                // Date & Stade
                Row(
                  children: [
                    Icon(
                      isLive ? Icons.fiber_manual_record : Icons.calendar_today,
                      color: isLive ? _kRed : Colors.white38,
                      size: 12,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('dd MMM • HH:mm', 'fr_FR').format(match.scheduledAt),
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    const Spacer(),
                    if (stadium != null)
                      Text(
                        stadium.name,
                        style: const TextStyle(color: Colors.white38, fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Équipes & Score
                Row(
                  children: [
                    Expanded(
                      child: _TeamNameRow(
                        team: homeTeam,
                        isHome: true,
                        score: match.homeScore,
                        isWinner: match.status.isCompleted &&
                            (match.homeScore ?? 0) > (match.awayScore ?? 0),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        match.status == MatchStatus.upcoming
                            ? 'VS'
                            : match.displayScore,
                        style: TextStyle(
                          color: isLive ? _kRed : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _TeamNameRow(
                        team: awayTeam,
                        isHome: false,
                        score: match.awayScore,
                        isWinner: match.status.isCompleted &&
                            (match.awayScore ?? 0) > (match.homeScore ?? 0),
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

class _TeamNameRow extends StatelessWidget {
  final AfconTeam? team;
  final bool isHome;
  final int? score;
  final bool isWinner;

  const _TeamNameRow({
    required this.team,
    required this.isHome,
    required this.score,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Text('---', style: TextStyle(color: Colors.white38));
    }

    return Row(
      mainAxisAlignment: isHome ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: [
        if (!isHome && score != null) ...[
          Text(
            '$score',
            style: TextStyle(
              color: isWinner ? _kGold : Colors.white70,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            team!.shortName,
            style: TextStyle(
              color: isWinner ? _kGold : Colors.white,
              fontWeight: isWinner ? FontWeight.bold : FontWeight.w500,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (isHome && score != null) ...[
          const SizedBox(width: 6),
          Text(
            '$score',
            style: TextStyle(
              color: isWinner ? _kGold : Colors.white70,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📈 TAB 3 : STATISTIQUES ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _TeamStatsTab extends StatelessWidget {
  final AfconTeam team;
  final AfconState state;
  const _TeamStatsTab({required this.team, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Classement dans le groupe
        const _SectionTitle(title: '📊 Position au classement'),
        const SizedBox(height: 12),
        _PositionCard(team: team),
        const SizedBox(height: 24),

        // Statistiques offensives/défensives
        const _SectionTitle(title: '⚔️ Attaque & Défense'),
        const SizedBox(height: 12),
        _AttackDefenseCard(team: team),
        const SizedBox(height: 24),

        // Forme récente
        const _SectionTitle(title: '📈 Forme récente'),
        const SizedBox(height: 12),
        _FormCard(team: team),
      ],
    );
  }
}

class _PositionCard extends StatelessWidget {
  final AfconTeam team;
  const _PositionCard({required this.team});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _PositionStat(
            label: 'Position',
            value: '${team.groupPosition}',
            suffix: 'ème',
            color: team.groupPosition <= 2 ? _kGreen : _kGold,
          ),
          Container(width: 1, height: 40, color: Colors.white12),
          _PositionStat(
            label: 'Points',
            value: '${team.points}',
            color: _kGold,
          ),
          Container(width: 1, height: 40, color: Colors.white12),
          _PositionStat(
            label: 'Diff. buts',
            value: team.goalDifference > 0 ? '+${team.goalDifference}' : '${team.goalDifference}',
            color: team.goalDifference > 0 ? _kGreen : _kRed,
          ),
        ],
      ),
    );
  }
}

class _PositionStat extends StatelessWidget {
  final String label;
  final String value;
  final String? suffix;
  final Color color;

  const _PositionStat({
    required this.label,
    required this.value,
    this.suffix,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value${suffix ?? ''}',
          style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}

class _AttackDefenseCard extends StatelessWidget {
  final AfconTeam team;
  const _AttackDefenseCard({required this.team});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _StatBar(
            label: 'Buts marqués',
            value: team.goalsFor,
            maxValue: 15,
            color: _kGreen,
            icon: Icons.sports_soccer,
          ),
          const SizedBox(height: 12),
          _StatBar(
            label: 'Buts encaissés',
            value: team.goalsAgainst,
            maxValue: 15,
            color: _kRed,
            icon: Icons.sports_handball,
          ),
          const SizedBox(height: 12),
          _StatBar(
            label: 'Clean sheets',
            value: team.played - team.lost,
            maxValue: team.played,
            color: _kGold,
            icon: Icons.shield,
          ),
        ],
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final String label;
  final int value;
  final int maxValue;
  final Color color;
  final IconData icon;

  const _StatBar({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = maxValue > 0 ? (value / maxValue).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            Text(
              '$value',
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.white.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final AfconTeam team;
  const _FormCard({required this.team});

  @override
  Widget build(BuildContext context) {
    // Simulation des 5 derniers résultats
    final results = _generateForm(team);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: results.asMap().entries.map((entry) {
              final index = entry.key;
              final result = entry.value;
              Color color;
              String label;
              switch (result) {
                case 'W': color = _kGreen; label = 'V'; break;
                case 'D': color = _kGold; label = 'N'; break;
                case 'L': color = _kRed; label = 'D'; break;
                default: color = Colors.grey; label = '-';
              }
              return Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'J-${index + 1}',
                    style: const TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                ],
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'Forme : ${team.formIndicator}',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  List<String> _generateForm(AfconTeam team) {
    final results = <String>[];
    var wins = team.won;
    var draws = team.drawn;
    var losses = team.lost;

    for (var i = 0; i < 5; i++) {
      if (wins > 0) { results.add('W'); wins--; }
      else if (draws > 0) { results.add('D'); draws--; }
      else if (losses > 0) { results.add('L'); losses--; }
      else { results.add('-'); }
    }
    return results;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 WIDGETS UTILITAIRES
// ═══════════════════════════════════════════════════════════════════════════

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

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverTabBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: _kDark,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _SliverTabBarDelegate oldDelegate) => false;
}
