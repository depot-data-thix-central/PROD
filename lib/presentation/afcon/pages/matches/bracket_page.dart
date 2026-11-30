// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/bracket_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏆 TABLEAU FINAL INTERACTIF CAN 2027
// ─ Arbre zoomable / pannable (InteractiveViewer) + connecteurs CustomPaint
// ─ Mode Liste (confort mobile) : tours repliés, cartes unifiées
// ─ Filtre « Parcours d'une équipe » → chemin surligné or, reste estompé
// ─ Slots vides affichés avec placeholders (« Vainqueur 8ᵉ 1 », « 1er Gr. A »)
// ─ Badge LIVE, score TAB, vainqueur or, propagé italique
// ─ Bandeau champion 🏆 + progression + match pour la 3ᵉ place
// ─ Tap nœud → fiche match (deep link existant)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/afcon_match_theme.dart';
import '../../models/afcon_bracket_model.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../../services/afcon_timezone_service.dart';
import '../../widgets/match_card.dart';

enum _BracketView { tree, list }

class BracketPage extends ConsumerStatefulWidget {
  const BracketPage({super.key, this.initialTeamId});
  final String? initialTeamId;

  @override
  ConsumerState<BracketPage> createState() => _BracketPageState();
}

class _BracketPageState extends ConsumerState<BracketPage> {
  // ─── Géométrie de l'arbre ───
  static const double _colW = 176;
  static const double _colGap = 44;
  static const double _slotH = 92;
  static const double _nodeH = 78;
  static const double _headerH = 36;
  static const double _pad = 16;

  final TransformationController _transform = TransformationController();
  _BracketView _view = _BracketView.tree;
  String? _teamFilter;

  @override
  void initState() {
    super.initState();
    _teamFilter = widget.initialTeamId;
    Future.microtask(
        () => ref.read(afconNotifierProvider.notifier).ensureLoaded());
    WidgetsBinding.instance.addPostFrameCallback((_) => _resetZoom());
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  double get _canvasW =>
      _pad * 2 + AfconKnockoutRound.values.length * _colW +
      (AfconKnockoutRound.values.length - 1) * _colGap;

  double get _canvasH => _headerH + 8 * _slotH + _pad * 2;

  double _colX(int c) => _pad + c * (_colW + _colGap);

  double _nodeY(int column, int index) {
    final span = math.pow(2, column).toDouble();
    return _headerH + _pad + (index + 0.5) * span * _slotH - _nodeH / 2;
  }

  void _resetZoom() {
    if (!mounted) return;
    final screenW = MediaQuery.of(context).size.width;
    final scale = (screenW / _canvasW).clamp(0.35, 1.0);
    _transform.value = Matrix4.identity()..scale(scale, scale);
    setState(() {});
  }

  void _zoom(double factor) {
    final current = _transform.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(0.35, 2.5);
    _transform.value = Matrix4.identity()..scale(next, next);
    setState(() {});
  }

  void _openMatch(String? matchId) {
    if (matchId == null || matchId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        backgroundColor: AfconMatchTheme.surface,
        content: Text('Match pas encore programmé',
            style: TextStyle(color: Colors.white)),
      ));
      return;
    }
    HapticFeedback.lightImpact();
    context.pushNamed('afconMatch', pathParameters: {'matchId': matchId});
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final bracket = AfconBracket.build(
        allMatches: state.matches, teams: state.teamsById);
    final qualification =
        AfconQualificationSnapshot.compute(state.matches, state.teamsById);

