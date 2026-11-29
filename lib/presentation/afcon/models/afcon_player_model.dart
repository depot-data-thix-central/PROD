// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_player_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 👤 JOUEUR — effectif, statistiques et score Fantasy
// ─ performanceScore pondéré par poste (barème CAF Fantasy)
// ─ Noms sécurisés : aucun crash si prénom / nom absent
// ─ Photo validée (https) : pas d'appel réseau sur URL invalide
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart';
import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

class AfconPlayer {
  final String id;
  final String firstName;
  final String lastName;
  final int jerseyNumber;
  final PlayerPosition position;
  final String teamId;
  final String? photoUrl;
  final int goals;
  final int assists;
  final int yellowCards;
  final int redCards;
  final int? age;
  final String? club;
  final bool isCaptain;
  final bool isStarPlayer;

  const AfconPlayer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.jerseyNumber,
    required this.position,
    required this.teamId,
    this.photoUrl,
    this.goals = 0,
    this.assists = 0,
    this.yellowCards = 0,
    this.redCards = 0,
    this.age,
    this.club,
    this.isCaptain = false,
    this.isStarPlayer = false,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconPlayer.fromJson(Map<String, dynamic> json) {
    final rawFull = afconString(json['fullName'] ?? json['name']);
    final parts = rawFull.trim().split(RegExp(r'\s+'));

    final first = AfconSanitizer.sanitizeLine(
      afconString(json['firstName']).isNotEmpty
          ? afconString(json['firstName'])
          : (parts.isNotEmpty ? parts.first : ''),
      maxLength: 60,
    );
    final last = AfconSanitizer.sanitizeLine(
      afconString(json['lastName']).isNotEmpty
          ? afconString(json['lastName'])
          : (parts.length > 1 ? parts.sublist(1).join(' ') : ''),
      maxLength: 60,
    );

    return AfconPlayer(
      id: afconString(json['id'] ?? json['playerId']),
      firstName: first,
      lastName: last,
      jerseyNumber: afconInt(json['jerseyNumber'] ?? json['number']),
      position: PlayerPosition.parse(json['position']),
      teamId: afconString(json['teamId'] ?? json['team']),
      photoUrl: AfconSanitizer.sanitizeMediaUrl(
        afconStringOrNull(json['photoUrl'] ?? json['photo']),
      ),
      goals: afconInt(json['goals']),
      assists: afconInt(json['assists']),
      yellowCards: afconInt(json['yellowCards']),
      redCards: afconInt(json['redCards']),
      age: afconIntOrNull(json['age']),
      club: AfconSanitizer.sanitizeLine(
        afconString(json['club']),
        maxLength: 80,
      ).nullIfEmpty,
      isCaptain: afconBool(json['isCaptain'] ?? json['captain']),
      isStarPlayer: afconBool(json['isStarPlayer'] ?? json['star']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'jerseyNumber': jerseyNumber,
        'position': position.toJson(),
        'teamId': teamId,
        'photoUrl': photoUrl,
        'goals': goals,
        'assists': assists,
        'yellowCards': yellowCards,
        'redCards': redCards,
        'age': age,
        'club': club,
        'isCaptain': isCaptain,
        'isStarPlayer': isStarPlayer,
      };

  // ═════════════════════════════════════════════════════════════════════
  // 🪪 IDENTITÉ
  // ═════════════════════════════════════════════════════════════════════

  String get fullName {
    final f = firstName.trim();
    final l = lastName.trim();
    if (f.isEmpty && l.isEmpty) return 'Joueur';
    if (f.isEmpty) return l;
    if (l.isEmpty) return f;
    return '$f $l';
  }

  String get shortName {
    final f = firstName.trim();
    final l = lastName.trim();
    if (l.isEmpty) return f.isEmpty ? 'Joueur' : f;
    if (f.isEmpty) return l;
    return '${f.substring(0, 1)}. $l';
  }

  String get initials {
    final f = firstName.trim();
    final l = lastName.trim();
    if (f.isEmpty && l.isEmpty) return '?';
    if (f.isEmpty) return l.substring(0, 1).toUpperCase();
    if (l.isEmpty) return f.substring(0, 1).toUpperCase();
    return (f.substring(0, 1) + l.substring(0, 1)).toUpperCase();
  }

  bool get hasPhoto => (photoUrl ?? '').isNotEmpty;

  // ═════════════════════════════════════════════════════════════════════
  // 🎮 SCORE FANTASY (pondéré par poste)
  // ═════════════════════════════════════════════════════════════════════

  int get performanceScore {
    int score;
    switch (position) {
      case PlayerPosition.goalkeeper:
        score = (goals * -2) + (assists * 2);
        break;
      case PlayerPosition.defender:
        score = (goals * 4) + (assists * 3);
        break;
      case PlayerPosition.midfielder:
        score = (goals * 5) + (assists * 3);
        break;
      case PlayerPosition.forward:
        score = (goals * 6) + (assists * 3);
        break;
    }
    score -= yellowCards + (redCards * 3);
    return score;
  }

  /// Total de cartons pondéré (rouge = 3 jaunes) pour le fair-play.
  int get disciplinePenalty => yellowCards + (redCards * 3);

  bool get isSuspended => redCards > 0 || yellowCards >= 3;

  int get goalContributions => goals + assists;

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconPlayer copyWith({
    String? id,
    String? firstName,
    String? lastName,
    int? jerseyNumber,
    PlayerPosition? position,
    String? teamId,
    Object? photoUrl = kAfconUnset,
    int? goals,
    int? assists,
    int? yellowCards,
    int? redCards,
    Object? age = kAfconUnset,
    Object? club = kAfconUnset,
    bool? isCaptain,
    bool? isStarPlayer,
  }) =>
      AfconPlayer(
        id: id ?? this.id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        jerseyNumber: jerseyNumber ?? this.jerseyNumber,
        position: position ?? this.position,
        teamId: teamId ?? this.teamId,
        photoUrl: afconResolve<String>(photoUrl, this.photoUrl),
        goals: goals ?? this.goals,
        assists: assists ?? this.assists,
        yellowCards: yellowCards ?? this.yellowCards,
        redCards: redCards ?? this.redCards,
        age: afconResolve<int>(age, this.age),
        club: afconResolve<String>(club, this.club),
        isCaptain: isCaptain ?? this.isCaptain,
        isStarPlayer: isStarPlayer ?? this.isStarPlayer,
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconPlayer &&
          other.id == id &&
          other.firstName == firstName &&
          other.lastName == lastName &&
          other.jerseyNumber == jerseyNumber &&
          other.position == position &&
          other.teamId == teamId &&
          other.photoUrl == photoUrl &&
          other.goals == goals &&
          other.assists == assists &&
          other.yellowCards == yellowCards &&
          other.redCards == redCards &&
          other.age == age &&
          other.club == club &&
          other.isCaptain == isCaptain &&
          other.isStarPlayer == isStarPlayer;

  @override
  int get hashCode => Object.hashAll([
        id, firstName, lastName, jerseyNumber, position, teamId, photoUrl,
        goals, assists, yellowCards, redCards, age, club,
        isCaptain, isStarPlayer,
      ]);

  @override
  String toString() =>
      'AfconPlayer($id, $fullName, #$jerseyNumber, ${position.code}, $teamId)';
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => trim().isEmpty ? null : this;
}
