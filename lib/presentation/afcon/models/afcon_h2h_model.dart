// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_h2h_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🤝 CONFRONTATIONS / FORME / JOUEURS CLÉS — 100 % dérivé des données locales
// ─ AfconH2H : bilan V/N/D, buts, BTTS, 5 dernières confrontations
// ─ AfconTeamForm : 5 derniers matchs, points, séries, clean sheets
// ─ AfconTeamLeaders : buteurs / passeurs par équipe (depuis les événements)
// ─ AfconPreMatchBrief : insights d'avant-match générés (pur, testable)
// ─ Défensif : scores null ignorés, déduplication, tri stable
// ─ Aucune logique dans les vues (convention du dépôt), aucun codegen
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart' show CompetitionStage, MatchEventType;
import 'afcon_match_model.dart' show AfconMatch, MatchEvent;

// ═══════════════════════════════════════════════════════════════════════════
// 🏁 RÉSULTAT (perspective d'une équipe) — libellés FR : V / N / D
// ═══════════════════════════════════════════════════════════════════════════

enum AfconFormOutcome {
  win('V', 'Victoire'),
  draw('N', 'Nul'),
  loss('D', 'Défaite');

  const AfconFormOutcome(this.label, this.fullLabel);
  final String label;
  final String fullLabel;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🤝 UNE CONFRONTATION
// ═══════════════════════════════════════════════════════════════════════════

class AfconH2HMeeting {
  const AfconH2HMeeting({
    required this.matchId,
    required this.date,
    required this.homeTeamId,
    required this.awayTeamId,
    required this.homeScore,
    required this.awayScore,
    required this.stage,
  });

  final String matchId;
  final DateTime date;
  final String homeTeamId;
  final String awayTeamId;
  final int homeScore;
  final int awayScore;
  final CompetitionStage stage;

  String? get winnerTeamId {
    if (homeScore > awayScore) return homeTeamId;
    if (awayScore > homeScore) return awayTeamId;
    return null;
  }

  bool get isDraw => homeScore == awayScore;
  bool get bothTeamsScored => homeScore > 0 && awayScore > 0;

  int goalsFor(String teamId) =>
      teamId == homeTeamId ? homeScore : awayScore;
  int goalsAgainst(String teamId) =>
      teamId == homeTeamId ? awayScore : homeScore;

  AfconFormOutcome resultFor(String teamId) {
    if (isDraw) return AfconFormOutcome.draw;
    return winnerTeamId == teamId
        ? AfconFormOutcome.win
        : AfconFormOutcome.loss;
  }

