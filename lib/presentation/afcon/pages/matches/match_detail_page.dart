// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/match_detail_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏟️ FICHE MATCH CAN 2027 — v2 (remplace l'existant, route inchangée)
// ─ FIN DU FAKE : H2H / forme / joueurs clés calculés (afcon_h2h_model)
// ─ 6 onglets : Résumé · Événements · Stats · Compositions · Confrontations ·
//   Pronostic
// ─ Hero animé (pulse live), CTA : 🔔 suivre / 🎟️ billets / 🚌 y aller / 📤
// ─ Partage RÉEL : share_plus + export .ics + copie lien + Google Agenda
// ─ Mode anti-spoiler (score masqué, tap pour révéler)
// ─ Compositions : terrain 2D (paire 5) — loader branché en paire 8
// ─ Lifecycle : pause/reprise de la loop live, pull-to-refresh
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/afcon_match_theme.dart';
import '../../models/afcon_h2h_model.dart';
import '../../models/afcon_lineup_model.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_favorites_provider.dart';
import '../../providers/afcon_match_provider.dart';
import '../../services/afcon_ics_service.dart';
import '../../services/afcon_timezone_service.dart';
import '../../widgets/lineup_pitch_widget.dart';

/// Source des compositions. ⚠️ Stub tant que le provider matchs (paire 8)
/// n'expose pas /matches/{id}/lineups : null → placeholder propre du terrain.
final afconMatchLineupsProvider =
    FutureProvider.family.autoDispose<AfconMatchLineups?, String>(
        (ref, matchId) async => null);

class MatchDetailPage extends ConsumerStatefulWidget {
  const MatchDetailPage({super.key, required this.matchId});
  final String matchId;

  @override
  ConsumerState<MatchDetailPage> createState() => _MatchDetailPageState();
}

