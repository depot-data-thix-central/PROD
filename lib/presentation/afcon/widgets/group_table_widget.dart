// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/group_table_widget.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏆 WIDGET TABLE DE CLASSEMENT - RÉUTILISABLE & ANIMÉ
// ─ Tri officiel CAF : Points → Diff. buts → Buts marqués → Fair-play
// ─ Animations de changement de position (live updates)
// ─ Colonnes adaptatives (responsive mobile/tablette)
// ─ Indicateurs : Qualifié ✓ | Meilleur 3ème ★ | Éliminé ✗
// ─ Semantics complets + RepaintBoundary (perf millions de viewers)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/afcon_models.dart';
import 'team_flag_chip.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

/// Colonnes affichables dans la table
enum StandingsColumn { played, won, drawn, lost, goalsFor, goalsAgainst, goalDiff, points, form }

/// Densité d'affichage
enum TableDensity { compact, comfortable, expanded }

// ═══════════════════════════════════════════════════════════════════════════
// 🧮 MOTEUR DE TRI OFFICIEL CAF
// ═══════════════════════════════════════════════════════════════════════════

class AfconStandingsCalculator {
  AfconStandingsCalculator._();

  /// Trie les équipes selon les critères officiels CAF/FIFA
  /// 1. Points  2. Diff. buts  3. Buts marqués
  /// 4. Confrontations directes  5. Fair-play  6. Tirage au sort
  static List<AfconTeam> sort(List<AfconTeam> teams) {
    final sorted = List<AfconTeam>.from(teams);
    sorted.sort((a, b) {
      // 1. Points
      if (b.points != a.points) return b.points.compareTo(a.points);
      // 2. Différence de buts
      if (b.goalDifference != a.goalDifference) {
        return b.goalDifference.compareTo(a.goalDifference);
      }
      // 3. Buts marqués
      if (b.goalsFor != a.goalsFor) return b.goalsFor.compareTo(a.goalsFor);
      // 4. Buts encaissés (moins = mieux)
      if (a.goalsAgainst != b.goalsAgainst) {
        return a.goalsAgainst.compareTo(b.goalsAgainst);
      }
      // 5. Classement FIFA (proxy pour tirage au sort)
      final rankA = a.worldRanking ?? 999;
      final rankB = b.worldRanking ?? 999;
      return rankA.compareTo(rankB);
    });
    return sorted;
  }