    return Scaffold(
      backgroundColor: AfconMatchTheme.midnightBlack,
      appBar: AppBar(
        backgroundColor: AfconMatchTheme.midnightBlack,
        title: const Text('Tableau final', style: AfconMatchTheme.heroTitle),
        actions: [
          _TeamFilterButton(
            teams: state.teamsById,
            bracket: bracket,
            selected: _teamFilter,
            onChanged: (id) => setState(() => _teamFilter = id),
          ),
          IconButton(
            tooltip: _view == _BracketView.tree ? 'Vue liste' : 'Vue arbre',
            icon: Icon(
                _view == _BracketView.tree
                    ? Icons.view_list_rounded
                    : Icons.account_tree_rounded,
                color: AfconMatchTheme.primaryGold),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _view =
                  _view == _BracketView.tree
                      ? _BracketView.list
                      : _BracketView.tree);
            },
          ),
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: () =>
                ref.read(afconNotifierProvider.notifier).refreshMatches(),
          ),
        ],
      ),
      body: state.isLoading && state.matches.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                  color: AfconMatchTheme.primaryGold))
          : Column(
              children: [
                _ProgressHeader(bracket: bracket),
                if (bracket.champion != null)
                  _ChampionBanner(bracket: bracket),
                Expanded(
                  child: _view == _BracketView.tree
                      ? _buildTree(bracket, qualification)
                      : _buildList(bracket, state),
                ),
              ],
            ),
      floatingActionButton: _view == _BracketView.tree
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'bracket_zoom_in',
                  backgroundColor: AfconMatchTheme.surface,
                  onPressed: () => _zoom(1.25),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'bracket_zoom_out',
                  backgroundColor: AfconMatchTheme.surface,
                  onPressed: () => _zoom(0.8),
                  child: const Icon(Icons.remove, color: Colors.white),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'bracket_reset',
                  backgroundColor: AfconMatchTheme.primaryGold,
                  onPressed: _resetZoom,
                  child: const Icon(Icons.center_focus_strong,
                      color: AfconMatchTheme.midnightBlack),
                ),
              ],
            )
          : null,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🌳 VUE ARBRE
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildTree(
      AfconBracket bracket, AfconQualificationSnapshot qualification) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'Pincez pour zoomer, glissez pour explorer. '
              'Le tableau se remplit automatiquement avec les résultats.',
              style: AfconMatchTheme.caption,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            height: math.min(_canvasH * 0.9, 560),
            child: InteractiveViewer(
              transformationController: _transform,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(240),
              minScale: 0.35,
              maxScale: 2.5,
              child: SizedBox(
                width: _canvasW,
                height: _canvasH,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _BracketConnectors(
                          bracket: bracket,
                          colX: _colX,
                          nodeY: _nodeY,
                          colW: _colW,
                          nodeH: _nodeH,
                          highlightTeamId: _teamFilter,
                        ),
                      ),
                    ),
                    for (var c = 0;
                        c < AfconKnockoutRound.values.length;
                        c++)
                      Positioned(
                        left: _colX(c),
                        top: 8,
                        width: _colW,
                        child: Text(
                          AfconKnockoutRound.values[c].label,
                          textAlign: TextAlign.center,
                          style: AfconMatchTheme.badge.copyWith(
                            color: AfconMatchTheme.forStage(
                                AfconKnockoutRound.values[c].stage),
                          ),
                        ),
                      ),
                    for (var c = 0;
                        c < AfconKnockoutRound.values.length;
                        c++)
                      for (final node
                          in bracket.nodesOf(AfconKnockoutRound.values[c]))
                        Positioned(
                          left: _colX(c),
                          top: _nodeY(c, node.index),
                          width: _colW,
                          height: _nodeH,
                          child: _BracketNodeCard(
                            node: node,
                            isFinal:
                                node.round == AfconKnockoutRound.finalMatch,
                            dimmed: _teamFilter != null &&
                                !node.involves(_teamFilter!),
                            highlighted: _teamFilter != null &&
                                node.involves(_teamFilter!),
                            qualifiedIds: qualification.qualifiedTeamIds,
                            onTap: () => _openMatch(node.match?.id),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _Legend(),
          if (bracket.thirdPlaceNode != null) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Match pour la 3ᵉ place',
                      style: AfconMatchTheme.cardTitle.copyWith(
                          color: AfconMatchTheme.forStage(
                              CompetitionStage.thirdPlace))),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: _nodeH,
                    child: _BracketNodeCard(
                      node: bracket.thirdPlaceNode!,
                      dimmed: false,
                      highlighted: false,
                      qualifiedIds: qualification.qualifiedTeamIds,
                      onTap: () =>
                          _openMatch(bracket.thirdPlaceNode!.match?.id),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📋 VUE LISTE
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildList(AfconBracket bracket, AfconState state) {
    return RefreshIndicator(
      color: AfconMatchTheme.primaryGold,
      onRefresh: () =>
          ref.read(afconNotifierProvider.notifier).refreshMatches(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          for (final round in AfconKnockoutRound.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AfconMatchTheme.forStage(round.stage),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(round.label, style: AfconMatchTheme.sectionTitle),
                  const Spacer(),
                  Text(
                    '${bracket.nodesOf(round).where((n) => n.hasMatch).length}'
                    '/${round.expectedMatches}',
                    style: AfconMatchTheme.caption,
                  ),
                ],
              ),
            ),
            Container(
              decoration: AfconMatchTheme.card(),
              child: Column(
                children: [
                  for (final node in bracket.nodesOf(round))
                    if (node.hasMatch)
                      AfconMatchCard(
                        match: node.match!,
                        homeTeam: state.teamById(node.match!.homeTeamId),
                        awayTeam: state.teamById(node.match!.awayTeamId),
                        variant: MatchCardVariant.compact,
                        onTap: () => _openMatch(node.match!.id),
                      )
                    else
                      _EmptySlotRow(node: node),
                ],
              ),
            ),
          ],
          if (bracket.thirdPlace != null) ...[
            const SizedBox(height: 18),
            Text('Match pour la 3ᵉ place',
                style: AfconMatchTheme.sectionTitle),
            const SizedBox(height: 8),
            AfconMatchCard(
              match: bracket.thirdPlace!,
              homeTeam: state.teamById(bracket.thirdPlace!.homeTeamId),
              awayTeam: state.teamById(bracket.thirdPlace!.awayTeamId),
              stadium: state.stadiumById(bracket.thirdPlace!.stadiumId),
              onTap: () => _openMatch(bracket.thirdPlace!.id),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎛️ FILTRE ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _TeamFilterButton extends StatelessWidget {
  const _TeamFilterButton({
    required this.teams,
    required this.bracket,
    required this.selected,
    required this.onChanged,
  });

  final Map<String, AfconTeam> teams;
  final AfconBracket bracket;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final ids = <String>{
      for (final m in bracket.matches) ...[m.homeTeamId, m.awayTeamId],
    }
        .where((id) =>
            !AfconBracket.isPlaceholderId(id) && teams[id] != null)
        .toList()
      ..sort((a, b) => teams[a]!.name.compareTo(teams[b]!.name));

    return PopupMenuButton<String>(
      tooltip: 'Parcours d\'une équipe',
      icon: Icon(Icons.filter_alt_outlined,
          color: selected != null
              ? AfconMatchTheme.primaryGold
              : AfconMatchTheme.textSecondary),
      color: AfconMatchTheme.surface,
      onSelected: (v) => onChanged(v == '__all__' ? null : v),
      itemBuilder: (_) => [
        const PopupMenuItem(
            value: '__all__',
            child: Text('Toutes les équipes',
                style: TextStyle(color: Colors.white))),
        for (final id in ids)
          PopupMenuItem(
            value: id,
            child: Text(
                '${teams[id]!.country.flagEmoji} ${teams[id]!.name}',
                style: const TextStyle(color: Colors.white)),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📈 PROGRESSION + 🏆 CHAMPION
// ═══════════════════════════════════════════════════════════════════════════

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.bracket});
  final AfconBracket bracket;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: bracket.progress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                color: AfconMatchTheme.primaryGold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${bracket.playedSlots}/${bracket.totalSlots} matchs joués',
            style: AfconMatchTheme.caption,
          ),
        ],
      ),
    );
  }
}

