// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/match_card.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🃏 CARTE MATCH UNIFIÉE — charte afcon_home_page.dart (AfconMatchTheme)
// ─ 1 carte pour TOUS les statuts : live / MT / prolong. / TAB / terminé /
//   à venir / reporté / annulé / interrompu
// ─ 2 variantes : full (liste) + compact (semaine, « mes matchs »)
// ─ 🔔 Suivi + rappels (H−24/H−1/H−15 configurables via appui long)
// ─ Double fuseau EAT ↔ local + compte à rebours (horloge 30 s)
// ─ Mode anti-spoiler (scores masqués, tap pour révéler)
// ─ Pulse LIVE isolé (RepaintBoundary), haptique, Semantics, zéro codegen
// ═══════════════════════════════════════════════════════════════════════════

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/afcon_match_theme.dart';
import '../models/afcon_models.dart';
import '../providers/afcon_favorites_provider.dart';
import '../services/afcon_timezone_service.dart';

enum MatchCardVariant { full, compact }

class AfconMatchCard extends ConsumerStatefulWidget {
  const AfconMatchCard({
    super.key,
    required this.match,
    this.homeTeam,
    this.awayTeam,
    this.stadium,
    this.onTap,
    this.onShare,
    this.onTickets,
    this.onDirections,
    this.onFollowChanged,
    this.variant = MatchCardVariant.full,
    this.showFooter = true,
    this.hideScores = false,
  });

  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final AfconStadium? stadium;
  final VoidCallback? onTap;
  final VoidCallback? onShare;
  final VoidCallback? onTickets;
  final VoidCallback? onDirections;
  final ValueChanged<bool>? onFollowChanged;
  final MatchCardVariant variant;
  final bool showFooter;

  /// Anti-spoiler : masque les scores tant que l'utilisateur n'a pas tapé.
  final bool hideScores;

  @override
  ConsumerState<AfconMatchCard> createState() => _AfconMatchCardState();
}

class _AfconMatchCardState extends ConsumerState<AfconMatchCard> {
  bool _revealed = false;

  AfconMatch get _m => widget.match;
  bool get _isLive => _m.status.isLive;
  bool get _isFinished => _m.status.isCompleted;
  bool get _isUpcoming => _m.status == MatchStatus.upcoming;
  bool get _isDisrupted =>
      _m.status == MatchStatus.postponed ||
      _m.status == MatchStatus.cancelled ||
      _m.status == MatchStatus.abandoned;
  bool get _maskScores => widget.hideScores && !_revealed && !_isUpcoming;

  String get _homeName => widget.homeTeam?.shortName ?? 'À définir';
  String get _awayName => widget.awayTeam?.shortName ?? 'À définir';

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(afconTimezoneProvider);
    // Horloge 30 s uniquement utile pour les matchs à venir (éco batterie).
    final now = _isUpcoming ? ref.watch(afconNowProvider) : DateTime.now();

