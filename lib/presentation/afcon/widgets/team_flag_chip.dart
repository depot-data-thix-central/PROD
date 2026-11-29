// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/team_flag_chip.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ WIDGET DRAPEAU ÉQUIPE - COMPOSANT ATOMIQUE RÉUTILISABLE
// ─ 5 tailles (xs, sm, md, lg, xl) × 4 variantes (circle, rect, chip, badge)
// ─ Fallback emoji automatique si image indisponible (offline-first)
// ─ Cache mémoire limité (perf millions de widgets)
// ─ Semantics complets (accessibilité lecteurs d'écran)
// ─ Badges : Pays hôte 🏟️ | Qualifié ✓ | Capitaine C
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES PARTAGÉES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kCardBg = Color(0xFF1A1F3A);

/// Tailles standardisées du drapeau
enum FlagSize {
  xs(20, 10, 8),
  sm(32, 14, 10),
  md(44, 20, 12),
  lg(60, 28, 14),
  xl(88, 40, 18);

  const FlagSize(this.dimension, this.emojiSize, this.labelSize);
  final double dimension;
  final double emojiSize;
  final double labelSize;
}

/// Forme du conteneur de drapeau
enum FlagShape { circle, roundedRect, square }

/// Statut de qualification affiché en badge
enum QualificationStatus { none, qualified, bestThird, eliminated, host }

// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ WIDGET PRINCIPAL : TeamFlagChip
// ═══════════════════════════════════════════════════════════════════════════

class TeamFlagChip extends StatelessWidget {
  /// Équipe à afficher. Si null → placeholder "À déterminer"
  final AfconTeam? team;

  /// Taille du drapeau
  final FlagSize size;

  /// Forme du conteneur
  final FlagShape shape;

  /// Afficher le nom de l'équipe sous le drapeau
  final bool showName;

  /// Utiliser le nom court (ex: "RDC") au lieu du nom complet
  final bool useShortName;

  /// Bordure dorée si l'équipe est gagnante
  final bool isWinner;

  /// Bordure dorée + glow si pays hôte
  final bool highlightHost;

  /// Badge de qualification (coin supérieur droit)
  final QualificationStatus qualification;

  /// Callback au tap (null = non cliquable)
  final VoidCallback? onTap;

  /// Assombrir si éliminé
  final bool dimmed;

  /// Nombre max de lignes pour le nom
  final int nameMaxLines;

  const TeamFlagChip({
    super.key,
    required this.team,
    this.size = FlagSize.md,
    this.shape = FlagShape.circle,
    this.showName = false,
    this.useShortName = true,
    this.isWinner = false,
    this.highlightHost = false,
    this.qualification = QualificationStatus.none,
    this.onTap,
    this.dimmed = false,
    this.nameMaxLines = 1,
  });

  /// Constructeur pratique : drapeau seul (petit)
  const TeamFlagChip.small({
    super.key,
    required this.team,
    this.onTap,
    this.isWinner = false,
    this.dimmed = false,
  })  : size = FlagSize.sm,
        shape = FlagShape.circle,
        showName = false,
        useShortName = true,
        highlightHost = false,
        qualification = QualificationStatus.none,
        nameMaxLines = 1;

  /// Constructeur pratique : drapeau + nom (moyen)
  const TeamFlagChip.withName({
    super.key,
    required this.team,
    this.onTap,
    this.isWinner = false,
    this.useShortName = true,
    this.dimmed = false,
    this.nameMaxLines = 2,
  })  : size = FlagSize.md,
        shape = FlagShape.circle,
        showName = true,
        highlightHost = false,
        qualification = QualificationStatus.none;

  /// Constructeur pratique : héros (grand, pour header match)
  const TeamFlagChip.hero({
    super.key,
    required this.team,
    this.onTap,
    this.isWinner = false,
    this.highlightHost = true,
  })  : size = FlagSize.xl,
        shape = FlagShape.circle,
        showName = true,
        useShortName = false,
        qualification = QualificationStatus.none,
        dimmed = false,
        nameMaxLines = 2;