class _MatchDetailPageState extends ConsumerState<MatchDetailPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController =
      TabController(length: 6, vsync: this);
  late final AnimationController _liveGlow = AnimationController(
    vsync: this,
    duration: AfconMatchTheme.livePulse,
  )..repeat(reverse: true);

  bool _spoilerFree = false;
  bool _revealed = false;
  int _lineupSide = 0; // 0 = domicile, 1 = extérieur
  int _predHome = 1, _predAway = 1;
  bool _hasPredicted = false, _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(
        () => ref.read(afconNotifierProvider.notifier).ensureLoaded());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(afconNotifierProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.stopLiveRefresh();
    } else if (state == AppLifecycleState.resumed) {
      notifier.resumeLiveRefresh();
      notifier.refreshMatches();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _liveGlow.dispose();
    super.dispose();
  }

  Rect? _shareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: AfconMatchTheme.surface,
      content: Text(message, style: const TextStyle(color: Colors.white)),
    ));
  }

  // ─── Actions réelles ───

  void _share(AfconMatch m, AfconTeam? home, AfconTeam? away,
      AfconStadium? stadium) {
    final prefs = ref.read(afconTimezoneProvider);
    final text = '⚽ ${home?.name ?? '?'} vs ${away?.name ?? '?'} — CAN 2027\n'
        '📅 ${AfconTimezoneService.kickoffLabel(m.scheduledAt, prefs)}\n'
        '${m.status.isCompleted || m.status.isLive ? '🔢 ${m.displayScore}\n' : ''}'
        '${stadium != null ? '🏟️ ${stadium.name}, ${stadium.city}\n' : ''}'
        '🔗 ${AfconIcsService.webBaseUrl}/afcon/match/${m.id}';
    Share.share(text,
        subject: 'CAN 2027 — ${home?.shortName ?? '?'} vs '
            '${away?.shortName ?? '?'}',
        sharePositionOrigin: _shareOrigin());
  }

  Future<void> _exportIcs(AfconMatch m, AfconTeam? home, AfconTeam? away,
      AfconStadium? stadium) async {
    try {
      await AfconIcsService.shareMatch(m,
          home: home,
          away: away,
          stadium: stadium,
          sharePositionOrigin: _shareOrigin());
    } catch (e) {
      _snack('Export impossible : $e');
    }
  }

  Future<void> _copyLink(AfconMatch m) async {
    await Clipboard.setData(ClipboardData(
        text: '${AfconIcsService.webBaseUrl}/afcon/match/${m.id}'));
    _snack('🔗 Lien du match copié');
  }

  Future<void> _copyGoogleCalendar(AfconMatch m, AfconTeam? home,
      AfconTeam? away, AfconStadium? stadium) async {
    final uri = AfconIcsService.googleCalendarUri(m,
        home: home, away: away, stadium: stadium);
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    _snack('📅 Lien Google Agenda copié — ouvrez-le pour ajouter le match');
  }

  void _toggleFollow(AfconMatch m) {
    HapticFeedback.selectionClick();
    final followed =
        ref.read(afconFavoritesProvider.notifier).toggleFollowMatch(m);
    _snack(followed
        ? '🔔 Rappels activés pour ce match'
        : '🔕 Rappels désactivés');
  }

  Future<void> _submitPrediction(AfconMatch m) async {
    if (_submitting || _hasPredicted) return;
    setState(() => _submitting = true);
    try {
      await ref.read(afconNotifierProvider.notifier).submitPrediction(
            matchId: m.id,
            homeScore: _predHome,
            awayScore: _predAway,
          );
      if (!mounted) return;
      setState(() => _hasPredicted = true);
      _snack('Prédiction enregistrée ! Bonne chance 🍀');
    } catch (e) {
      _snack('Erreur : $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🏗️ BUILD
  // ═══════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final match =
        state.matches.where((m) => m.id == widget.matchId).firstOrNull;

    if (match == null) {
      return Scaffold(
        backgroundColor: AfconMatchTheme.midnightBlack,
        appBar: AppBar(
            backgroundColor: AfconMatchTheme.midnightBlack,
            title: const Text('Match', style: AfconMatchTheme.heroTitle)),
        body: Center(
          child: state.isLoading
              ? const CircularProgressIndicator(
                  color: AfconMatchTheme.primaryGold)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sports_soccer_outlined,
                        size: 56, color: AfconMatchTheme.textDisabled),
                    const SizedBox(height: 12),
                    const Text('Match introuvable',
                        style: AfconMatchTheme.sectionTitle),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AfconMatchTheme.primaryGold,
                          side: const BorderSide(
                              color: AfconMatchTheme.primaryGold)),
                      onPressed: () => ref
                          .read(afconNotifierProvider.notifier)
                          .refreshMatches(),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
        ),
      );
    }

    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final events = state.eventsByMatchId[match.id] ?? const <MatchEvent>[];
    final lineups = ref.watch(afconMatchLineupsProvider(match.id)).value;
    final followed = ref.watch(isMatchFollowedProvider(match.id));
    final prefs = ref.watch(afconTimezoneProvider);
    final brief = AfconPreMatchBrief.compute(
        match, state.matches, state.eventsByMatchId);
    final masked = _spoilerFree &&
        !_revealed &&
        match.status != MatchStatus.upcoming;

    return Scaffold(
      backgroundColor: AfconMatchTheme.midnightBlack,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AfconMatchTheme.midnightBlack,
            actions: [
              IconButton(
                tooltip: followed ? 'Rappels activés' : 'Suivre le match',
                icon: Icon(
                    followed
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: followed
                        ? AfconMatchTheme.primaryGold
                        : Colors.white),
                onPressed: () => _toggleFollow(match),
              ),
              IconButton(
                tooltip: 'Partager',
                icon: const Icon(Icons.share_outlined, color: Colors.white),
                onPressed: () => _share(match, home, away, stadium),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                color: AfconMatchTheme.surface,
                onSelected: (v) {
                  switch (v) {
                    case 'ics':
                      _exportIcs(match, home, away, stadium);
                    case 'link':
                      _copyLink(match);
                    case 'gcal':
                      _copyGoogleCalendar(match, home, away, stadium);
                    case 'spoiler':
                      setState(() {
                        _spoilerFree = !_spoilerFree;
                        _revealed = false;
                      });
                    case 'schedule':
                      context.pushNamed('afconSchedule');
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'ics',
                      child: Text('📅 Ajouter au calendrier (.ics)',
                          style: TextStyle(color: Colors.white))),
                  const PopupMenuItem(
                      value: 'gcal',
                      child: Text('📆 Lien Google Agenda',
                          style: TextStyle(color: Colors.white))),
                  const PopupMenuItem(
                      value: 'link',
                      child: Text('🔗 Copier le lien',
                          style: TextStyle(color: Colors.white))),
                  PopupMenuItem(
                      value: 'spoiler',
                      child: Text(
                          _spoilerFree
                              ? '👁️ Afficher les scores'
                              : '🙈 Masquer les scores',
                          style: const TextStyle(color: Colors.white))),
                  const PopupMenuItem(
                      value: 'schedule',
                      child: Text('🗓️ Voir le calendrier',
                          style: TextStyle(color: Colors.white))),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                    gradient: AfconMatchTheme.heroGradient),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      if (match.stage != CompetitionStage.groupStage)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: AfconMatchTheme.pill(
                              AfconMatchTheme.forStage(match.stage)),
                          child: Text(
                              AfconMatchTheme.stageLabel(match.stage),
                              style: AfconMatchTheme.badge.copyWith(
                                  color: AfconMatchTheme.forStage(
                                      match.stage))),
                        ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(child: _TeamColumn(team: home)),
                            _ScoreBlock(
                              match: match,
                              masked: masked,
                              glow: _liveGlow,
                              onReveal: () =>
                                  setState(() => _revealed = true),
                            ),
                            Expanded(child: _TeamColumn(team: away)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _StatusRow(
                          match: match, stadium: stadium, prefs: prefs),
                    ],
                  ),
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AfconMatchTheme.primaryGold,
              unselectedLabelColor: AfconMatchTheme.textFaint,
              indicatorColor: AfconMatchTheme.primaryGold,
              labelStyle: AfconMatchTheme.badge.copyWith(fontSize: 12),
              tabs: const [
                Tab(text: 'Résumé'),
                Tab(text: 'Événements'),
                Tab(text: 'Stats'),
                Tab(text: 'Compositions'),
                Tab(text: 'Confrontations'),
                Tab(text: 'Pronostic'),
              ],
            ),
          ),
        ],
        body: Column(
          children: [
            // ─── Barre CTA ───
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Row(
                children: [
                  _CtaButton(
                    icon: followed
                        ? Icons.notifications_active
                        : Icons.notifications_none,
                    label: followed ? 'Suivi ✓' : 'Suivre',
                    color: AfconMatchTheme.primaryGold,
                    onTap: () => _toggleFollow(match),
                  ),
                  const SizedBox(width: 8),
                  _CtaButton(
                    icon: Icons.confirmation_number_outlined,
                    label: 'Billets',
                    onTap: () => _snack(
                        '🎟️ Billetterie officielle — intégration paire 10'),
                  ),
                  const SizedBox(width: 8),
                  _CtaButton(
                    icon: Icons.directions_bus_outlined,
                    label: 'Y aller',
                    onTap: () => context.pushNamed('afconStadiums'),
                  ),
                  const SizedBox(width: 8),
                  _CtaButton(
                    icon: Icons.ios_share,
                    label: '.ics',
                    onTap: () => _exportIcs(match, home, away, stadium),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AfconMatchTheme.primaryGold,
                onRefresh: () =>
                    ref.read(afconNotifierProvider.notifier).refreshMatches(),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _OverviewTab(
                      match: match,
                      state: state,
                      brief: brief,
                      home: home,
                      away: away,
                      stadium: stadium,
                      onCopyStream: (url) async {
                        await Clipboard.setData(ClipboardData(text: url));
                        _snack('📺 Lien de diffusion copié');
                      },
                    ),
                    _EventsTab(events: events, state: state),
                    _StatsTab(statistics: match.statistics),
                    _LineupsTab(
                      lineups: lineups,
                      side: _lineupSide,
                      home: home,
                      away: away,
                      events: events,
                      onSideChanged: (i) =>
                          setState(() => _lineupSide = i),
                    ),
                    _H2HTab(brief: brief, home: home, away: away),
                    _PredictionTab(
                      match: match,
                      home: home,
                      away: away,
                      predHome: _predHome,
                      predAway: _predAway,
                      hasPredicted: _hasPredicted,
                      submitting: _submitting,
                      onHomeChanged: (v) =>
                          setState(() => _predHome = v),
                      onAwayChanged: (v) =>
                          setState(() => _predAway = v),
                      onSubmit: () => _submitPrediction(match),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 HERO : équipe / score / statut
// ═══════════════════════════════════════════════════════════════════════════

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({this.team});
  final AfconTeam? team;

  @override
  Widget build(BuildContext context) {
    final emoji = team?.country.flagEmoji ?? '🏳️';
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 2),
          ),
          child: ClipOval(
            child: team == null
                ? Center(child: Text(emoji, style: const TextStyle(fontSize: 30)))
                : CachedNetworkImage(
                    imageUrl: team!.flagUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Center(
                        child: Text(emoji,
                            style: const TextStyle(fontSize: 30))),
                    errorWidget: (_, __, ___) => Center(
                        child: Text(emoji,
                            style: const TextStyle(fontSize: 30))),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(team?.shortName ?? 'À définir',
            textAlign: TextAlign.center,
            style: AfconMatchTheme.cardTitle
                .copyWith(fontWeight: FontWeight.bold)),
        if (team?.worldRanking != null)
          Text('FIFA #${team!.worldRanking}',
              style: AfconMatchTheme.caption),
      ],
    );
  }
}

class _ScoreBlock extends StatelessWidget {
  const _ScoreBlock({
    required this.match,
    required this.masked,
    required this.glow,
    required this.onReveal,
  });

  final AfconMatch match;
  final bool masked;
  final AnimationController glow;
  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;
    return GestureDetector(
      onTap: masked ? onReveal : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLive)
              AnimatedBuilder(
                animation: glow,
                builder: (_, __) => Text(
                  match.status == MatchStatus.halftime
                      ? 'MI-TEMPS'
                      : "⚡ ${match.currentMinute ?? 0}'"
                          "${match.addedTime != null ? '+${match.addedTime}' : ''}",
                  style: AfconMatchTheme.minute.copyWith(
                    color: AfconMatchTheme.liveRed
                        .withOpacity(0.7 + glow.value * 0.3),
                  ),
                ),
              )
            else
              Text(
                  match.status == MatchStatus.upcoming
                      ? 'VS'
                      : AfconMatchTheme.statusLabel(match.status),
                  style: AfconMatchTheme.badge.copyWith(
                      color: AfconMatchTheme.forStatus(match.status))),
            const SizedBox(height: 6),
            Text(
              masked ? '• – •' : match.displayScore,
              style: AfconMatchTheme.score.copyWith(
                fontSize: 38,
                color: masked
                    ? AfconMatchTheme.textFaint
                    : isLive
                        ? AfconMatchTheme.liveRed
                        : Colors.white,
              ),
            ),
            if (masked)
              const Text('tap pour révéler',
                  style: AfconMatchTheme.caption)
            else if (match.homePenaltyScore != null)
              Text(
                  'TAB ${match.homePenaltyScore}–${match.awayPenaltyScore}',
                  style: AfconMatchTheme.badge
                      .copyWith(color: AfconMatchTheme.primaryGold)),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow(
      {required this.match, this.stadium, required this.prefs});
  final AfconMatch match;
  final AfconStadium? stadium;
  final AfconTimezonePrefs prefs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AfconMatchTheme.rPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.access_time, color: Colors.white70, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              AfconTimezoneService.kickoffLabel(match.scheduledAt, prefs),
              style: AfconMatchTheme.caption
                  .copyWith(color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (stadium != null) ...[
            const SizedBox(width: 10),
            const Icon(Icons.location_on, color: Colors.white54, size: 13),
            const SizedBox(width: 4),
            Flexible(
              child: Text(stadium!.name,
                  style: AfconMatchTheme.caption,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ],
      ),
    );
  }
}

class _CtaButton extends StatelessWidget {
  const _CtaButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AfconMatchTheme.rButton),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: (color ?? Colors.white).withOpacity(0.07),
            borderRadius: BorderRadius.circular(AfconMatchTheme.rButton),
            border: Border.all(
                color: (color ?? AfconMatchTheme.outline).withOpacity(0.4)),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 17,
                  color: color ?? AfconMatchTheme.textSecondary),
              const SizedBox(height: 3),
              Text(label,
                  style: AfconMatchTheme.badge.copyWith(
                      fontSize: 9,
                      color: color ?? AfconMatchTheme.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 ONGLET RÉSUMÉ — insights + forme RÉELLE + joueurs clés RÉELS + infos
// ═══════════════════════════════════════════════════════════════════════════

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.match,
    required this.state,
    required this.brief,
    required this.home,
    required this.away,
    required this.stadium,
    required this.onCopyStream,
  });

  final AfconMatch match;
  final AfconState state;
  final AfconPreMatchBrief brief;
  final AfconTeam? home;
  final AfconTeam? away;
  final AfconStadium? stadium;
  final ValueChanged<String> onCopyStream;

  @override
  Widget build(BuildContext context) {
    final insights = brief.insights(
        home?.shortName ?? 'Domicile', away?.shortName ?? 'Extérieur');

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (insights.isNotEmpty) ...[
          const Text('💡 À savoir', style: AfconMatchTheme.sectionTitle),
          const SizedBox(height: 10),
          for (final i in insights)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AfconMatchTheme.blue.withOpacity(0.08),
                  borderRadius:
                      BorderRadius.circular(AfconMatchTheme.rCard),
                  border: Border.all(
                      color: AfconMatchTheme.blue.withOpacity(0.25)),
                ),
                child: Text(i, style: AfconMatchTheme.body),
              ),
            ),
          const SizedBox(height: 18),
        ],
        const Text('Forme récente', style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: _FormCard(
                    team: home, form: brief.homeForm, state: state)),
            const SizedBox(width: 12),
            Expanded(
                child: _FormCard(
                    team: away, form: brief.awayForm, state: state)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Joueurs clés', style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: _LeadersCard(
                    team: home,
                    leaders: brief.homeLeaders,
                    state: state)),
            const SizedBox(width: 12),
            Expanded(
                child: _LeadersCard(
                    team: away,
                    leaders: brief.awayLeaders,
                    state: state)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Informations', style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 10),
        Container(
          decoration: AfconMatchTheme.card(),
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              if (match.refereeName != null)
                _InfoRow(Icons.person, 'Arbitre', match.refereeName!),
              if (match.varReferee != null)
                _InfoRow(Icons.tv, 'Arbitre VAR', match.varReferee!),
              if (stadium != null)
                _InfoRow(Icons.location_on, 'Stade',
                    '${stadium!.name}, ${stadium!.city}'),
              if (match.broadcastChannel != null)
                _InfoRow(Icons.live_tv, 'Diffusion',
                    match.broadcastChannel!),
              if (match.streamUrl != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.play_circle_outline,
                          size: 18, color: AfconMatchTheme.textFaint),
                      const SizedBox(width: 12),
                      const Text('Streaming : ',
                          style: AfconMatchTheme.body),
                      TextButton(
                        onPressed: () => onCopyStream(match.streamUrl!),
                        child: const Text('Copier le lien',
                            style: TextStyle(
                                color: AfconMatchTheme.primaryGold)),
                      ),
                    ],
                  ),
                ),
              _InfoRow(Icons.visibility_outlined, 'Suivis par',
                  '${match.viewersCount} supporters'),
              _InfoRow(Icons.emoji_events_outlined, 'Pronostics',
                  '${match.predictionCount} participations'),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard(
      {required this.team, required this.form, required this.state});
  final AfconTeam? team;
  final AfconTeamForm form;
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AfconMatchTheme.card(),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(team?.country.flagEmoji ?? '🏳️',
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(team?.shortName ?? '—',
                    style: AfconMatchTheme.cardTitle,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (form.entries.isEmpty)
            const Text('Aucun match joué',
                style: AfconMatchTheme.caption)
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final e in form.displayEntries)
                  Tooltip(
                    message:
                        '${e.outcome.fullLabel} ${e.goalsFor}–${e.goalsAgainst} '
                        '${e.isHome ? 'vs' : '@'} '
                        '${state.teamById(e.opponentId)?.shortName ?? '?'}',
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: switch (e.outcome) {
                          AfconFormOutcome.win =>
                            AfconMatchTheme.greenLight,
                          AfconFormOutcome.draw => AfconMatchTheme.amber,
                          AfconFormOutcome.loss =>
                            AfconMatchTheme.passionateRed,
                        },
                      ),
                      child: Text(e.outcome.label,
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                '${form.points} pts · ${form.goalsFor} BP · '
                '${form.goalsAgainst} BC',
                style: AfconMatchTheme.caption),
          ],
        ],
      ),
    );
  }
}

