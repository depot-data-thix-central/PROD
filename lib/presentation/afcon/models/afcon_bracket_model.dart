// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_bracket_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏆 TABLEAU FINAL CAN 2027 — auto-construit, auto-rempli, auto-propagé
// ─ 4 colonnes : 8ᵉˢ (8) → Quarts (4) → Demies (2) → Finale (1) + 3ᵉ place
// ─ Slots vides comblés → l'arbre est TOUJOURS complet, même sans données
// ─ Propagation : vainqueur du feeder, perdant de demi, 1er/2e de groupe
//   (uniquement quand le résultat est mathématiquement acquis)
// ─ Feeders configurables (défaut = ordre chronologique, surcharge backend)
// ─ AfconQualificationSnapshot : top 2 + 4 meilleurs 3ᵉ (règle CAN 24 équipes)
// ─ Pur, défensif, testable — aucune dépendance UI, aucun codegen
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart'
    show AfconCountry, CompetitionStage, GroupLetter, MatchStatus;
import 'afcon_h2h_model.dart' show AfconTeamForm;
import 'afcon_match_model.dart' show AfconMatch;
import 'afcon_team_model.dart' show AfconTeam;

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 TOURS À ÉLIMINATION DIRECTE
// ═══════════════════════════════════════════════════════════════════════════

enum AfconKnockoutRound {
  roundOf16(CompetitionStage.roundOf16, '8ᵉˢ de finale', '8ᵉ', 8),
  quarterFinal(CompetitionStage.quarterFinal, 'Quarts de finale', 'Quart', 4),
  semiFinal(CompetitionStage.semiFinal, 'Demi-finales', 'Demi', 2),
  finalMatch(CompetitionStage.finalMatch, 'Finale', 'Finale', 1);

  const AfconKnockoutRound(
      this.stage, this.label, this.shortLabel, this.expectedMatches);

  final CompetitionStage stage;
  final String label;
  final String shortLabel;
  final int expectedMatches;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ ÉQUIPE D'UN SLOT : réelle, propagée (devinée) ou placeholder
// ═══════════════════════════════════════════════════════════════════════════

class AfconBracketTeam {
  const AfconBracketTeam._({
    required this.label,
    this.teamId,
    this.team,
    this.isPropagated = false,
  });

  const AfconBracketTeam.placeholder(String label) : this._(label: label);

  final String? teamId;
  final AfconTeam? team;
  final String label;

  /// true = déduit d'un résultat acquis (affiché en italique + badge).
  final bool isPropagated;

  bool get isReal => team != null;

  String get displayLabel => team?.shortName ?? label;
  String get flag => team?.country.flagEmoji ?? '🏳️';

  factory AfconBracketTeam.real(AfconTeam team) => AfconBracketTeam._(
      label: team.shortName, teamId: team.id, team: team);

  factory AfconBracketTeam.propagated(AfconTeam team) => AfconBracketTeam._(
      label: team.shortName, teamId: team.id, team: team, isPropagated: true);

  @override
  bool operator ==(Object other) =>
      other is AfconBracketTeam &&
      other.teamId == teamId &&
      other.label == label &&
      other.isPropagated == isPropagated;

  @override
  int get hashCode => Object.hash(teamId, label, isPropagated);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 NŒUD DU TABLEAU (match réel ou slot vide)
// ═══════════════════════════════════════════════════════════════════════════

class AfconBracketNode {
  const AfconBracketNode({
    required this.round,
    required this.index,
    required this.home,
    required this.away,
    required this.feeders,
    this.match,
  });

  final AfconKnockoutRound round;

  /// 0-based dans la colonne.
  final int index;
  final AfconMatch? match;
  final AfconBracketTeam home;
  final AfconBracketTeam away;

  /// Indices des matchs du tour précédent qui alimentent ce slot.
  final ({int? home, int? away}) feeders;

  String get id => '${round.stage.name}#$index';
  String get matchId => match?.id ?? '';
  bool get hasMatch => match != null;
  bool get isLive => match?.status.isLive ?? false;
  bool get isDecided => winnerId != null;

  String get title => '${round.shortLabel} ${index + 1}';

  bool involves(String teamId) =>
      home.teamId == teamId ||
      away.teamId == teamId ||
      match?.homeTeamId == teamId ||
      match?.awayTeamId == teamId;

  String? get winnerId {
    final m = match;
    if (m == null || !m.status.isCompleted) return null;
    return AfconBracket.matchWinner(m);
  }

