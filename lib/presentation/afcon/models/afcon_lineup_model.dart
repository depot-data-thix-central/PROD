// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_lineup_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 👕 COMPOSITIONS CAN 2027 — XI, banc, formation, capitaine, notes
// ─ Parsing défensif (tryFromJson / parseList) : jamais de crash
// ─ AfconFormation : parse + validation (10 joueurs de champ, lignes 1–5)
// ─ AfconPlayerMatchSummary : buts/passes/cartons/changes DÉRIVÉS des events
//   → aucune logique métier dans les vues (convention du dépôt)
// ─ Officiel ✅ vs probable 🔮 (LineupAvailability)
// ─ Aucun codegen ; clés JSON snake_case alignées sur le SQL final
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart' show MatchEventType, PlayerPosition;
import 'afcon_match_model.dart' show MatchEvent;

// ═══════════════════════════════════════════════════════════════════════════
// 📢 DISPONIBILITÉ
// ═══════════════════════════════════════════════════════════════════════════

enum LineupAvailability {
  unavailable('UNAVAILABLE', 'Non disponible'),
  predicted('PREDICTED', 'Composition probable'),
  official('OFFICIAL', 'Composition officielle');

  const LineupAvailability(this.code, this.label);
  final String code;
  final String label;

  static LineupAvailability parse(Object? raw) => values.firstWhere(
        (a) => a.code == raw,
        orElse: () => LineupAvailability.unavailable,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 📐 FORMATION (4-3-3, 4-2-3-1, 3-5-2… → lignes défense → attaque)
// ═══════════════════════════════════════════════════════════════════════════

class AfconFormation {
  const AfconFormation._(this.lines);

  /// Lignes de champ, défense → attaque. Toujours 10 joueurs au total.
  final List<int> lines;

  static const AfconFormation fallback = AfconFormation._([4, 4, 2]);

  int get defenders => lines.first;
  int get forwards => lines.last;
  int get midfielders =>
      lines.fold(0, (a, b) => a + b) - defenders - forwards;

  String get label => lines.join('-');

  String get describe =>
      '$defenders défenseurs, $midfielders milieux, $forwards attaquants';

  /// Parse tolérant : '4-3-3', '4–3–3', espaces ; sinon fallback 4-4-2.
  static AfconFormation parse(Object? raw) {
    if (raw is! String) return fallback;
    final parts = raw
        .replaceAll('–', '-')
        .replaceAll(' ', '')
        .split('-')
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    if (parts.length < 2 || parts.length > 5) return fallback;
    if (parts.any((n) => n < 1 || n > 5)) return fallback;
    if (parts.fold(0, (a, b) => a + b) != 10) return fallback;
    return AfconFormation._(parts);
  }

  @override
  bool operator ==(Object other) =>
      other is AfconFormation && other.label == label;

  @override
  int get hashCode => label.hashCode;

  @override
  String toString() => label;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧑‍🦱 JOUEUR DE COMPOSITION
// ═══════════════════════════════════════════════════════════════════════════

class AfconLineupPlayer {
  const AfconLineupPlayer({
    required this.playerId,
    required this.name,
    required this.position,
    this.shirtNumber,
    this.isCaptain = false,
    this.photoUrl,
    this.rating,
  });

  final String playerId;
  final String name;
  final PlayerPosition position;
  final int? shirtNumber;
  final bool isCaptain;
  final String? photoUrl;

  /// Note du match (0–10), si fournie par le backend.
  final double? rating;

  /// Nom court pour le terrain (dernier mot, sinon nom complet).
  String get shortName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.last;
  }

  String get positionLabel {
    switch (position) {
      case PlayerPosition.goalkeeper:
        return 'Gardien';
      case PlayerPosition.defender:
        return 'Défenseur';
      case PlayerPosition.midfielder:
        return 'Milieu';
      case PlayerPosition.forward:
        return 'Attaquant';
    }
  }

  AfconLineupPlayer copyWith({
    String? name,
    PlayerPosition? position,
    int? shirtNumber,
    bool? isCaptain,
    String? photoUrl,
    double? rating,
  }) =>
      AfconLineupPlayer(
        playerId: playerId,
        name: name ?? this.name,
        position: position ?? this.position,
        shirtNumber: shirtNumber ?? this.shirtNumber,
        isCaptain: isCaptain ?? this.isCaptain,
        photoUrl: photoUrl ?? this.photoUrl,
        rating: rating ?? this.rating,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'player_id': playerId,
        'name': name,
        'position': position.name,
        'shirt_number': shirtNumber,
        'is_captain': isCaptain,
        'photo_url': photoUrl,
        'rating': rating,
      };

  static AfconLineupPlayer? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['player_id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    final number = json['shirt_number'];
    final rating = json['rating'];
    return AfconLineupPlayer(
      playerId: id,
      name: name,
      position: _parsePosition(json['position']),
      shirtNumber: number is int ? number.clamp(1, 99) : null,
      isCaptain: json['is_captain'] is bool ? json['is_captain'] as bool : false,
      photoUrl: json['photo_url'] is String ? json['photo_url'] as String : null,
      rating: rating is num
          ? double.parse(rating.toDouble().clamp(0, 10).toStringAsFixed(1))
          : null,
    );
  }

  /// Accepte le nom d'enum ET les codes courts ('GK', 'DF', 'MF', 'FW').
  static PlayerPosition _parsePosition(Object? raw) {
    const codes = <String, PlayerPosition>{
      'GK': PlayerPosition.goalkeeper,
      'G': PlayerPosition.goalkeeper,
      'DF': PlayerPosition.defender,
      'D': PlayerPosition.defender,
      'MF': PlayerPosition.midfielder,
      'M': PlayerPosition.midfielder,
      'FW': PlayerPosition.forward,
      'F': PlayerPosition.forward,
    };
    if (raw is String) {
      final byCode = codes[raw.toUpperCase()];
      if (byCode != null) return byCode;
      return PlayerPosition.values.firstWhere(
        (p) => p.name == raw,
        orElse: () => PlayerPosition.midfielder,
      );
    }
    return PlayerPosition.midfielder;
  }

  /// Parsing de liste : un élément invalide n'invalide jamais le lot.
  static List<AfconLineupPlayer> parseList(Object? raw) {
    if (raw is! List) return const [];
    final out = <AfconLineupPlayer>[];
    for (final item in raw) {
      final p = tryFromJson(item);
      if (p != null) out.add(p);
    }
    return out;
  }

  @override
  bool operator ==(Object other) =>
      other is AfconLineupPlayer &&
      other.playerId == playerId &&
      other.name == name &&
      other.position == position &&
      other.shirtNumber == shirtNumber &&
      other.isCaptain == isCaptain &&
      other.rating == rating;

  @override
  int get hashCode =>
      Object.hash(playerId, name, position, shirtNumber, isCaptain, rating);
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 RÉSUMÉ D'ÉVÉNEMENTS D'UN JOUEUR (dérivé, pur, testable)
// ═══════════════════════════════════════════════════════════════════════════

class AfconPlayerMatchSummary {
  const AfconPlayerMatchSummary({
    this.goals = 0,
    this.ownGoals = 0,
    this.assists = 0,
    this.yellowCards = 0,
    this.sentOff = false,
    this.penaltiesMissed = 0,
    this.subInMinute,
    this.subOutMinute,
    this.injured = false,
  });

  final int goals;
  final int ownGoals;
  final int assists;
  final int yellowCards;
  final bool sentOff;
  final int penaltiesMissed;
  final int? subInMinute;
  final int? subOutMinute;
  final bool injured;

  bool get hasEvents =>
      goals > 0 ||
      ownGoals > 0 ||
      assists > 0 ||
      yellowCards > 0 ||
      sentOff ||
      penaltiesMissed > 0 ||
      subInMinute != null ||
      subOutMinute != null ||
      injured;

  bool get cameOn => subInMinute != null;
  bool get wasSubbedOff => subOutMinute != null;

  factory AfconPlayerMatchSummary.fromEvents(
      String playerId, List<MatchEvent> events) {
    var goals = 0, own = 0, assists = 0, yellows = 0, missed = 0;
    var sentOff = false, injured = false;
    int? subIn, subOut;

    for (final e in events) {
      if (e.assistedById == playerId &&
          (e.type == MatchEventType.goal ||
              e.type == MatchEventType.penaltyGoal)) {
        assists++;
      }
      if (e.playerId != playerId) {
        // Le joueur sortant peut être référencé via replacedById.
        if (e.type == MatchEventType.substitutionIn &&
            e.replacedById == playerId) {
          subOut ??= e.minute;
        }
        continue;
      }
      switch (e.type) {
        case MatchEventType.goal:
        case MatchEventType.penaltyGoal:
          goals++;
        case MatchEventType.ownGoal:
          own++;
        case MatchEventType.penaltyMissed:
          missed++;
        case MatchEventType.yellowCard:
          yellows++;
        case MatchEventType.secondYellow:
          yellows++;
          sentOff = true;
        case MatchEventType.redCard:
          sentOff = true;
        case MatchEventType.substitutionIn:
          subIn ??= e.minute;
        case MatchEventType.substitutionOut:
          subOut ??= e.minute;
        case MatchEventType.injury:
          injured = true;
        default:
          break;
      }
    }

    return AfconPlayerMatchSummary(
      goals: goals,
      ownGoals: own,
      assists: assists,
      yellowCards: yellows,
      sentOff: sentOff,
      penaltiesMissed: missed,
      subInMinute: subIn,
      subOutMinute: subOut,
      injured: injured,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👕 COMPOSITION D'UNE ÉQUIPE
// ═══════════════════════════════════════════════════════════════════════════

class AfconLineup {
  const AfconLineup({
    required this.teamId,
    required this.formation,
    required this.startingXI,
    this.substitutes = const [],
    this.coachName,
    this.availability = LineupAvailability.official,
    this.updatedAt,
  });

  final String teamId;
  final AfconFormation formation;
  final List<AfconLineupPlayer> startingXI;
  final List<AfconLineupPlayer> substitutes;
  final String? coachName;
  final LineupAvailability availability;
  final DateTime? updatedAt;

  List<AfconLineupPlayer> get allPlayers => [...startingXI, ...substitutes];

  AfconLineupPlayer? get captain =>
      startingXI.where((p) => p.isCaptain).firstOrNull;

  AfconLineupPlayer? playerById(String id) =>
      allPlayers.where((p) => p.playerId == id).firstOrNull;

  List<AfconLineupPlayer> byPosition(PlayerPosition position) =>
      startingXI.where((p) => p.position == position).toList();

  /// XI valide : 11 titulaires dont exactement 1 gardien.
  bool get isValid =>
      startingXI.length == 11 &&
      byPosition(PlayerPosition.goalkeeper).length == 1;

  bool get isOfficial => availability == LineupAvailability.official;

  AfconLineup copyWith({
    AfconFormation? formation,
    List<AfconLineupPlayer>? startingXI,
    List<AfconLineupPlayer>? substitutes,
    String? coachName,
    LineupAvailability? availability,
    DateTime? updatedAt,
  }) =>
      AfconLineup(
        teamId: teamId,
        formation: formation ?? this.formation,
        startingXI: startingXI ?? this.startingXI,
        substitutes: substitutes ?? this.substitutes,
        coachName: coachName ?? this.coachName,
        availability: availability ?? this.availability,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'team_id': teamId,
        'formation': formation.label,
        'coach_name': coachName,
        'availability': availability.code,
        'updated_at': updatedAt?.toUtc().toIso8601String(),
        'starting_xi': startingXI.map((p) => p.toJson()).toList(),
        'substitutes': substitutes.map((p) => p.toJson()).toList(),
      };

  static AfconLineup? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final teamId = json['team_id'];
    if (teamId is! String || teamId.isEmpty) return null;
    final xi = AfconLineupPlayer.parseList(json['starting_xi']);
    if (xi.isEmpty) return null;
    return AfconLineup(
      teamId: teamId,
      formation: AfconFormation.parse(json['formation']),
      startingXI: xi,
      substitutes: AfconLineupPlayer.parseList(json['substitutes']),
      coachName:
          json['coach_name'] is String ? json['coach_name'] as String : null,
      availability: LineupAvailability.parse(json['availability']),
      updatedAt: DateTime.tryParse('${json['updated_at']}')?.toUtc(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AfconLineup &&
      other.teamId == teamId &&
      other.formation == formation &&
      other.availability == availability &&
      other.coachName == coachName &&
      other.startingXI.length == startingXI.length &&
      other.substitutes.length == substitutes.length;

  @override
  int get hashCode => Object.hash(teamId, formation, availability,
      coachName, startingXI.length, substitutes.length);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏟️ COMPOSITIONS DES DEUX ÉQUIPES (payload /matches/{id}/lineups)
// ═══════════════════════════════════════════════════════════════════════════

class AfconMatchLineups {
  const AfconMatchLineups({
    required this.matchId,
    this.home,
    this.away,
    this.announcedAt,
  });

  final String matchId;
  final AfconLineup? home;
  final AfconLineup? away;
  final DateTime? announcedAt;

  bool get isComplete => home != null && away != null;
  bool get hasAny => home != null || away != null;

  LineupAvailability get availability {
    if (home == null && away == null) return LineupAvailability.unavailable;
    if ((home?.isOfficial ?? false) && (away?.isOfficial ?? false)) {
      return LineupAvailability.official;
    }
    return LineupAvailability.predicted;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'match_id': matchId,
        'home': home?.toJson(),
        'away': away?.toJson(),
        'announced_at': announcedAt?.toUtc().toIso8601String(),
      };

  static AfconMatchLineups? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final matchId = json['match_id'];
    if (matchId is! String || matchId.isEmpty) return null;
    return AfconMatchLineups(
      matchId: matchId,
      home: AfconLineup.tryFromJson(json['home']),
      away: AfconLineup.tryFromJson(json['away']),
      announcedAt: DateTime.tryParse('${json['announced_at']}')?.toUtc(),
    );
  }
}