class _LeadersCard extends StatelessWidget {
  const _LeadersCard(
      {required this.team, required this.leaders, required this.state});
  final AfconTeam? team;
  final AfconTeamLeaders leaders;
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AfconMatchTheme.card(),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(team?.shortName ?? '—',
              style: AfconMatchTheme.cardTitle,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          if (leaders.scorers.isEmpty)
            const Text('Aucun buteur pour le moment',
                style: AfconMatchTheme.caption)
          else
            for (final s in leaders.scorers)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.playerName ??
                            state.playersById[s.playerId]?.fullName ??
                            'Joueur',
                        style: AfconMatchTheme.body,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('⚽ ${s.goals}',
                        style: AfconMatchTheme.badge.copyWith(
                            color: AfconMatchTheme.primaryGold)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AfconMatchTheme.textFaint),
          const SizedBox(width: 12),
          Text('$label : ', style: AfconMatchTheme.body),
          Expanded(
            child: Text(value,
                style: AfconMatchTheme.cardTitle,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚡ ONGLET ÉVÉNEMENTS — timeline complète (12 types, VAR, assists)
// ═══════════════════════════════════════════════════════════════════════════

class _EventsTab extends StatelessWidget {
  const _EventsTab({required this.events, required this.state});
  final List<MatchEvent> events;
  final AfconState state;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_note, size: 56, color: AfconMatchTheme.textDisabled),
            SizedBox(height: 12),
            Text('Aucun événement pour le moment',
                style: AfconMatchTheme.body),
          ],
        ),
      );
    }

    final sorted = [...events]..sort((a, b) => b.minute.compareTo(a.minute));

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) =>
          const Divider(color: AfconMatchTheme.outline),
      itemBuilder: (context, i) {
        final e = sorted[i];
        final (icon, color, label) = _describe(e);
        final minute =
            "${e.minute}'${e.addedTime != null ? '+${e.addedTime}' : ''}";
        final assistName = e.assistedById != null
            ? state.playersById[e.assistedById]?.fullName
            : null;

        return Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(minute,
                  textAlign: e.isHomeTeam
                      ? TextAlign.right
                      : TextAlign.left,
                  style: AfconMatchTheme.caption),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(icon, color: color, size: 22),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: e.isHomeTeam
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  Text(
                    e.playerName != null
                        ? '${e.playerName} — $label'
                        : label,
                    style: AfconMatchTheme.cardTitle,
                    textAlign: e.isHomeTeam
                        ? TextAlign.left
                        : TextAlign.right,
                  ),
                  if (assistName != null)
                    Text('Passe : $assistName',
                        style: AfconMatchTheme.caption),
                  if (e.type == MatchEventType.varDecision &&
                      e.varDecision != null)
                    Text(
                        '${e.varDecision}'
                        '${e.isConfirmed ? ' ✓' : ' (en attente)'}',
                        style: AfconMatchTheme.caption.copyWith(
                            color: AfconMatchTheme.blue)),
                ],
              ),
            ),
            SizedBox(
              width: 52,
              child: Text(minute,
                  textAlign: e.isHomeTeam
                      ? TextAlign.left
                      : TextAlign.right,
                  style: AfconMatchTheme.caption),
            ),
          ],
        );
      },
    );
  }

  (IconData, Color, String) _describe(MatchEvent e) {
    switch (e.type) {
      case MatchEventType.goal:
        return (Icons.sports_soccer, AfconMatchTheme.greenLight, 'But');
      case MatchEventType.penaltyGoal:
        return (Icons.sports_soccer, AfconMatchTheme.primaryGold,
            'But sur penalty');
      case MatchEventType.ownGoal:
        return (Icons.sports_soccer, AfconMatchTheme.amber,
            'But contre son camp');
      case MatchEventType.penaltyMissed:
        return (Icons.cancel_outlined, AfconMatchTheme.amber,
            'Penalty manqué');
      case MatchEventType.yellowCard:
        return (Icons.square, AfconMatchTheme.amber, 'Carton jaune');
      case MatchEventType.secondYellow:
        return (Icons.square, AfconMatchTheme.amber, 'Second jaune');
      case MatchEventType.redCard:
        return (Icons.square, AfconMatchTheme.passionateRed,
            'Carton rouge');
      case MatchEventType.substitutionIn:
        return (Icons.arrow_upward, AfconMatchTheme.greenLight,
            'Entrée en jeu');
      case MatchEventType.substitutionOut:
        return (Icons.arrow_downward, AfconMatchTheme.amber, 'Sortie');
      case MatchEventType.varCheck:
        return (Icons.tv, AfconMatchTheme.blue, 'Vérification VAR…');
      case MatchEventType.varDecision:
        return (Icons.tv, AfconMatchTheme.blue, 'Décision VAR');
      case MatchEventType.injury:
        return (Icons.medical_services_outlined, AfconMatchTheme.amber,
            'Blessure');
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 ONGLET STATS
// ═══════════════════════════════════════════════════════════════════════════

class _StatsTab extends StatelessWidget {
  const _StatsTab({this.statistics});
  final MatchStatistics? statistics;

  @override
  Widget build(BuildContext context) {
    final s = statistics;
    if (s == null) {
      return const Center(
        child: Text('Statistiques disponibles après le coup d\'envoi',
            style: AfconMatchTheme.body),
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Possession', style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${s.homePossession}%',
                style: AfconMatchTheme.heroTitle),
            Text('${s.awayPossession}%',
                style: AfconMatchTheme.heroTitle),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                Expanded(
                    flex: math.max(1, s.homePossession),
                    child:
                        Container(color: AfconMatchTheme.deepGreen)),
                Expanded(
                    flex: math.max(1, s.awayPossession),
                    child: Container(
                        color: AfconMatchTheme.passionateRed)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _StatRow('Tirs', s.homeShots, s.awayShots),
        _StatRow('Tirs cadrés', s.homeShotsOnTarget, s.awayShotsOnTarget),
        _StatRow('Corners', s.homeCorners, s.awayCorners),
        _StatRow('Fautes', s.homeFouls, s.awayFouls),
        _StatRow('Hors-jeu', s.homeOffsides, s.awayOffsides),
        _StatRow('Cartons jaunes', s.homeYellowCards, s.awayYellowCards),
        _StatRow('Cartons rouges', s.homeRedCards, s.awayRedCards),
        if (s.homeExpectedGoals != null && s.awayExpectedGoals != null) ...[
          const SizedBox(height: 12),
          _StatRow('xG (Expected Goals)', s.homeExpectedGoals!,
              s.awayExpectedGoals!,
              decimal: true),
        ],
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.home, this.away, {this.decimal = false});
  final String label;
  final num home, away;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    final total = home + away;
    final homeShare = total > 0 ? home / total : 0.5;
    String fmt(num n) => decimal ? n.toStringAsFixed(2) : '${n.toInt()}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(fmt(home), style: AfconMatchTheme.cardTitle),
              Text(label, style: AfconMatchTheme.body),
              Text(fmt(away), style: AfconMatchTheme.cardTitle),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 4,
              child: Row(
                children: [
                  Expanded(
                      flex: (homeShare * 100).round().clamp(1, 99),
                      child:
                          Container(color: AfconMatchTheme.deepGreen)),
                  Expanded(
                      flex: 100 - (homeShare * 100).round().clamp(1, 99),
                      child: Container(
                          color: AfconMatchTheme.passionateRed)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👕 ONGLET COMPOSITIONS — terrain 2D (paire 5)
// ═══════════════════════════════════════════════════════════════════════════

class _LineupsTab extends StatelessWidget {
  const _LineupsTab({
    required this.lineups,
    required this.side,
    required this.home,
    required this.away,
    required this.events,
    required this.onSideChanged,
  });

  final AfconMatchLineups? lineups;
  final int side;
  final AfconTeam? home;
  final AfconTeam? away;
  final List<MatchEvent> events;
  final ValueChanged<int> onSideChanged;

  @override
  Widget build(BuildContext context) {
    final team = side == 0 ? home : away;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(
                value: 0,
                label: Text(
                    '${home?.country.flagEmoji ?? '🏳️'} '
                    '${home?.shortName ?? 'Domicile'}',
                    style: AfconMatchTheme.badge)),
            ButtonSegment(
                value: 1,
                label: Text(
                    '${away?.country.flagEmoji ?? '🏳️'} '
                    '${away?.shortName ?? 'Extérieur'}',
                    style: AfconMatchTheme.badge)),
          ],
          selected: {side},
          onSelectionChanged: (s) => onSideChanged(s.first),
          style: SegmentedButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.06),
            selectedBackgroundColor:
                AfconMatchTheme.primaryGold.withOpacity(0.2),
            selectedForegroundColor: AfconMatchTheme.primaryGold,
            foregroundColor: AfconMatchTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        AfconLineupPitch(
          lineup: side == 0 ? lineups?.home : lineups?.away,
          team: team,
          events: events,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🤝 ONGLET CONFRONTATIONS — H2H RÉEL
// ═══════════════════════════════════════════════════════════════════════════

class _H2HTab extends StatelessWidget {
  const _H2HTab(
      {required this.brief, required this.home, required this.away});
  final AfconPreMatchBrief brief;
  final AfconTeam? home;
  final AfconTeam? away;

  @override
  Widget build(BuildContext context) {
    final h2h = brief.h2h;
    if (h2h.total == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.handshake_outlined,
                  size: 56, color: AfconMatchTheme.textDisabled),
              SizedBox(height: 12),
              Text('Première confrontation officielle',
                  style: AfconMatchTheme.sectionTitle,
                  textAlign: TextAlign.center),
              SizedBox(height: 6),
              Text('Aucun historique entre ces deux équipes en CAN.',
                  style: AfconMatchTheme.body,
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: AfconMatchTheme.card(),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _H2HNumber(
                  value: h2h.winsA,
                  label: '${home?.shortName ?? 'A'} gagne',
                  color: AfconMatchTheme.greenLight),
              _H2HNumber(
                  value: h2h.draws,
                  label: 'Nuls',
                  color: AfconMatchTheme.textFaint),
              _H2HNumber(
                  value: h2h.winsB,
                  label: '${away?.shortName ?? 'B'} gagne',
                  color: AfconMatchTheme.passionateRed),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
            'Buts : ${h2h.goalsA} – ${h2h.goalsB} · '
            'Les 2 équipes marquent : ${h2h.bothTeamsScoredCount}/${h2h.total}',
            style: AfconMatchTheme.body,
            textAlign: TextAlign.center),
        const SizedBox(height: 18),
        const Text('Dernières confrontations',
            style: AfconMatchTheme.sectionTitle),
        const SizedBox(height: 10),
        for (final m in h2h.lastFive)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: AfconMatchTheme.card(),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 74,
                    child: Text(
                      AfconTimezoneService.shortDay(m.date,
                          const AfconTimezonePrefs()),
                      style: AfconMatchTheme.caption,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${home?.country.flagEmoji ?? ''} '
                      '${m.homeTeamId == home?.id ? (home?.shortName ?? '') : (away?.shortName ?? '')} '
                      '${m.homeScore} – ${m.awayScore} '
                      '${m.awayTeamId == away?.id ? (away?.shortName ?? '') : (home?.shortName ?? '')} '
                      '${away?.country.flagEmoji ?? ''}',
                      style: AfconMatchTheme.cardTitle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: AfconMatchTheme.pill(
                        AfconMatchTheme.forStage(m.stage)),
                    child: Text(
                        AfconMatchTheme.stageLabel(m.stage),
                        style: AfconMatchTheme.badge.copyWith(
                            fontSize: 8,
                            color:
                                AfconMatchTheme.forStage(m.stage))),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _H2HNumber extends StatelessWidget {
  const _H2HNumber(
      {required this.value, required this.label, required this.color});
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$value',
            style: AfconMatchTheme.score
                .copyWith(fontSize: 30, color: color, letterSpacing: 0)),
        const SizedBox(height: 4),
        SizedBox(
          width: 90,
          child: Text(label,
              style: AfconMatchTheme.caption,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 ONGLET PRONOSTIC (comportement existant conservé)
// ═══════════════════════════════════════════════════════════════════════════

class _PredictionTab extends StatelessWidget {
  const _PredictionTab({
    required this.match,
    required this.home,
    required this.away,
    required this.predHome,
    required this.predAway,
    required this.hasPredicted,
    required this.submitting,
    required this.onHomeChanged,
    required this.onAwayChanged,
    required this.onSubmit,
  });

  final AfconMatch match;
  final AfconTeam? home;
  final AfconTeam? away;
  final int predHome, predAway;
  final bool hasPredicted, submitting;
  final ValueChanged<int> onHomeChanged, onAwayChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    if (match.status != MatchStatus.upcoming) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_clock,
                size: 56, color: AfconMatchTheme.textDisabled),
            const SizedBox(height: 12),
            Text(
                match.status.isLive
                    ? 'Match en cours — prédictions fermées'
                    : 'Match terminé',
                style: AfconMatchTheme.body),
          ],
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AfconMatchTheme.primaryGold.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
            border: Border.all(
                color: AfconMatchTheme.primaryGold.withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.emoji_events,
                  color: AfconMatchTheme.primaryGold),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                    'Score exact : 5 pts · Bon vainqueur : 1 pt',
                    style: AfconMatchTheme.body),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ScorePicker(
                team: home,
                score: predHome,
                onChanged: hasPredicted ? null : onHomeChanged),
        const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('–',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
            ),
            _ScorePicker(
                team: away,
                score: predAway,
                onChanged: hasPredicted ? null : onAwayChanged),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AfconMatchTheme.primaryGold,
              foregroundColor: AfconMatchTheme.midnightBlack,
              shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AfconMatchTheme.rButton)),
            ),
            onPressed:
                (hasPredicted || submitting) ? null : onSubmit,
            child: submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(
                    hasPredicted
                        ? '✓ Prédiction envoyée'
                        : 'Valider ma prédiction',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
        const SizedBox(height: 16),
        Text(
            '${match.predictionCount} supporters ont pronostiqué ce match',
            style: AfconMatchTheme.caption,
            textAlign: TextAlign.center),
      ],
    );
  }
}

class _ScorePicker extends StatelessWidget {
  const _ScorePicker(
      {required this.team, required this.score, required this.onChanged});
  final AfconTeam? team;
  final int score;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final disabled = onChanged == null;
    return Column(
      children: [
        Text(team?.country.flagEmoji ?? '🏳️',
            style: const TextStyle(fontSize: 30)),
        const SizedBox(height: 6),
        Text(team?.shortName ?? '—', style: AfconMatchTheme.caption),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(disabled ? 0.04 : 0.08),
            borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove, color: Colors.white),
                onPressed: disabled
                    ? null
                    : () => onChanged!(math.max(0, score - 1)),
              ),
              Text('$score',
                  style: AfconMatchTheme.score.copyWith(fontSize: 26)),
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white),
                onPressed: disabled
                    ? null
                    : () => onChanged!(math.min(15, score + 1)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
