// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_group_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏆 GROUPE — 8 poules de 3 équipes (format CAN 2027)
// ─ Contient les identifiants d'équipes et de matchs (références, pas de copies)
// ─ Le tri officiel CAF reste dans AfconStandingsCalculator (widget layer)
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart';
import 'afcon_json.dart';
import 'afcon_team_model.dart';

class AfconGroup {
  final GroupLetter letter;
  final List<String> teamIds;
  final List<String> matchIds;
  final DateTime? lastUpdated;

  const AfconGroup({
    required this.letter,
    this.teamIds = const [],
    this.matchIds = const [],
    this.lastUpdated,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconGroup.fromJson(Map<String, dynamic> json) {
    final rawTeams = json['teamIds'] ?? json['teams'];
    final ids = <String>[];
    if (rawTeams is List) {
      for (final entry in rawTeams) {
        if (entry is Map) {
          final id = afconString(entry['id'] ?? entry['teamId']);
          if (id.isNotEmpty) ids.add(id);
        } else {
          final id = afconString(entry).trim();
          if (id.isNotEmpty) ids.add(id);
        }
      }
    }

    return AfconGroup(
      letter: GroupLetter.parse(json['letter'] ?? json['group'] ?? json['name']) ??
          GroupLetter.a,
      teamIds: List.unmodifiable(ids),
      matchIds: afconStringList(json['matchIds'] ?? json['matches']),
      lastUpdated: afconDateOrNull(json['lastUpdated'] ?? json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'letter': letter.toJson(),
        'teamIds': teamIds,
        'matchIds': matchIds,
        'lastUpdated': afconDateToJson(lastUpdated),
      };

  // ═════════════════════════════════════════════════════════════════════
  // 📊 INDICATEURS
  // ═════════════════════════════════════════════════════════════════════

  String get displayName => letter.displayName;

  int get teamCount => teamIds.length;

  bool get isComplete => teamIds.length == 3;

  bool containsTeam(String teamId) => teamIds.contains(teamId);

  bool containsMatch(String matchId) => matchIds.contains(matchId);

  /// Résout les équipes du groupe depuis un index (ordre du payload conservé).
  List<AfconTeam> resolveTeams(Map<String, AfconTeam> teamsById) =>
      List.unmodifiable(
        teamIds.map((id) => teamsById[id]).whereType<AfconTeam>(),
      );

  /// Total de points cumulés — indicateur de densité offensive de la poule.
  int totalPoints(Map<String, AfconTeam> teamsById) => resolveTeams(teamsById)
      .fold<int>(0, (sum, team) => sum + team.points);

  /// Vrai si toutes les équipes ont joué le même nombre de matchs.
  bool isEvenlyPlayed(Map<String, AfconTeam> teamsById) {
    final teams = resolveTeams(teamsById);
    if (teams.isEmpty) return false;
    final reference = teams.first.played;
    return teams.every((t) => t.played == reference);
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconGroup copyWith({
    GroupLetter? letter,
    List<String>? teamIds,
    List<String>? matchIds,
    Object? lastUpdated = kAfconUnset,
  }) =>
      AfconGroup(
        letter: letter ?? this.letter,
        teamIds: teamIds ?? this.teamIds,
        matchIds: matchIds ?? this.matchIds,
        lastUpdated: afconResolve<DateTime>(lastUpdated, this.lastUpdated),
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconGroup &&
          other.letter == letter &&
          afconListEquals(other.teamIds, teamIds) &&
          afconListEquals(other.matchIds, matchIds) &&
          other.lastUpdated == lastUpdated;

  @override
  int get hashCode => Object.hashAll([
        letter,
        afconListHash(teamIds),
        afconListHash(matchIds),
        lastUpdated,
      ]);

  @override
  String toString() =>
      'AfconGroup(${letter.code}, ${teamIds.length} équipes, ${matchIds.length} matchs)';
}