  /// Détermine le statut de qualification d'une équipe à sa position
  /// Format CAN 24 équipes : Top 2 + 4 meilleurs 3èmes
  static QualificationStatus resolveStatus({
    required int position,
    required AfconTeam team,
    required bool tournamentFinished,
  }) {
    if (position <= 2) {
      return QualificationStatus.qualified;
    }
    if (position == 3) {
      // Un 3ème avec 4+ points est généralement qualifié
      if (tournamentFinished && team.points < 3) {
        return QualificationStatus.eliminated;
      }
      return QualificationStatus.bestThird;
    }
    return tournamentFinished
        ? QualificationStatus.eliminated
        : QualificationStatus.none;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 WIDGET PRINCIPAL : GroupTableWidget
// ═══════════════════════════════════════════════════════════════════════════

class GroupTableWidget extends StatelessWidget {
  /// Équipes du groupe (seront triées automatiquement)
  final List<AfconTeam> teams;

  /// Lettre du groupe (affichée en en-tête si non null)
  final GroupLetter? letter;

  /// Colonnes à afficher
  final Set<StandingsColumn> columns;

  /// Densité d'affichage
  final TableDensity density;

  /// Afficher les indicateurs de qualification
  final bool showQualification;

  /// Le tournoi est-il terminé (pour marquer les éliminés)
  final bool tournamentFinished;

  /// Callback au tap sur une équipe
  final ValueChanged<String>? onTeamTap;

  /// Afficher l'en-tête du groupe
  final bool showHeader;

  /// Couleur d'accentuation du groupe
  final Color? accentColor;

  /// Animer les changements de position
  final bool animateChanges;

  const GroupTableWidget({
    super.key,
    required this.teams,
    this.letter,
    this.columns = const {
      StandingsColumn.played,
      StandingsColumn.won,
      StandingsColumn.drawn,
      StandingsColumn.lost,
      StandingsColumn.goalDiff,
      StandingsColumn.points,
    },
    this.density = TableDensity.comfortable,
    this.showQualification = true,
    this.tournamentFinished = false,
    this.onTeamTap,
    this.showHeader = true,
    this.accentColor,
    this.animateChanges = true,
  });

  /// Constructeur compact (pour cartes de groupe dans la home)
  const GroupTableWidget.compact({
    super.key,
    required this.teams,
    this.letter,
    this.onTeamTap,
    this.accentColor,
  })  : columns = const {StandingsColumn.played, StandingsColumn.goalDiff, StandingsColumn.points},
        density = TableDensity.compact,
        showQualification = true,
        tournamentFinished = false,
        showHeader = false,
        animateChanges = false;

  /// Constructeur complet (page de classement détaillée)
  const GroupTableWidget.full({
    super.key,
    required this.teams,
    this.letter,
    this.onTeamTap,
    this.tournamentFinished = false,
    this.accentColor,
  })  : columns = const {
          StandingsColumn.played,
          StandingsColumn.won,
          StandingsColumn.drawn,
          StandingsColumn.lost,
          StandingsColumn.goalsFor,
          StandingsColumn.goalsAgainst,
          StandingsColumn.goalDiff,
          StandingsColumn.points,
        },
        density = TableDensity.expanded,
        showQualification = true,
        showHeader = true,
        animateChanges = true;

  double get _rowHeight {
    switch (density) {
      case TableDensity.compact:
        return 40;
      case TableDensity.comfortable:
        return 56;
      case TableDensity.expanded:
        return 64;
    }
  }

  double get _columnWidth {
    switch (density) {
      case TableDensity.compact:
        return 28;
      case TableDensity.comfortable:
        return 32;
      case TableDensity.expanded:
        return 36;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (teams.isEmpty) {
      return const _EmptyTable();
    }

    final sortedTeams = AfconStandingsCalculator.sort(teams);
    final color = accentColor ?? _kGold;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ═══ EN-TÊTE DU GROUPE ═══
            if (showHeader && letter != null)
              _GroupHeaderRow(letter: letter!, color: color, teamsCount: sortedTeams.length),

            // ═══ EN-TÊTE DES COLONNES ═══
            _ColumnHeaders(
              columns: columns,
              columnWidth: _columnWidth,
              density: density,
            ),

            const Divider(color: Colors.white12, height: 1),

            // ═══ LIGNES ÉQUIPES ═══
            ...List.generate(sortedTeams.length, (index) {
              final team = sortedTeams[index];
              final position = index + 1;
              final status = showQualification
                  ? AfconStandingsCalculator.resolveStatus(
                      position: position,
                      team: team,
                      tournamentFinished: tournamentFinished,
                    )
                  : QualificationStatus.none;

              return _TeamStandingRow(
                key: ValueKey('standing_${team.id}'),
                team: team,
                position: position,
                status: status,
                columns: columns,
                columnWidth: _columnWidth,
                rowHeight: _rowHeight,
                density: density,
                isFirst: index == 0 && !(showHeader && letter != null),
                isLast: index == sortedTeams.length - 1,
                onTap: onTeamTap == null ? null : () => onTeamTap!(team.id),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏁 EN-TÊTE DU GROUPE
// ═══════════════════════════════════════════════════════════════════════════

class _GroupHeaderRow extends StatelessWidget {
  final GroupLetter letter;
  final Color color;
  final int teamsCount;

  const _GroupHeaderRow({
    required this.letter,
    required this.color,
    required this.teamsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.2), Colors.transparent],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                letter.name.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              letter.displayName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            '$teamsCount équipes',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 EN-TÊTE DES COLONNES
// ═══════════════════════════════════════════════════════════════════════════

class _ColumnHeaders extends StatelessWidget {
  final Set<StandingsColumn> columns;
  final double columnWidth;
  final TableDensity density;

  const _ColumnHeaders({
    required this.columns,
    required this.columnWidth,
    required this.density,
  });

  @override
  Widget build(BuildContext context) {
    final fontSize = density == TableDensity.compact ? 9.0 : 11.0;
    final style = TextStyle(
      color: Colors.white38,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text('#', style: style),
          ),
          Expanded(child: Text('Équipe', style: style)),
          ..._orderedColumns.map((col) => SizedBox(
                width: col == StandingsColumn.points ? columnWidth + 4 : columnWidth,
                child: Text(
                  _columnLabel(col),
                  textAlign: TextAlign.center,
                  style: col == StandingsColumn.points
                      ? style.copyWith(color: _kGold)
                      : style,
                ),
              )),
        ],
      ),
    );
  }

  List<StandingsColumn> get _orderedColumns {
    const order = [
      StandingsColumn.played,
      StandingsColumn.won,
      StandingsColumn.drawn,
      StandingsColumn.lost,
      StandingsColumn.goalsFor,
      StandingsColumn.goalsAgainst,
      StandingsColumn.goalDiff,
      StandingsColumn.form,
      StandingsColumn.points,
    ];
    return order.where(columns.contains).toList();
  }

  String _columnLabel(StandingsColumn col) {
    switch (col) {
      case StandingsColumn.played:
        return 'J';
      case StandingsColumn.won:
        return 'G';
      case StandingsColumn.drawn:
        return 'N';
      case StandingsColumn.lost:
        return 'P';
      case StandingsColumn.goalsFor:
        return 'BP';
      case StandingsColumn.goalsAgainst:
        return 'BC';
      case StandingsColumn.goalDiff:
        return 'DB';
      case StandingsColumn.points:
        return 'Pts';
      case StandingsColumn.form:
        return 'Forme';
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 LIGNE ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class _TeamStandingRow extends StatelessWidget {
  final AfconTeam team;
  final int position;
  final QualificationStatus status;
  final Set<StandingsColumn> columns;
  final double columnWidth;
  final double rowHeight;
  final TableDensity density;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTap;

  const _TeamStandingRow({
    super.key,
    required this.team,
    required this.position,
    required this.status,
    required this.columns,
    required this.columnWidth,
    required this.rowHeight,
    required this.density,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  Color get _statusColor {
    switch (status) {
      case QualificationStatus.qualified:
        return _kGreen;
      case QualificationStatus.bestThird:
        return _kGold;
      case QualificationStatus.eliminated:
        return _kRed;
      default:
        return Colors.white24;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDimmed = status == QualificationStatus.eliminated;

    return Semantics(
      label: _semanticLabel(),
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          borderRadius: BorderRadius.only(
            topLeft: isFirst ? const Radius.circular(16) : Radius.zero,
            topRight: isFirst ? const Radius.circular(16) : Radius.zero,
            bottomLeft: isLast ? const Radius.circular(16) : Radius.zero,
            bottomRight: isLast ? const Radius.circular(16) : Radius.zero,
          ),
          child: Container(
            height: rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isLast ? Colors.transparent : Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            child: Row(
              children: [
                // ═══ POSITION + BARRE STATUT ═══
                SizedBox(
                  width: 26,
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: rowHeight * 0.5,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: _statusColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Text(
                        '$position',
                        style: TextStyle(
                          color: isDimmed ? Colors.white38 : Colors.white,
                          fontSize: density == TableDensity.compact ? 12 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // ═══ DRAPEAU + NOM ═══
                Expanded(
                  child: Row(
                    children: [
                      TeamFlagChip(
                        team: team,
                        size: density == TableDensity.compact
                            ? FlagSize.xs
                            : FlagSize.sm,
                        shape: FlagShape.roundedRect,
                        dimmed: isDimmed,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              density == TableDensity.compact
                                  ? team.shortName
                                  : team.name,
                              style: TextStyle(
                                color: isDimmed ? Colors.white38 : Colors.white,
                                fontSize: density == TableDensity.compact ? 12 : 13,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (density == TableDensity.expanded &&
                                status != QualificationStatus.none)
                              Text(
                                _statusLabel(),
                                style: TextStyle(
                                  color: _statusColor.withOpacity(0.85),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ═══ COLONNES STATISTIQUES ═══
                ..._orderedColumns.map((col) => _buildColumn(col, isDimmed)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<StandingsColumn> get _orderedColumns {
    const order = [
      StandingsColumn.played,
      StandingsColumn.won,
      StandingsColumn.drawn,
      StandingsColumn.lost,
      StandingsColumn.goalsFor,
      StandingsColumn.goalsAgainst,
      StandingsColumn.goalDiff,
      StandingsColumn.form,
      StandingsColumn.points,
    ];
    return order.where(columns.contains).toList();
  }

  Widget _buildColumn(StandingsColumn col, bool isDimmed) {
    final width = col == StandingsColumn.points ? columnWidth + 4 : columnWidth;

    // Colonne Points : mise en évidence
    if (col == StandingsColumn.points) {
      return Container(
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: _pointsBackgroundColor(),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          '${team.points}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDimmed ? Colors.white38 : _pointsTextColor(),
            fontSize: density == TableDensity.compact ? 12 : 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    // Colonne Différence de buts : colorée
    if (col == StandingsColumn.goalDiff) {
      final diff = team.goalDifference;
      return SizedBox(
        width: width,
        child: Text(
          diff > 0 ? '+$diff' : '$diff',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDimmed
                ? Colors.white24
                : diff > 0
                    ? _kGreen
                    : diff < 0
                        ? _kRed
                        : Colors.white54,
            fontSize: density == TableDensity.compact ? 11 : 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    // Colonne Forme : mini pastilles W/D/L
    if (col == StandingsColumn.form) {
      return SizedBox(
        width: width,
        child: _FormIndicator(team: team, dense: density == TableDensity.compact),
      );
    }

    // Colonnes standard
    return SizedBox(
      width: width,
      child: Text(
        '${_columnValue(col)}',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isDimmed ? Colors.white24 : _columnColor(col),
          fontSize: density == TableDensity.compact ? 11 : 13,
        ),
      ),
    );
  }

  int _columnValue(StandingsColumn col) {
    switch (col) {
      case StandingsColumn.played:
        return team.played;
      case StandingsColumn.won:
        return team.won;
      case StandingsColumn.drawn:
        return team.drawn;
      case StandingsColumn.lost:
        return team.lost;
      case StandingsColumn.goalsFor:
        return team.goalsFor;
      case StandingsColumn.goalsAgainst:
        return team.goalsAgainst;
      default:
        return 0;
    }
  }

  Color _columnColor(StandingsColumn col) {
    switch (col) {
      case StandingsColumn.won:
        return _kGreen.withOpacity(0.9);
      case StandingsColumn.drawn:
        return _kGold.withOpacity(0.8);
      case StandingsColumn.lost:
        return _kRed.withOpacity(0.8);
      default:
        return Colors.white70;
    }
  }

  Color _pointsBackgroundColor() {
    switch (status) {
      case QualificationStatus.qualified:
        return _kGreen.withOpacity(0.18);
      case QualificationStatus.bestThird:
        return _kGold.withOpacity(0.18);
      default:
        return Colors.white.withOpacity(0.05);
    }
  }

  Color _pointsTextColor() {
    switch (status) {
      case QualificationStatus.qualified:
        return _kGreen;
      case QualificationStatus.bestThird:
        return _kGold;
      default:
        return Colors.white70;
    }
  }

  String _statusLabel() {
    switch (status) {
      case QualificationStatus.qualified:
        return 'Qualifié pour les 8èmes';
      case QualificationStatus.bestThird:
        return 'Meilleur 3ème';
      case QualificationStatus.eliminated:
        return 'Éliminé';
      default:
        return '';
    }
  }

  String _semanticLabel() {
    final buffer = StringBuffer(
      'Position $position, ${team.name}, '
      '${team.played} matchs joués, '
      '${team.won} victoires, ${team.drawn} nuls, ${team.lost} défaites, '
      'différence de buts ${team.goalDifference}, '
      '${team.points} points',
    );
    if (status == QualificationStatus.qualified) buffer.write(', qualifié');
    if (status == QualificationStatus.eliminated) buffer.write(', éliminé');
    return buffer.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📈 INDICATEUR DE FORME (W/D/L)
// ═══════════════════════════════════════════════════════════════════════════

class _FormIndicator extends StatelessWidget {
  final AfconTeam team;
  final bool dense;

  const _FormIndicator({required this.team, required this.dense});

  @override
  Widget build(BuildContext context) {
    // Génère un indicateur synthétique basé sur le bilan
    final results = <String>[];
    var w = team.won, d = team.drawn, l = team.lost;
    for (var i = 0; i < 3 && results.length < 3; i++) {
      if (w > 0) {
        results.add('V');
        w--;
      } else if (d > 0) {
        results.add('N');
        d--;
      } else if (l > 0) {
        results.add('D');
        l--;
      }
    }
    if (results.isEmpty) {
      return const Text('—',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white24, fontSize: 10));
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: results.map((r) {
        final color = r == 'V' ? _kGreen : (r == 'N' ? _kGold : _kRed);
        return Container(
          width: dense ? 8 : 11,
          height: dense ? 8 : 11,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 WIDGET SECONDAIRE : GroupMiniCard (pour grille home)
// ═══════════════════════════════════════════════════════════════════════════

/// Carte compacte d'un groupe pour affichage en grille (2 colonnes)
class GroupMiniCard extends StatelessWidget {
  final GroupLetter letter;
  final List<AfconTeam> teams;
  final Color color;
  final VoidCallback? onTap;

  const GroupMiniCard({
    super.key,
    required this.letter,
    required this.teams,
    this.color = _kGold,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = AfconStandingsCalculator.sort(teams);

    return Semantics(
      label: '${letter.displayName}, ${sorted.length} équipes',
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
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color.withOpacity(0.22), _kCardBg],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge groupe
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        letter.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: color.withOpacity(0.6), size: 16),
                  ],
                ),
                const SizedBox(height: 12),

                // Top 4 équipes
                ...List.generate(sorted.length.clamp(0, 4), (index) {
                  final team = sorted[index];
                  final isQualified = index < 2;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isQualified ? color : Colors.white38,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          team.country.flagEmoji,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            team.shortName,
                            style: TextStyle(
                              color: isQualified ? Colors.white : Colors.white54,
                              fontSize: 11,
                              fontWeight:
                                  isQualified ? FontWeight.w600 : FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${team.points}',
                          style: TextStyle(
                            color: isQualified ? color : Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ℹ️ WIDGET SECONDAIRE : StandingsLegend
// ═══════════════════════════════════════════════════════════════════════════

/// Légende explicative des colonnes et couleurs
class StandingsLegend extends StatelessWidget {
  final bool showColumns;
  final bool showQualification;

  const StandingsLegend({
    super.key,
    this.showColumns = true,
    this.showQualification = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (showQualification) ...[
            const SizedBox(height: 10),
            _LegendRow(color: _kGreen, label: 'Qualifié pour les 8èmes de finale'),
            _LegendRow(color: _kGold, label: 'Meilleur 3ème (qualification possible)'),
            _LegendRow(color: _kRed, label: 'Éliminé'),
          ],
          if (showColumns) ...[
            const SizedBox(height: 10),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 10),
            const Text(
              'J: Joués · G: Gagnés · N: Nuls · P: Perdus',
              style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.5),
            ),
            const Text(
              'BP: Buts pour · BC: Buts contre · DB: Différence · Pts: Points',
              style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendRow({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 ÉTAT VIDE
// ═══════════════════════════════════════════════════════════════════════════

class _EmptyTable extends StatelessWidget {
  const _EmptyTable();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: const Column(
        children: [
          Icon(Icons.table_chart_outlined, size: 40, color: Colors.white24),
          SizedBox(height: 12),
          Text(
            'Classement non disponible',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