  static AfconH2HMeeting? fromMatch(AfconMatch m) {
    if (!m.status.isCompleted) return null;
    final h = m.homeScore, a = m.awayScore;
    if (h == null || a == null) return null;
    return AfconH2HMeeting(
      matchId: m.id,
      date: m.scheduledAt,
      homeTeamId: m.homeTeamId,
      awayTeamId: m.awayTeamId,
      homeScore: h,
      awayScore: a,
      stage: m.stage,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'match_id': matchId,
        'date': date.toUtc().toIso8601String(),
        'home_team_id': homeTeamId,
        'away_team_id': awayTeamId,
        'home_score': homeScore,
        'away_score': awayScore,
        'stage': stage.name,
      };

  @override
  bool operator ==(Object other) =>
      other is AfconH2HMeeting && other.matchId == matchId;
  @override
  int get hashCode => matchId.hashCode;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🤝 BILAN DES CONFRONTATIONS (teamA = domicile du match courant)
// ═══════════════════════════════════════════════════════════════════════════

class AfconH2H {
  const AfconH2H({
    required this.teamAId,
    required this.teamBId,
    required this.meetings,
  });

  final String teamAId;
  final String teamBId;

  /// Plus récente → plus ancienne.
  final List<AfconH2HMeeting> meetings;

  int get total => meetings.length;
  int get draws => meetings.where((m) => m.isDraw).length;
  int get winsA =>
      meetings.where((m) => m.resultFor(teamAId) == AfconFormOutcome.win).length;
  int get winsB =>
      meetings.where((m) => m.resultFor(teamBId) == AfconFormOutcome.win).length;

  int get goalsA =>
      meetings.fold(0, (sum, m) => sum + m.goalsFor(teamAId));
  int get goalsB =>
      meetings.fold(0, (sum, m) => sum + m.goalsFor(teamBId));

  int get bothTeamsScoredCount =>
      meetings.where((m) => m.bothTeamsScored).length;

  List<AfconH2HMeeting> get lastFive => meetings.take(5).toList();

  /// Équipe dominante au bilan (null si égalité parfaite).
  String? get edgeTeamId {
    if (winsA > winsB) return teamAId;
    if (winsB > winsA) return teamBId;
    return null;
  }

  factory AfconH2H.fromMatches(
      String teamAId, String teamBId, Iterable<AfconMatch> all) {
    final seen = <String>{};
    final meetings = <AfconH2HMeeting>[];
    for (final m in all) {
      final involves = (m.homeTeamId == teamAId && m.awayTeamId == teamBId) ||
          (m.homeTeamId == teamBId && m.awayTeamId == teamAId);
      if (!involves || !seen.add(m.id)) continue;
      final meeting = AfconH2HMeeting.fromMatch(m);
      if (meeting != null) meetings.add(meeting);
    }
    meetings.sort((a, b) => b.date.compareTo(a.date));
    return AfconH2H(teamAId: teamAId, teamBId: teamBId, meetings: meetings);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📈 FORME D'UNE ÉQUIPE (5 derniers matchs, tous adversaires)
// ═══════════════════════════════════════════════════════════════════════════

class AfconFormEntry {
  const AfconFormEntry({
    required this.matchId,
    required this.date,
    required this.opponentId,
    required this.isHome,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.outcome,
  });

  final String matchId;
  final DateTime date;
  final String opponentId;
  final bool isHome;
  final int goalsFor;
  final int goalsAgainst;
  final AfconFormOutcome outcome;

  bool get cleanSheet => goalsAgainst == 0;
  bool get failedToScore => goalsFor == 0;
}

class AfconTeamForm {
  const AfconTeamForm({required this.teamId, required this.entries});

  final String teamId;

  /// Plus récent → plus ancien.
  final List<AfconFormEntry> entries;

  /// Affichage gauche → droite : ancien → récent (convention V-N-D).
  List<AfconFormEntry> get displayEntries => entries.reversed.toList();

  int get wins =>
      entries.where((e) => e.outcome == AfconFormOutcome.win).length;
  int get draws =>
      entries.where((e) => e.outcome == AfconFormOutcome.draw).length;
  int get losses =>
      entries.where((e) => e.outcome == AfconFormOutcome.loss).length;

  int get goalsFor => entries.fold(0, (s, e) => s + e.goalsFor);
  int get goalsAgainst => entries.fold(0, (s, e) => s + e.goalsAgainst);
  int get points => wins * 3 + draws;
  int get cleanSheets => entries.where((e) => e.cleanSheet).length;

  String get formLabel => displayEntries.map((e) => e.outcome.label).join();

  /// Série en cours (depuis le match le plus récent).
  ({AfconFormOutcome outcome, int length}) get currentStreak {
    if (entries.isEmpty) {
      return (outcome: AfconFormOutcome.draw, length: 0);
    }
    final first = entries.first.outcome;
    var n = 0;
    for (final e in entries) {
      if (e.outcome != first) break;
      n++;
    }
    return (outcome: first, length: n);
  }

  int get unbeatenRun {
    var n = 0;
    for (final e in entries) {
      if (e.outcome == AfconFormOutcome.loss) break;
      n++;
    }
    return n;
  }

  factory AfconTeamForm.fromMatches(String teamId, Iterable<AfconMatch> all,
      {int limit = 5}) {
    final finished = all.where((m) {
      if (!m.status.isCompleted) return false;
      if (m.homeScore == null || m.awayScore == null) return false;
      return m.homeTeamId == teamId || m.awayTeamId == teamId;
    }).toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    final entries = <AfconFormEntry>[];
    for (final m in finished.take(limit)) {
      final isHome = m.homeTeamId == teamId;
      final gf = isHome ? m.homeScore! : m.awayScore!;
      final ga = isHome ? m.awayScore! : m.homeScore!;
      entries.add(AfconFormEntry(
        matchId: m.id,
        date: m.scheduledAt,
        opponentId: isHome ? m.awayTeamId : m.homeTeamId,
        isHome: isHome,
        goalsFor: gf,
        goalsAgainst: ga,
        outcome: gf > ga
            ? AfconFormOutcome.win
            : gf == ga
                ? AfconFormOutcome.draw
                : AfconFormOutcome.loss,
      ));
    }
    return AfconTeamForm(teamId: teamId, entries: entries);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⭐ JOUEURS CLÉS PAR ÉQUIPE (buteurs / passeurs, depuis les événements)
// ═══════════════════════════════════════════════════════════════════════════

class AfconPlayerTally {
  const AfconPlayerTally({
    required this.playerId,
    required this.teamId,
    this.playerName,
    this.goals = 0,
    this.assists = 0,
  });

  final String playerId;
  final String teamId;
  final String? playerName;
  final int goals;
  final int assists;
}

class AfconTeamLeaders {
  const AfconTeamLeaders({
    required this.teamId,
    required this.scorers,
    required this.assisters,
  });

  final String teamId;
  final List<AfconPlayerTally> scorers;
  final List<AfconPlayerTally> assisters;

  AfconPlayerTally? get topScorer => scorers.firstOrNull;

  factory AfconTeamLeaders.fromEvents(
    String teamId,
    Iterable<AfconMatch> matches,
    Map<String, List<MatchEvent>> eventsByMatchId,
  ) {
    final goals = <String, AfconPlayerTally>{};
    final assists = <String, AfconPlayerTally>{};

    for (final m in matches) {
      if (!m.status.isCompleted) continue;
      if (m.homeTeamId != teamId && m.awayTeamId != teamId) continue;
      for (final e in eventsByMatchId[m.id] ?? const <MatchEvent>[]) {
        final eventTeam = e.playerTeamId ??
            (e.isHomeTeam ? m.homeTeamId : m.awayTeamId);

        if (e.type == MatchEventType.goal ||
            e.type == MatchEventType.penaltyGoal) {
          if (eventTeam == teamId && e.playerId != null) {
            final prev = goals[e.playerId];
            goals[e.playerId!] = AfconPlayerTally(
              playerId: e.playerId!,
              teamId: teamId,
              playerName: e.playerName ?? prev?.playerName,
              goals: (prev?.goals ?? 0) + 1,
            );
          }
          if (e.assistedById != null && eventTeam == teamId) {
            final prev = assists[e.assistedById];
            assists[e.assistedById!] = AfconPlayerTally(
              playerId: e.assistedById!,
              teamId: teamId,
              assists: (prev?.assists ?? 0) + 1,
            );
          }
        }
      }
    }

    List<AfconPlayerTally> top(Map<String, AfconPlayerTally> map, int by) {
      final list = map.values.toList()
        ..sort((a, b) => (by == 0 ? b.goals : b.assists)
            .compareTo(by == 0 ? a.goals : a.assists));
      return list.take(3).toList();
    }

    return AfconTeamLeaders(
      teamId: teamId,
      scorers: top(goals, 0),
      assisters: top(assists, 1),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧠 BRIEF D'AVANT-MATCH + INSIGHTS (pur → testable unitairement)
// ═══════════════════════════════════════════════════════════════════════════

class AfconPreMatchBrief {
  const AfconPreMatchBrief({
    required this.h2h,
    required this.homeForm,
    required this.awayForm,
    required this.homeLeaders,
    required this.awayLeaders,
  });

  final AfconH2H h2h;
  final AfconTeamForm homeForm;
  final AfconTeamForm awayForm;
  final AfconTeamLeaders homeLeaders;
  final AfconTeamLeaders awayLeaders;

  factory AfconPreMatchBrief.compute(
    AfconMatch match,
    Iterable<AfconMatch> all,
    Map<String, List<MatchEvent>> eventsByMatchId,
  ) =>
      AfconPreMatchBrief(
        h2h: AfconH2H.fromMatches(match.homeTeamId, match.awayTeamId, all),
        homeForm: AfconTeamForm.fromMatches(match.homeTeamId, all),
        awayForm: AfconTeamForm.fromMatches(match.awayTeamId, all),
        homeLeaders: AfconTeamLeaders.fromEvents(
            match.homeTeamId, all, eventsByMatchId),
        awayLeaders: AfconTeamLeaders.fromEvents(
            match.awayTeamId, all, eventsByMatchId),
      );

  /// Insights FR (max 5), affichés en chips dans l'onglet Résumé.
  List<String> insights(String homeName, String awayName) {
    final out = <String>[];

    if (h2h.total == 0) {
      out.add('Première confrontation officielle entre $homeName et $awayName.');
    } else {
      out.add('Sur ${h2h.total} confrontation${h2h.total > 1 ? 's' : ''} : '
          '$homeName ${h2h.winsA} V · ${h2h.draws} N · ${h2h.winsB} V $awayName.');
      if (h2h.bothTeamsScoredCount > 0) {
        out.add('Les deux équipes ont marqué lors de '
            '${h2h.bothTeamsScoredCount} des ${h2h.total} '
            'dernière${h2h.total > 1 ? 's' : ''} confrontation${h2h.total > 1 ? 's' : ''}.');
      }
    }

    for (final side in [
      (form: homeForm, name: homeName),
      (form: awayForm, name: awayName),
    ]) {
      if (side.form.unbeatenRun >= 3) {
        out.add('${side.name} est invaincu lors de ses '
            '${side.form.unbeatenRun} derniers matchs.');
      }
      final streak = side.form.currentStreak;
      if (streak.outcome == AfconFormOutcome.win && streak.length >= 3) {
        out.add('${side.name} reste sur ${streak.length} victoires consécutives.');
      }
    }

    final scorer = homeLeaders.topScorer?.goals ?? 0 >=
            (awayLeaders.topScorer?.goals ?? 0)
        ? homeLeaders.topScorer
        : awayLeaders.topScorer;
    if (scorer != null && scorer.goals >= 2 && scorer.playerName != null) {
      out.add('${scorer.playerName} est en forme : '
          '${scorer.goals} buts sur le tournoi.');
    }

    return out.take(5).toList();
  }
}