class _ChampionBanner extends StatelessWidget {
  const _ChampionBanner({required this.bracket});
  final AfconBracket bracket;

  @override
  Widget build(BuildContext context) {
    final champion = bracket.champion!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AfconMatchTheme.ctaGradient,
        borderRadius: BorderRadius.circular(AfconMatchTheme.rCardLarge),
      ),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CHAMPION D\'AFRIQUE 2027',
                    style: AfconMatchTheme.badge.copyWith(
                        color: AfconMatchTheme.midnightBlack, fontSize: 9)),
                Text(
                    '${champion.country.flagEmoji} ${champion.name}',
                    style: AfconMatchTheme.heroTitle.copyWith(
                        color: AfconMatchTheme.midnightBlack)),
                if (bracket.runnerUp != null)
                  Text('Finaliste : ${bracket.runnerUp!.name}',
                      style: AfconMatchTheme.caption.copyWith(
                          color: AfconMatchTheme.midnightBlack
                              .withOpacity(0.7))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 CARTE NŒUD
// ═══════════════════════════════════════════════════════════════════════════

class _BracketNodeCard extends StatelessWidget {
  const _BracketNodeCard({
    required this.node,
    required this.dimmed,
    required this.highlighted,
    required this.qualifiedIds,
    required this.onTap,
    this.isFinal = false,
  });

  final AfconBracketNode node;
  final bool dimmed, highlighted, isFinal;
  final Set<String> qualifiedIds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = node.match;
    final winner = node.winnerId;
    final live = node.isLive;

    return AnimatedOpacity(
      duration: AfconMatchTheme.animFast,
      opacity: dimmed ? 0.28 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: isFinal
                  ? AfconMatchTheme.ctaGradient
                  : AfconMatchTheme.cardGradient,
              borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
              border: Border.all(
                color: live
                    ? AfconMatchTheme.liveRed.withOpacity(0.6)
                    : highlighted
                        ? AfconMatchTheme.primaryGold
                        : isFinal
                            ? AfconMatchTheme.primaryGold
                            : AfconMatchTheme.outline,
                width: highlighted || isFinal ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isFinal ? '🏆 FINALE' : node.title,
                      style: AfconMatchTheme.badge.copyWith(
                        fontSize: 8,
                        color: isFinal
                            ? AfconMatchTheme.midnightBlack
                            : AfconMatchTheme.textFaint,
                      ),
                    ),
                    const Spacer(),
                    if (m != null)
                      Text(
                        m.status.isLive
                            ? "LIVE ${m.currentMinute ?? 0}'"
                            : m.status.isCompleted
                                ? 'TERMINÉ'
                                : m.status == MatchStatus.upcoming
                                    ? AfconTimezoneService.hourLabel(
                                            m.scheduledAt,
                                            const AfconTimezonePrefs())
                                        .split(' · ')
                                        .first
                                    : AfconMatchTheme.statusLabel(m.status),
                        style: AfconMatchTheme.badge.copyWith(
                          fontSize: 7,
                          color: m.status.isLive
                              ? AfconMatchTheme.liveRed
                              : isFinal
                                  ? AfconMatchTheme.midnightBlack
                                  : AfconMatchTheme.textFaint,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                _TeamRow(
                  side: node.home,
                  score: m?.homeScore,
                  pens: m?.homePenaltyScore,
                  isWinner: winner != null && winner == node.home.teamId,
                  isLoser: winner != null && winner != node.home.teamId,
                  qualified: node.home.teamId != null &&
                      qualifiedIds.contains(node.home.teamId),
                  onDark: isFinal,
                ),
                const SizedBox(height: 3),
                _TeamRow(
                  side: node.away,
                  score: m?.awayScore,
                  pens: m?.awayPenaltyScore,
                  isWinner: winner != null && winner == node.away.teamId,
                  isLoser: winner != null && winner != node.away.teamId,
                  qualified: node.away.teamId != null &&
                      qualifiedIds.contains(node.away.teamId),
                  onDark: isFinal,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({
    required this.side,
    required this.isWinner,
    required this.isLoser,
    required this.qualified,
    required this.onDark,
    this.score,
    this.pens,
  });

  final AfconBracketTeam side;
  final int? score, pens;
  final bool isWinner, isLoser, qualified, onDark;

  @override
  Widget build(BuildContext context) {
    final base = onDark
        ? AfconMatchTheme.midnightBlack
        : isWinner
            ? AfconMatchTheme.primaryGold
            : side.isReal
                ? AfconMatchTheme.textPrimary
                : AfconMatchTheme.textFaint;

    return Opacity(
      opacity: isLoser ? 0.55 : 1,
      child: Row(
        children: [
          Text(side.flag, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              side.displayLabel,
              overflow: TextOverflow.ellipsis,
              style: AfconMatchTheme.badge.copyWith(
                fontSize: 10,
                color: base,
                fontStyle:
                    side.isPropagated ? FontStyle.italic : FontStyle.normal,
                fontWeight:
                    isWinner ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
          if (side.isPropagated)
            Icon(Icons.auto_awesome,
                size: 9,
                color: onDark
                    ? AfconMatchTheme.midnightBlack
                    : AfconMatchTheme.violet),
          if (qualified && !onDark)
            Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.only(left: 3),
              decoration: const BoxDecoration(
                  color: AfconMatchTheme.greenLight, shape: BoxShape.circle),
            ),
          if (score != null) ...[
            const SizedBox(width: 4),
            Text(
              pens != null ? '$score($pens)' : '$score',
              style: AfconMatchTheme.badge.copyWith(
                fontSize: 10,
                color: base,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptySlotRow extends StatelessWidget {
  const _EmptySlotRow({required this.node});
  final AfconBracketNode node;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(node.title,
                style: AfconMatchTheme.badge.copyWith(
                    fontSize: 8, color: AfconMatchTheme.textDisabled)),
          ),
          Expanded(
            child: Text(
              '${node.home.displayLabel}  vs  ${node.away.displayLabel}',
              style: AfconMatchTheme.caption.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AfconMatchTheme.textFaint),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.hourglass_empty,
              size: 13, color: AfconMatchTheme.textDisabled),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔗 CONNECTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _BracketConnectors extends CustomPainter {
  const _BracketConnectors({
    required this.bracket,
    required this.colX,
    required this.nodeY,
    required this.colW,
    required this.nodeH,
    this.highlightTeamId,
  });

  final AfconBracket bracket;
  final double Function(int) colX;
  final double Function(int, int) nodeY;
  final double colW, nodeH;
  final String? highlightTeamId;

  @override
  void paint(Canvas canvas, Size size) {
    for (var c = 1; c < AfconKnockoutRound.values.length; c++) {
      final round = AfconKnockoutRound.values[c];
      final prev = AfconKnockoutRound.values[c - 1];
      for (final node in bracket.nodesOf(round)) {
        for (final feederIndex in [node.feeders.home, node.feeders.away]) {
          if (feederIndex == null) continue;
          final feeder = bracket
              .nodesOf(prev)
              .where((n) => n.index == feederIndex)
              .firstOrNull;
          if (feeder == null) continue;

          final x1 = colX(c - 1) + colW;
          final y1 = nodeY(c - 1, feederIndex) + nodeH / 2;
          final x2 = colX(c);
          final y2 = nodeY(c, node.index) + nodeH / 2;
          final midX = (x1 + x2) / 2;

          final highlighted = highlightTeamId != null &&
              (node.involves(highlightTeamId!) ||
                  feeder.involves(highlightTeamId!));

          final paint = Paint()
            ..color = highlighted
                ? AfconMatchTheme.primaryGold.withOpacity(0.85)
                : Colors.white.withOpacity(0.14)
            ..strokeWidth = highlighted ? 2.0 : 1.2
            ..style = PaintingStyle.stroke;

          final path = Path()
            ..moveTo(x1, y1)
            ..lineTo(midX, y1)
            ..lineTo(midX, y2)
            ..lineTo(x2, y2);
          canvas.drawPath(path, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BracketConnectors old) =>
      old.highlightTeamId != highlightTeamId ||
      old.bracket.playedSlots != bracket.playedSlots;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗝️ LÉGENDE
// ═══════════════════════════════════════════════════════════════════════════

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget icon, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 4),
            Text(label, style: AfconMatchTheme.caption),
          ],
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          item(
              Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: AfconMatchTheme.greenLight,
                      shape: BoxShape.circle)),
              'Qualifié'),
          item(
              const Icon(Icons.auto_awesome,
                  size: 11, color: AfconMatchTheme.violet),
              'Propagé (résultat acquis)'),
          item(
              const Text('italique',
                  style: TextStyle(
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      color: AfconMatchTheme.textFaint)),
              'Slot à confirmer'),
          item(
              Container(
                  width: 10,
                  height: 3,
                  color: AfconMatchTheme.primaryGold),
              'Parcours de l\'équipe'),
        ],
      ),
    );
  }
}