    return Semantics(
      container: true,
      button: widget.onTap != null,
      label: '$_homeName contre $_awayName, '
          '${AfconMatchTheme.statusLabel(_m.status)}'
          '${_maskScores ? ', score masqué' : ', ${_m.displayScore}'}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: _openQuickActions,
          borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
          child: widget.variant == MatchCardVariant.compact
              ? _buildCompact(prefs)
              : _buildFull(prefs, now),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🃏 VARIANTE FULL
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildFull(AfconTimezonePrefs prefs, DateTime now) {
    return Container(
      decoration: AfconMatchTheme.card(
        isLive: _isLive,
        isFeatured: _m.isFeatured,
      ),
      padding: AfconMatchTheme.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Ligne 1 : statut + phase + stade + 🔔 ───
          Row(
            children: [
              _StatusBadge(match: _m),
              const SizedBox(width: AfconMatchTheme.gapSm),
              _StageChip(match: _m),
              if (_m.isFeatured) ...[
                const SizedBox(width: AfconMatchTheme.gapXs),
                const Icon(Icons.star_rounded,
                    color: AfconMatchTheme.primaryGold, size: 16),
              ],
              const Spacer(),
              if (widget.stadium != null)
                Flexible(
                  child: Text(
                    '${widget.stadium!.name} · ${widget.stadium!.city}',
                    style: AfconMatchTheme.caption,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              const SizedBox(width: AfconMatchTheme.gapXs),
              _FollowBell(
                match: _m,
                onFollowChanged: widget.onFollowChanged,
              ),
            ],
          ),
          const SizedBox(height: AfconMatchTheme.gapMd),

          // ─── Ligne 2 : équipes + score / heure ───
          Row(
            children: [
              Expanded(
                child: _TeamSide(
                  team: widget.homeTeam,
                  fallbackName: _homeName,
                  isWinner: _isFinished &&
                      (_m.homeScore ?? 0) > (_m.awayScore ?? 0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AfconMatchTheme.gapMd),
                child: _CenterBlock(
                  match: _m,
                  prefs: prefs,
                  now: now,
                  masked: _maskScores,
                  onReveal: () => setState(() => _revealed = true),
                ),
              ),
              Expanded(
                child: _TeamSide(
                  team: widget.awayTeam,
                  fallbackName: _awayName,
                  alignEnd: true,
                  isWinner: _isFinished &&
                      (_m.awayScore ?? 0) > (_m.homeScore ?? 0),
                ),
              ),
            ],
          ),

          // ─── Ligne 3 : info perturbation ───
          if (_isDisrupted) ...[
            const SizedBox(height: AfconMatchTheme.gapSm),
            Text(
              _m.status == MatchStatus.postponed
                  ? '⚠️ Match reporté — nouvelle date à confirmer'
                  : _m.status == MatchStatus.cancelled
                      ? '⚠️ Match annulé'
                      : '⚠️ Match interrompu',
              style: AfconMatchTheme.caption.copyWith(
                color: AfconMatchTheme.forStatus(_m.status),
              ),
            ),
          ],

          // ─── Footer : diffuseur / spectateurs ───
          if (widget.showFooter && _hasFooterInfo) ...[
            const SizedBox(height: AfconMatchTheme.gapMd),
            const Divider(height: 1, color: AfconMatchTheme.outline),
            const SizedBox(height: AfconMatchTheme.gapSm),
            Row(
              children: [
                if (_m.broadcastChannel != null) ...[
                  const Icon(Icons.tv_rounded,
                      size: 13, color: AfconMatchTheme.textFaint),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _m.broadcastChannel!,
                      style: AfconMatchTheme.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const Spacer(),
                if (_m.viewersCount > 0) ...[
                  const Icon(Icons.visibility_outlined,
                      size: 13, color: AfconMatchTheme.textFaint),
                  const SizedBox(width: 4),
                  Text(
                    _fmtCount(_m.viewersCount),
                    style: AfconMatchTheme.caption,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  bool get _hasFooterInfo =>
      _m.broadcastChannel != null || _m.viewersCount > 0;

  // ═══════════════════════════════════════════════════════════════════════
  // 📏 VARIANTE COMPACTE (semaine / mes matchs)
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildCompact(AfconTimezonePrefs prefs) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AfconMatchTheme.gapSm,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _isLive
            ? AfconMatchTheme.liveRed.withOpacity(0.06)
            : Colors.transparent,
        border: const Border(
          bottom: BorderSide(color: AfconMatchTheme.outline),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: _isLive
                ? Text(
                    AfconMatchTheme.statusLabel(_m.status),
                    style: AfconMatchTheme.badge
                        .copyWith(color: AfconMatchTheme.liveRed),
                  )
                : _isUpcoming
                    ? Text(
                        AfconTimezoneService.hourLabel(_m.scheduledAt, prefs)
                            .split(' · ')
                            .first,
                        style: AfconMatchTheme.badge
                            .copyWith(color: AfconMatchTheme.primaryGold),
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(
                        _maskScores ? '•–•' : _m.displayScore,
                        style: AfconMatchTheme.cardTitle,
                      ),
          ),
          const SizedBox(width: AfconMatchTheme.gapSm),
          _Flag(team: widget.homeTeam, size: 18),
          const SizedBox(width: 4),
          Expanded(
            child: Text(_homeName,
                style: AfconMatchTheme.cardTitle,
                overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              _isUpcoming ? 'vs' : (_maskScores ? '•–•' : _m.displayScore),
              style: AfconMatchTheme.caption.copyWith(
                color: _isLive
                    ? AfconMatchTheme.liveRed
                    : AfconMatchTheme.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(_awayName,
                style: AfconMatchTheme.cardTitle,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 4),
          _Flag(team: widget.awayTeam, size: 18),
          _FollowBell(
            match: _m,
            compact: true,
            onFollowChanged: widget.onFollowChanged,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⚡ ACTIONS RAPIDES (appui long)
  // ═══════════════════════════════════════════════════════════════════════

  void _openQuickActions() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuickActionsSheet(
        match: _m,
        homeName: _homeName,
        awayName: _awayName,
        homeTeam: widget.homeTeam,
        awayTeam: widget.awayTeam,
        onTap: widget.onTap,
        onShare: widget.onShare,
        onTickets: widget.onTickets,
        onDirections: widget.onDirections,
      ),
    );
  }

  static String _fmtCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ BADGE STATUT (pulse LIVE isolé dans un RepaintBoundary)
// ═══════════════════════════════════════════════════════════════════════════

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.match});
  final AfconMatch match;

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;
    final color = isLive ? Colors.white : AfconMatchTheme.forStatus(match.status);
    final label = isLive && match.status == MatchStatus.live
        ? "LIVE ${match.currentMinute ?? 0}'"
            '${match.addedTime != null ? '+${match.addedTime}' : ''}'
        : AfconMatchTheme.statusLabel(match.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: AfconMatchTheme.statusBadge(match.status),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLive) ...[
            const RepaintBoundary(child: _PulseDot()),
            const SizedBox(width: 5),
          ],
          Text(label, style: AfconMatchTheme.badge.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AfconMatchTheme.livePulse,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.45 + _c.value * 0.55),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ CHIP PHASE / GROUPE
// ═══════════════════════════════════════════════════════════════════════════

class _StageChip extends StatelessWidget {
  const _StageChip({required this.match});
  final AfconMatch match;

  String get _label {
    if (match.stage == CompetitionStage.groupStage &&
        match.groupLetter != null) {
      return 'Groupe ${match.groupLetter!.name.toUpperCase()}';
    }
    switch (match.stage) {
      case CompetitionStage.groupStage:
        return 'Groupes';
      case CompetitionStage.roundOf16:
        return '8ᵉˢ';
      case CompetitionStage.quarterFinal:
        return 'Quarts';
      case CompetitionStage.semiFinal:
        return 'Demies';
      case CompetitionStage.thirdPlace:
        return '3ᵉ place';
      case CompetitionStage.finalMatch:
        return '🏆 Finale';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = match.stage == CompetitionStage.groupStage &&
            match.groupLetter != null
        ? AfconMatchTheme.forGroup(match.groupLetter!)
        : AfconMatchTheme.forStage(match.stage);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: AfconMatchTheme.pill(color),
      child: Text(
        _label,
        style: AfconMatchTheme.badge.copyWith(color: color),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔔 CLOCHES DE SUIVI (sélecteur fin → rebuild minimal)
// ═══════════════════════════════════════════════════════════════════════════

class _FollowBell extends ConsumerWidget {
  const _FollowBell({
    required this.match,
    this.compact = false,
    this.onFollowChanged,
  });

  final AfconMatch match;
  final bool compact;
  final ValueChanged<bool>? onFollowChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(isMatchFollowedProvider(match.id));
    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: EdgeInsets.zero,
      iconSize: compact ? 18 : 20,
      tooltip: followed ? 'Rappels activés' : 'Activer les rappels',
      onPressed: () {
        HapticFeedback.selectionClick();
        final nowFollowed = ref
            .read(afconFavoritesProvider.notifier)
            .toggleFollowMatch(match);
        onFollowChanged?.call(nowFollowed);
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            backgroundColor: AfconMatchTheme.surface,
            duration: const Duration(seconds: 2),
            content: Text(
              nowFollowed
                  ? '🔔 Rappels activés pour ce match'
                  : '🔕 Rappels désactivés',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        );
      },
      icon: AnimatedSwitcher(
        duration: AfconMatchTheme.animFast,
        child: Icon(
          followed
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          key: ValueKey<bool>(followed),
          color: followed
              ? AfconMatchTheme.primaryGold
              : AfconMatchTheme.textFaint,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ DRAPEAU (CachedNetworkImage + fallback emoji, convention du dépôt)
// ═══════════════════════════════════════════════════════════════════════════

class _Flag extends StatelessWidget {
  const _Flag({this.team, required this.size});
  final AfconTeam? team;
  final double size;

  @override
  Widget build(BuildContext context) {
    final emoji = team?.country.flagEmoji ?? '🏳️';
    return SizedBox(
      width: size,
      height: size,
      child: team == null
          ? Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.8)))
          : ClipOval(
              child: CachedNetworkImage(
                imageUrl: team!.flagUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Center(
                  child: Text(emoji, style: TextStyle(fontSize: size * 0.8)),
                ),
                errorWidget: (_, __, ___) => Center(
                  child: Text(emoji, style: TextStyle(fontSize: size * 0.8)),
                ),
              ),
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 CÔTÉ ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _TeamSide extends StatelessWidget {
  const _TeamSide({
    required this.team,
    required this.fallbackName,
    this.alignEnd = false,
    this.isWinner = false,
  });

  final AfconTeam? team;
  final String fallbackName;
  final bool alignEnd;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Flag(team: team, size: 36),
        const SizedBox(height: 6),
        Text(
          fallbackName,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: AfconMatchTheme.cardTitle.copyWith(
            color: isWinner
                ? AfconMatchTheme.primaryGold
                : AfconMatchTheme.textPrimary,
            fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
          ),
        ),
        if (team?.worldRanking != null)
          Text('FIFA #${team!.worldRanking}', style: AfconMatchTheme.caption),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 BLOC CENTRAL : score / VS + heure double fuseau + countdown
// ═══════════════════════════════════════════════════════════════════════════

class _CenterBlock extends StatelessWidget {
  const _CenterBlock({
    required this.match,
    required this.prefs,
    required this.now,
    required this.masked,
    required this.onReveal,
  });

  final AfconMatch match;
  final AfconTimezonePrefs prefs;
  final DateTime now;
  final bool masked;
  final VoidCallback onReveal;

  bool get _hasPens =>
      match.homePenaltyScore != null && match.awayPenaltyScore != null;

  @override
  Widget build(BuildContext context) {
    if (match.status == MatchStatus.upcoming) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('VS',
              style: TextStyle(
                  color: AfconMatchTheme.textFaint,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 4),
          SizedBox(
            width: 110,
            child: Text(
              AfconTimezoneService.hourLabel(match.scheduledAt, prefs),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AfconMatchTheme.badge.copyWith(
                color: AfconMatchTheme.primaryGold,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: AfconMatchTheme.pill(AfconMatchTheme.primaryGold),
            child: Text(
              AfconTimezoneService.countdown(match.scheduledAt, now),
              style: AfconMatchTheme.badge.copyWith(
                color: AfconMatchTheme.primaryGold,
                fontSize: 9,
              ),
            ),
          ),
        ],
      );
    }

    final scoreColor = match.status.isLive
        ? AfconMatchTheme.liveRed
        : AfconMatchTheme.textPrimary;

    return GestureDetector(
      onTap: masked ? onReveal : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (match.status == MatchStatus.live)
            Text(
              "${match.currentMinute ?? 0}'"
              "${match.addedTime != null ? '+${match.addedTime}' : ''}",
              style: AfconMatchTheme.minute,
            )
          else if (match.status == MatchStatus.halftime)
            const Text('MI-TEMPS',
                style: AfconMatchTheme.badge)
          else if (match.status == MatchStatus.extraTime)
            const Text('PROLONGATIONS',
                style: AfconMatchTheme.badge)
          else if (match.status == MatchStatus.penalties)
            const Text('TIRS AU BUT',
                style: AfconMatchTheme.badge),
          const SizedBox(height: 4),
          Text(
            masked ? '• – •' : match.displayScore,
            style: AfconMatchTheme.score.copyWith(
              fontSize: 26,
              letterSpacing: 2,
              color: masked ? AfconMatchTheme.textFaint : scoreColor,
            ),
          ),
          if (masked)
            const Text('tap pour révéler', style: AfconMatchTheme.caption)
          else if (_hasPens)
            Text(
              'TAB ${match.homePenaltyScore}–${match.awayPenaltyScore}',
              style: AfconMatchTheme.badge.copyWith(
                color: AfconMatchTheme.primaryGold,
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚡ BOTTOM SHEET ACTIONS RAPIDES + CONFIG DES RAPPELS
// ═══════════════════════════════════════════════════════════════════════════

class _QuickActionsSheet extends ConsumerWidget {
  const _QuickActionsSheet({
    required this.match,
    required this.homeName,
    required this.awayName,
    this.homeTeam,
    this.awayTeam,
    this.onTap,
    this.onShare,
    this.onTickets,
    this.onDirections,
  });

  final AfconMatch match;
  final String homeName;
  final String awayName;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback? onTap;
  final VoidCallback? onShare;
  final VoidCallback? onTickets;
  final VoidCallback? onDirections;

  static const _offsetChoices = <(int, String)>[
    (1440, 'H−24'),
    (60, 'H−1'),
    (30, 'H−30'),
    (15, 'H−15'),
    (5, 'H−5'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = ref.watch(afconFavoritesProvider);
    final prefs = ref.watch(afconTimezoneProvider);
    final followed = fav.isFollowed(match.id);
    final reminder = fav.reminderFor(match.id);
    final notifier = ref.read(afconFavoritesProvider.notifier);

    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: AfconMatchTheme.midnightBlack,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AfconMatchTheme.rSheet),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${homeTeam?.country.flagEmoji ?? '🏳️'} $homeName  vs  '
                '$awayName ${awayTeam?.country.flagEmoji ?? '🏳️'}',
                style: AfconMatchTheme.sectionTitle,
              ),
              const SizedBox(height: 4),
              Text(
                AfconTimezoneService.kickoffLabel(match.scheduledAt, prefs),
                style: AfconMatchTheme.caption,
              ),
              const SizedBox(height: 12),

              // ─── Suivi ON/OFF ───
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AfconMatchTheme.primaryGold,
                title: const Text('Suivre ce match',
                    style: AfconMatchTheme.cardTitle),
                subtitle: const Text(
                  'Rappels avant match + événements en direct',
                  style: AfconMatchTheme.caption,
                ),
                value: followed,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  notifier.toggleFollowMatch(match);
                },
              ),

              // ─── Offsets de rappel ───
              const SizedBox(height: 8),
              Text('Rappels avant le coup d\'envoi',
                  style: AfconMatchTheme.caption.copyWith(
                    color: AfconMatchTheme.textSecondary,
                  )),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (minutes, label) in _offsetChoices)
                    _OffsetChip(
                      label: label,
                      selected: reminder?.offsetsMinutes.contains(minutes) ??
                          false,
                      enabled: followed,
                      onTap: () {
                        final current = [
                          ...(reminder?.offsetsMinutes ?? const <int>[]),
                        ];
                        if (current.contains(minutes)) {
                          current.remove(minutes);
                        } else {
                          current.add(minutes);
                        }
                        notifier.setMatchReminderOffsets(match.id, current);
                      },
                    ),
                ],
              ),
              if (!followed)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Activez le suivi pour configurer les rappels.',
                    style: AfconMatchTheme.caption,
                  ),
                ),

              const SizedBox(height: 16),
              const Divider(color: AfconMatchTheme.outline),

              // ─── Actions ───
              _ActionTile(
                icon: Icons.open_in_new_rounded,
                label: 'Voir la fiche du match',
                onTap: () {
                  Navigator.pop(context);
                  onTap?.call();
                },
              ),
              if (onShare != null)
                _ActionTile(
                  icon: Icons.share_outlined,
                  label: 'Partager ce match',
                  onTap: () {
                    Navigator.pop(context);
                    onShare!.call();
                  },
                ),
              if (onTickets != null && match.status == MatchStatus.upcoming)
                _ActionTile(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Billetterie officielle',
                  color: AfconMatchTheme.primaryGold,
                  onTap: () {
                    Navigator.pop(context);
                    onTickets!.call();
                  },
                ),
              if (onDirections != null)
                _ActionTile(
                  icon: Icons.directions_bus_outlined,
                  label: 'Y aller — navettes & itinéraire',
                  onTap: () {
                    Navigator.pop(context);
                    onDirections!.call();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OffsetChip extends StatelessWidget {
  const _OffsetChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AfconMatchTheme.rPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AfconMatchTheme.primaryGold.withOpacity(0.18)
                : Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(AfconMatchTheme.rPill),
            border: Border.all(
              color: selected
                  ? AfconMatchTheme.primaryGold
                  : AfconMatchTheme.outline,
            ),
          ),
          child: Text(
            label,
            style: AfconMatchTheme.badge.copyWith(
              color: selected
                  ? AfconMatchTheme.primaryGold
                  : AfconMatchTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon,
          color: color ?? AfconMatchTheme.textSecondary, size: 20),
      title: Text(label,
          style: AfconMatchTheme.cardTitle.copyWith(color: color)),
      trailing: const Icon(Icons.chevron_right,
          color: AfconMatchTheme.textDisabled, size: 18),
      onTap: onTap,
    );
  }
}