  @override
  Widget build(BuildContext context) {
    // Placeholder si équipe inconnue (match à élimination non défini)
    if (team == null) {
      return _UnknownTeamPlaceholder(size: size, shape: shape, showName: showName);
    }

    final isHost = highlightHost && team!.country.isHost;
    final borderColor = _resolveBorderColor(isHost);
    final borderWidth = isWinner || isHost ? 2.5 : 1.5;

    Widget flagWidget = Container(
      width: size.dimension,
      height: size.dimension,
      decoration: BoxDecoration(
        shape: shape == FlagShape.circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape == FlagShape.circle
            ? null
            : BorderRadius.circular(shape == FlagShape.roundedRect ? 8 : 0),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: (isWinner || isHost)
            ? [
                BoxShadow(
                  color: borderColor.withOpacity(0.35),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: _FlagImage(team: team!, size: size, shape: shape),
    );

    // Assombrir si éliminé
    if (dimmed) {
      flagWidget = Opacity(opacity: 0.45, child: flagWidget);
    }

    // Ajouter badge de qualification
    if (qualification != QualificationStatus.none) {
      flagWidget = Stack(
        clipBehavior: Clip.none,
        children: [
          flagWidget,
          Positioned(
            right: -2,
            top: -2,
            child: _QualificationBadge(status: qualification, size: size),
          ),
        ],
      );
    }

    // Assembler avec le nom si demandé
    final content = showName
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              flagWidget,
              SizedBox(height: size == FlagSize.xl ? 10 : 6),
              _TeamNameLabel(
                team: team!,
                size: size,
                useShortName: useShortName,
                isWinner: isWinner,
                maxLines: nameMaxLines,
                dimmed: dimmed,
              ),
            ],
          )
        : flagWidget;

    // Semantics pour accessibilité
    final semanticLabel = _buildSemanticLabel();

    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      enabled: onTap != null,
      child: onTap == null
          ? RepaintBoundary(child: content)
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: RepaintBoundary(child: content),
                ),
              ),
            ),
    );
  }

  Color _resolveBorderColor(bool isHost) {
    if (isWinner || isHost) return _kGold;
    switch (qualification) {
      case QualificationStatus.qualified:
        return _kGreen;
      case QualificationStatus.eliminated:
        return _kRed.withOpacity(0.5);
      case QualificationStatus.bestThird:
        return _kGold.withOpacity(0.6);
      default:
        return Colors.white.withOpacity(0.2);
    }
  }

  String _buildSemanticLabel() {
    final buffer = StringBuffer(team!.name);
    if (team!.country.isHost) buffer.write(', pays hôte');
    if (isWinner) buffer.write(', vainqueur');
    switch (qualification) {
      case QualificationStatus.qualified:
        buffer.write(', qualifié');
        break;
      case QualificationStatus.bestThird:
        buffer.write(', meilleur troisième');
        break;
      case QualificationStatus.eliminated:
        buffer.write(', éliminé');
        break;
      default:
        break;
    }
    if (team!.played > 0) {
      buffer.write(', ${team!.points} points');
    }
    return buffer.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🖼️ IMAGE DRAPEAU (avec fallback emoji offline-first)
// ═══════════════════════════════════════════════════════════════════════════

class _FlagImage extends StatelessWidget {
  final AfconTeam team;
  final FlagSize size;
  final FlagShape shape;

  const _FlagImage({
    required this.team,
    required this.size,
    required this.shape,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = shape == FlagShape.circle
        ? null
        : BorderRadius.circular(shape == FlagShape.roundedRect ? 7 : 0);

    Widget image = CachedNetworkImage(
      imageUrl: team.flagUrl,
      fit: BoxFit.cover,
      // Limite le cache mémoire : crucial pour millions de widgets
      memCacheWidth: (size.dimension * 2).toInt(),
      memCacheHeight: (size.dimension * 2).toInt(),
      fadeInDuration: const Duration(milliseconds: 150),
      fadeOutDuration: Duration.zero,
      placeholder: (_, __) => _EmojiFallback(team: team, size: size),
      errorWidget: (_, __, ___) => _EmojiFallback(team: team, size: size),
    );

    return shape == FlagShape.circle
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: borderRadius!, child: image);
  }
}

class _EmojiFallback extends StatelessWidget {
  final AfconTeam team;
  final FlagSize size;

  const _EmojiFallback({required this.team, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.withOpacity(0.08),
      child: Center(
        child: Text(
          team.country.flagEmoji,
          style: TextStyle(fontSize: size.emojiSize),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ LABEL NOM ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _TeamNameLabel extends StatelessWidget {
  final AfconTeam team;
  final FlagSize size;
  final bool useShortName;
  final bool isWinner;
  final int maxLines;
  final bool dimmed;

  const _TeamNameLabel({
    required this.team,
    required this.size,
    required this.useShortName,
    required this.isWinner,
    required this.maxLines,
    required this.dimmed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.dimension * 1.8,
      child: Text(
        useShortName ? team.shortName : team.name,
        style: TextStyle(
          color: dimmed
              ? Colors.white38
              : isWinner
                  ? _kGold
                  : Colors.white,
          fontSize: size.labelSize,
          fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
          height: 1.2,
        ),
        textAlign: TextAlign.center,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ✅ BADGE QUALIFICATION
// ═══════════════════════════════════════════════════════════════════════════

class _QualificationBadge extends StatelessWidget {
  final QualificationStatus status;
  final FlagSize size;

  const _QualificationBadge({required this.status, required this.size});

  @override
  Widget build(BuildContext context) {
    final config = _badgeConfig();
    final badgeDimension = size.dimension * 0.32;

    return Container(
      width: badgeDimension.clamp(14.0, 26.0),
      height: badgeDimension.clamp(14.0, 26.0),
      decoration: BoxDecoration(
        color: config.color,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0A0E21), width: 1.5),
      ),
      child: Center(
        child: Icon(
          config.icon,
          color: Colors.white,
          size: (badgeDimension * 0.6).clamp(8.0, 15.0),
        ),
      ),
    );
  }

  ({Color color, IconData icon}) _badgeConfig() {
    switch (status) {
      case QualificationStatus.qualified:
        return (color: _kGreen, icon: Icons.check);
      case QualificationStatus.bestThird:
        return (color: _kGold, icon: Icons.star);
      case QualificationStatus.eliminated:
        return (color: _kRed, icon: Icons.close);
      case QualificationStatus.host:
        return (color: _kGold, icon: Icons.stadium);
      case QualificationStatus.none:
        return (color: Colors.transparent, icon: Icons.circle);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ❓ PLACEHOLDER ÉQUIPE INCONNUE (matchs à élimination)
// ═══════════════════════════════════════════════════════════════════════════

class _UnknownTeamPlaceholder extends StatelessWidget {
  final FlagSize size;
  final FlagShape shape;
  final bool showName;

  const _UnknownTeamPlaceholder({
    required this.size,
    required this.shape,
    required this.showName,
  });

  @override
  Widget build(BuildContext context) {
    final container = Container(
      width: size.dimension,
      height: size.dimension,
      decoration: BoxDecoration(
        shape: shape == FlagShape.circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape == FlagShape.circle ? null : BorderRadius.circular(8),
        color: Colors.white.withOpacity(0.05),
        border: Border.all(
          color: Colors.white.withOpacity(0.15),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.help_outline,
          color: Colors.white24,
          size: size.emojiSize,
        ),
      ),
    );

    if (!showName) {
      return Semantics(label: 'Équipe à déterminer', child: container);
    }

    return Semantics(
      label: 'Équipe à déterminer',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          container,
          const SizedBox(height: 6),
          SizedBox(
            width: size.dimension * 1.8,
            child: Text(
              'À déterminer',
              style: TextStyle(
                color: Colors.white38,
                fontSize: size.labelSize,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 WIDGET SECONDAIRE : TeamChipWithName (ligne horizontale)
// ═══════════════════════════════════════════════════════════════════════════

/// Chip horizontal : drapeau + nom + stats optionnelles
/// Utilisé dans les listes d'équipes, classements, sélecteurs
class TeamChipWithName extends StatelessWidget {
  final AfconTeam team;
  final bool showPoints;
  final bool showRanking;
  final bool showHostBadge;
  final bool showCaptainBadge;
  final bool isSelected;
  final bool trailingChevron;
  final VoidCallback? onTap;
  final Widget? trailing;

  const TeamChipWithName({
    super.key,
    required this.team,
    this.showPoints = false,
    this.showRanking = false,
    this.showHostBadge = true,
    this.showCaptainBadge = false,
    this.isSelected = false,
    this.trailingChevron = false,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _semanticLabel(),
      button: onTap != null,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? _kGold.withOpacity(0.12)
                  : Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? _kGold : Colors.white.withOpacity(0.08),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                // Drapeau
                TeamFlagChip.small(team: team),
                const SizedBox(width: 12),

                // Nom + sous-infos
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              team.name,
                              style: TextStyle(
                                color: isSelected ? _kGold : Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (showCaptainBadge) ...[
                            const SizedBox(width: 6),
                            const _MiniBadge(label: 'C', color: _kGold),
                          ],
                        ],
                      ),
                      if (showRanking && team.worldRanking != null ||
                          showHostBadge && team.country.isHost)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              if (showHostBadge && team.country.isHost)
                                const _MiniBadge(label: '🏟️ HÔTE', color: _kGold),
                              if (showRanking && team.worldRanking != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  'FIFA #${team.worldRanking}',
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Trailing : points ou widget custom
                if (trailing != null)
                  trailing!
                else if (showPoints && team.played > 0)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${team.points}',
                        style: const TextStyle(
                          color: _kGold,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'pts',
                        style: TextStyle(color: Colors.white38, fontSize: 9),
                      ),
                    ],
                  ),

                if (trailingChevron) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _semanticLabel() {
    final buffer = StringBuffer(team.name);
    if (team.country.isHost) buffer.write(', pays hôte');
    if (showPoints && team.played > 0) buffer.write(', ${team.points} points');
    if (team.worldRanking != null) {
      buffer.write(', classement FIFA ${team.worldRanking}');
    }
    return buffer.toString();
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔄 WIDGET SECONDAIRE : TeamVersusRow (affiche un match compact)
// ═══════════════════════════════════════════════════════════════════════════

/// Ligne "🇨🇩 RDC  2 - 1  Maroc 🇲🇦" réutilisable partout
class TeamVersusRow extends StatelessWidget {
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final AfconMatch match;
  final FlagSize flagSize;
  final bool showFlags;
  final bool useShortNames;
  final VoidCallback? onTap;

  const TeamVersusRow({
    super.key,
    required this.homeTeam,
    required this.awayTeam,
    required this.match,
    this.flagSize = FlagSize.sm,
    this.showFlags = true,
    this.useShortNames = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;
    final isFinished = match.status.isCompleted;
    final homeWins = isFinished && (match.homeScore ?? 0) > (match.awayScore ?? 0);
    final awayWins = isFinished && (match.awayScore ?? 0) > (match.homeScore ?? 0);

    return Semantics(
      label: _semanticLabel(),
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(
              children: [
                // Domicile
                Expanded(
                  child: Row(
                    children: [
                      if (showFlags && homeTeam != null) ...[
                        Text(
                          homeTeam!.country.flagEmoji,
                          style: TextStyle(fontSize: flagSize.emojiSize),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          _name(homeTeam),
                          style: TextStyle(
                            color: homeWins ? _kGold : Colors.white,
                            fontSize: flagSize.labelSize + 1,
                            fontWeight:
                                homeWins ? FontWeight.bold : FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                // Score central
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    match.status == MatchStatus.upcoming
                        ? 'vs'
                        : '${match.homeScore ?? 0} - ${match.awayScore ?? 0}',
                    style: TextStyle(
                      color: isLive ? _kRed : Colors.white70,
                      fontSize: flagSize.labelSize + 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // Extérieur
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          _name(awayTeam),
                          style: TextStyle(
                            color: awayWins ? _kGold : Colors.white,
                            fontSize: flagSize.labelSize + 1,
                            fontWeight:
                                awayWins ? FontWeight.bold : FontWeight.w500,
                          ),
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (showFlags && awayTeam != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          awayTeam!.country.flagEmoji,
                          style: TextStyle(fontSize: flagSize.emojiSize),
                        ),
                      ],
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

  String _name(AfconTeam? team) {
    if (team == null) return 'TBD';
    return useShortNames ? team.shortName : team.name;
  }

  String _semanticLabel() {
    final home = homeTeam?.name ?? 'À déterminer';
    final away = awayTeam?.name ?? 'À déterminer';
    if (match.status == MatchStatus.upcoming) {
      return '$home contre $away, match à venir';
    }
    return '$home ${match.homeScore ?? 0}, $away ${match.awayScore ?? 0}';
  }
}