  String? get loserId {
    final m = match;
    if (m == null || !m.status.isCompleted) return null;
    return AfconBracket.matchLoser(m);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 LE TABLEAU
// ═══════════════════════════════════════════════════════════════════════════

class AfconBracket {
  const AfconBracket({
    required this.columns,
    this.thirdPlace,
    this.thirdPlaceNode,
  });

  final Map<AfconKnockoutRound, List<AfconBracketNode>> columns;
  final AfconMatch? thirdPlace;
  final AfconBracketNode? thirdPlaceNode;

  List<AfconBracketNode> nodesOf(AfconKnockoutRound round) =>
      columns[round] ?? const [];

  AfconBracketNode? get finalNode =>
      nodesOf(AfconKnockoutRound.finalMatch).firstOrNull;

  AfconMatch? get finalMatch => finalNode?.match;

  bool get isComplete =>
      finalMatch != null && finalMatch!.status.isCompleted;

  AfconTeam? get champion =>
      isComplete ? _teamOfId(AfconBracket.matchWinner(finalMatch!)) : null;

  AfconTeam? get runnerUp =>
      isComplete ? _teamOfId(AfconBracket.matchLoser(finalMatch!)) : null;

  AfconTeam? _teamOfId(String? id) {
    if (id == null) return null;
    for (final node in allNodes) {
      if (node.home.teamId == id) return node.home.team;
      if (node.away.teamId == id) return node.away.team;
    }
    return null;
  }

  List<AfconBracketNode> get allNodes =>
      columns.values.expand((list) => list).toList();

  List<AfconMatch> get matches => allNodes
      .map((n) => n.match)
      .whereType<AfconMatch>()
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  int get totalSlots => allNodes.length;
  int get playedSlots =>
      allNodes.where((n) => n.match?.status.isCompleted ?? false).length;
  double get progress => totalSlots == 0 ? 0 : playedSlots / totalSlots;

  AfconBracketNode? nodeByMatchId(String matchId) =>
      allNodes.where((n) => n.match?.id == matchId).firstOrNull;

  /// Placeholders officiels des 8ᵉˢ (format CAN 24 équipes, 6 groupes).
  /// ⚠️ Ordre par défaut — surchargeable via [r16Placeholders].
  static const List<(String, String)> defaultR16Placeholders =
      <(String, String)>[
    ('1er Groupe A', '2e Groupe C'),
    ('1er Groupe B', '2e Groupe D'),
    ('1er Groupe C', '2e Groupe A'),
    ('1er Groupe D', '2e Groupe B'),
    ('1er Groupe E', '2e Groupe F'),
    ('1er Groupe F', '2e Groupe E'),
    ('Meilleur 3ᵉ (A/B/C)', 'Meilleur 3ᵉ (D/E/F)'),
    ('Meilleur 3ᵉ (A/B/C)', 'Meilleur 3ᵉ (D/E/F)'),
  ];

  /// Construit le tableau complet depuis les matchs + équipes.
  ///
  /// [feeders] : table de mapping `{stage#index → (homeFeeder, awayFeeder)}`.
  /// Défaut :配对 séquentiel (QF k ← R16 2k/2k+1, SF k ← QF 2k/2k+1…).
  factory AfconBracket.build({
    required Iterable<AfconMatch> allMatches,
    required Map<String, AfconTeam> teams,
    Map<String, ({int? home, int? away})>? feeders,
    List<(String, String)>? r16Placeholders,
  }) {
    final byStage = <CompetitionStage, List<AfconMatch>>{};
    for (final m in allMatches) {
      if (m.stage == CompetitionStage.groupStage) continue;
      byStage.putIfAbsent(m.stage, () => []).add(m);
    }
    for (final list in byStage.values) {
      list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    }

    final columns = <AfconKnockoutRound, List<AfconBracketNode>>{};
    final placeholders = r16Placeholders ?? defaultR16Placeholders;

    for (final round in AfconKnockoutRound.values) {
      final real = byStage[round.stage] ?? const <AfconMatch>[];
      final nodes = <AfconBracketNode>[];

      for (var i = 0; i < round.expectedMatches; i++) {
        final m = i < real.length ? real[i] : null;
        final prev = round.index == 0 ? null : AfconKnockoutRound.values[round.index - 1];

        final mapping = feeders?['${round.stage.name}#$i'] ??
            (prev == null
                ? (home: null, away: null)
                : (home: 2 * i, away: 2 * i + 1));

        final home = _resolveSide(
          match: m,
          isHome: true,
          round: round,
          index: i,
          teams: teams,
          columns: columns,
          feeders: mapping,
          placeholders: placeholders,
          allMatches: allMatches,
        );
        final away = _resolveSide(
          match: m,
          isHome: false,
          round: round,
          index: i,
          teams: teams,
          columns: columns,
          feeders: mapping,
          placeholders: placeholders,
          allMatches: allMatches,
        );

        nodes.add(AfconBracketNode(
          round: round,
          index: i,
          match: m,
          home: home,
          away: away,
          feeders: mapping,
        ));
      }
      columns[round] = nodes;
    }

    final third = (byStage[CompetitionStage.thirdPlace] ?? const <AfconMatch>[])
        .firstOrNull;

    return AfconBracket(
      columns: columns,
      thirdPlace: third,
      thirdPlaceNode: third == null
          ? null
          : AfconBracketNode(
              round: AfconKnockoutRound.finalMatch,
              index: 0,
              match: third,
              home: _resolveThirdSide(third, true, teams, columns),
              away: _resolveThirdSide(third, false, teams, columns),
              feeders: (home: 0, away: 1),
            ),
    );
  }

  // ─── Résolution d'un côté ───

  static AfconBracketTeam _resolveSide({
    required AfconMatch? match,
    required bool isHome,
    required AfconKnockoutRound round,
    required int index,
    required Map<String, AfconTeam> teams,
    required Map<AfconKnockoutRound, List<AfconBracketNode>> columns,
    required ({int? home, int? away}) feeders,
    required List<(String, String)> placeholders,
    required Iterable<AfconMatch> allMatches,
  }) {
    final id = match == null
        ? null
        : (isHome ? match.homeTeamId : match.awayTeamId);
    final real = _realTeam(id, teams);
    if (real != null) return AfconBracketTeam.real(real);

    // 1) Propagation depuis le feeder (vainqueur acquis).
    if (round != AfconKnockoutRound.roundOf16) {
      final feederIndex = isHome ? feeders.home : feeders.away;
      final prevRound = AfconKnockoutRound.values[round.index - 1];
      final feeder = (columns[prevRound] ?? const [])
          .where((n) => n.index == feederIndex)
          .firstOrNull;
      final winner = feeder?.winnerId;
      final winnerTeam = winner == null ? null : teams[winner];
      if (winnerTeam != null) return AfconBracketTeam.propagated(winnerTeam);
      return AfconBracketTeam.placeholder(
          'Vainqueur ${prevRound.shortLabel} ${(feederIndex ?? 0) + 1}');
    }

    // 2) 8ᵉˢ : qualifiés de groupe propagés si la poule est terminée.
    final ph = index < placeholders.length
        ? placeholders[index]
        : ('À définir', 'À définir');
    final label = isHome ? ph.$1 : ph.$2;
    final propagated = _groupQualifier(label, teams, allMatches);
    return propagated != null
        ? AfconBracketTeam.propagated(propagated)
        : AfconBracketTeam.placeholder(label);
  }

  static AfconBracketTeam _resolveThirdSide(
    AfconMatch match,
    bool isHome,
    Map<String, AfconTeam> teams,
    Map<AfconKnockoutRound, List<AfconBracketNode>> columns,
  ) {
    final id = isHome ? match.homeTeamId : match.awayTeamId;
    final real = _realTeam(id, teams);
    if (real != null) return AfconBracketTeam.real(real);

    final semis = columns[AfconKnockoutRound.semiFinal] ?? const [];
    final feeder = semis.where((n) => n.index == (isHome ? 0 : 1)).firstOrNull;
    final loser = feeder?.loserId;
    final loserTeam = loser == null ? null : teams[loser];
    return loserTeam != null
        ? AfconBracketTeam.propagated(loserTeam)
        : AfconBracketTeam.placeholder('Perdant Demi ${isHome ? 1 : 2}');
  }

  /// « 1er Groupe A » / « 2e Groupe B » → équipe si tous les matchs joués.
  static AfconTeam? _groupQualifier(
    String label,
    Map<String, AfconTeam> teams,
    Iterable<AfconMatch> allMatches,
  ) {
    final match = RegExp(r'(1er|2e)\s+Groupe\s+([A-H])').firstMatch(label);
    if (match == null) return null;
    final letter = GroupLetter.parse(match.group(2)!);
    if (letter == null) return null;

    final groupMatches = allMatches
        .where((m) =>
            m.stage == CompetitionStage.groupStage && m.groupLetter == letter)
        .toList();
    if (groupMatches.isEmpty ||
        groupMatches.any((m) => !m.status.isCompleted)) {
      return null;
    }

    final snapshot = AfconQualificationSnapshot.compute(allMatches, teams);
    final standings = snapshot.standings[letter] ?? const [];
    final rank = match.group(1) == '1er' ? 0 : 1;
    return standings.length > rank ? standings[rank].team : null;
  }

  static AfconTeam? _realTeam(String? id, Map<String, AfconTeam> teams) {
    if (id == null || isPlaceholderId(id)) return null;
    final team = teams[id];
    if (team == null || team.country == AfconCountry.unknown) return null;
    return team;
  }

  /// IDs sentinelles acceptés par le backend pour « équipe non connue ».
  static bool isPlaceholderId(String id) {
    final v = id.trim().toUpperCase();
    return v.isEmpty ||
        v == 'TBD' ||
        v == 'UNKNOWN' ||
        v == 'NULL' ||
        v == 'NONE' ||
        v == '-' ||
        v.startsWith('WINNER') ||
        v.startsWith('LOSERSF') ||
        v.startsWith('GROUP_');
  }

  // ─── Vainqueur / perdant (TAB inclus) ───

  static String? matchWinner(AfconMatch m) {
    if (!m.status.isCompleted) return null;
    final h = m.homeScore, a = m.awayScore;
    if (h == null || a == null) return null;
    if (h > a) return m.homeTeamId;
    if (a > h) return m.awayTeamId;
    final ph = m.homePenaltyScore, pa = m.awayPenaltyScore;
    if (ph != null && pa != null && ph != pa) {
      return ph > pa ? m.homeTeamId : m.awayTeamId;
    }
    return null;
  }

  static String? matchLoser(AfconMatch m) {
    final winner = matchWinner(m);
    if (winner == null) return null;
    return winner == m.homeTeamId ? m.awayTeamId : m.homeTeamId;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 QUALIFICATION : top 2 + 4 meilleurs 3ᵉ (réutilise AfconTeamForm)
// ═══════════════════════════════════════════════════════════════════════════

class AfconGroupStandingRow {
  const AfconGroupStandingRow({
    required this.team,
    required this.played,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
  });

  final AfconTeam team;
  final int played, wins, draws, losses, goalsFor, goalsAgainst, points;

  int get goalDiff => goalsFor - goalsAgainst;
}

class AfconQualificationSnapshot {
  const AfconQualificationSnapshot({
    required this.standings,
    required this.bestThirds,
  });

  final Map<GroupLetter, List<AfconGroupStandingRow>> standings;
  final List<AfconGroupStandingRow> bestThirds;

  Set<String> get qualifiedTeamIds => {
        for (final entry in standings.entries)
          ...entry.value.take(2).map((r) => r.team.id),
        ...bestThirds.map((r) => r.team.id),
      };

  bool isQualified(String teamId) => qualifiedTeamIds.contains(teamId);

  factory AfconQualificationSnapshot.compute(
    Iterable<AfconMatch> allMatches,
    Map<String, AfconTeam> teams,
  ) {
    final groupMatches = allMatches
        .where((m) => m.stage == CompetitionStage.groupStage)
        .toList();
    final letters = groupMatches
        .map((m) => m.groupLetter)
        .whereType<GroupLetter>()
        .toSet()
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    final standings = <GroupLetter, List<AfconGroupStandingRow>>{};
    final thirds = <AfconGroupStandingRow>[];

    for (final letter in letters) {
      final matches =
          groupMatches.where((m) => m.groupLetter == letter).toList();
      final teamIds = <String>{
        for (final m in matches) ...[m.homeTeamId, m.awayTeamId],
      }.where((id) => !AfconBracket.isPlaceholderId(id));

      final rows = <AfconGroupStandingRow>[];
      for (final id in teamIds) {
        final team = teams[id];
        if (team == null || team.country == AfconCountry.unknown) continue;
        final form = AfconTeamForm.fromMatches(id, matches, limit: 99);
        rows.add(AfconGroupStandingRow(
          team: team,
          played: form.entries.length,
          wins: form.wins,
          draws: form.draws,
          losses: form.losses,
          goalsFor: form.goalsFor,
          goalsAgainst: form.goalsAgainst,
          points: form.points,
        ));
      }

      rows.sort((a, b) {
        final p = b.points.compareTo(a.points);
        if (p != 0) return p;
        final gd = b.goalDiff.compareTo(a.goalDiff);
        if (gd != 0) return gd;
        final gf = b.goalsFor.compareTo(a.goalsFor);
        if (gf != 0) return gf;
        return a.team.name.compareTo(b.team.name);
      });

      standings[letter] = rows;
      if (rows.length > 2) thirds.add(rows[2]);
    }

    thirds.sort((a, b) {
      final p = b.points.compareTo(a.points);
      if (p != 0) return p;
      final gd = b.goalDiff.compareTo(a.goalDiff);
      if (gd != 0) return gd;
      return b.goalsFor.compareTo(a.goalsFor);
    });

    return AfconQualificationSnapshot(
      standings: standings,
      bestThirds: thirds.take(4).toList(),
    );
  }
}
