// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_team_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ SÉLECTION NATIONALE — Léopards, Atlas Lions, Harambee Stars…
// ─ Immuable, copyWith sentinel, == / hashCode structurels
// ─ fromJson tolérant : aucun crash sur payload partiel
// ─ Champs texte sanitizés, URLs de médias validées
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart';
import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

class AfconTeam {
  final String id;
  final String name;
  final String shortName;
  final AfconCountry country;
  final String flagUrl;
  final String logoUrl;
  final String? coachName;
  final String? captainName;
  final int? worldRanking;
  final int groupPosition;
  final int points;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final List<String> playerIds;
  final DateTime? lastUpdated;

  const AfconTeam({
    required this.id,
    required this.name,
    required this.shortName,
    required this.country,
    this.flagUrl = '',
    this.logoUrl = '',
    this.coachName,
    this.captainName,
    this.worldRanking,
    this.groupPosition = 0,
    this.points = 0,
    this.played = 0,
    this.won = 0,
    this.drawn = 0,
    this.lost = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
    this.playerIds = const [],
    this.lastUpdated,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconTeam.fromJson(Map<String, dynamic> json) {
    final name = AfconSanitizer.sanitizeLine(
      afconString(json['name'] ?? json['teamName']),
      maxLength: 80,
    );
    final short = AfconSanitizer.sanitizeLine(
      afconString(json['shortName'] ?? json['code'] ?? name),
      maxLength: 24,
    );

    return AfconTeam(
      id: afconString(json['id'] ?? json['teamId']),
      name: name.isEmpty ? 'Sélection' : name,
      shortName: short.isEmpty ? (name.isEmpty ? '—' : name) : short,
      country: AfconCountry.parse(json['country'] ?? json['countryCode']),
      flagUrl: AfconSanitizer.sanitizeMediaUrl(
            afconStringOrNull(json['flagUrl'] ?? json['flag']),
          ) ??
          '',
      logoUrl: AfconSanitizer.sanitizeMediaUrl(
            afconStringOrNull(json['logoUrl'] ?? json['logo']),
          ) ??
          '',
      coachName: AfconSanitizer.sanitizeLine(
        afconString(json['coachName'] ?? json['coach']),
        maxLength: 80,
      ).nullIfEmpty,
      captainName: AfconSanitizer.sanitizeLine(
        afconString(json['captainName'] ?? json['captain']),
        maxLength: 80,
      ).nullIfEmpty,
      worldRanking: afconIntOrNull(json['worldRanking'] ?? json['fifaRanking']),
      groupPosition: afconInt(json['groupPosition'] ?? json['position']),
      points: afconInt(json['points']),
      played: afconInt(json['played'] ?? json['matchesPlayed']),
      won: afconInt(json['won'] ?? json['wins']),
      drawn: afconInt(json['drawn'] ?? json['draws']),
      lost: afconInt(json['lost'] ?? json['losses']),
      goalsFor: afconInt(json['goalsFor'] ?? json['gf']),
      goalsAgainst: afconInt(json['goalsAgainst'] ?? json['ga']),
      playerIds: afconStringList(json['playerIds'] ?? json['players']),
      lastUpdated: afconDateOrNull(json['lastUpdated'] ?? json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'country': country.toJson(),
        'flagUrl': flagUrl,
        'logoUrl': logoUrl,
        'coachName': coachName,
        'captainName': captainName,
        'worldRanking': worldRanking,
        'groupPosition': groupPosition,
        'points': points,
        'played': played,
        'won': won,
        'drawn': drawn,
        'lost': lost,
        'goalsFor': goalsFor,
        'goalsAgainst': goalsAgainst,
        'playerIds': playerIds,
        'lastUpdated': afconDateToJson(lastUpdated),
      };

  // ═════════════════════════════════════════════════════════════════════
  // 📊 INDICATEURS DÉRIVÉS
  // ═════════════════════════════════════════════════════════════════════

  int get goalDifference => goalsFor - goalsAgainst;

  bool get isHost => country.isHost;

  /// Top 2 de poule, ou 3ᵉ avec un total suffisant pour être repêché.
  bool get isQualified {
    if (groupPosition <= 0) return false;
    if (groupPosition <= 2) return true;
    return groupPosition == 3 && points >= 4;
  }

  bool get hasPlayed => played > 0;

  /// Bilan synthétique (V / N / D) plafonné à 5 rencontres.
  String get formIndicator {
    if (played == 0) return '—';
    final buffer = StringBuffer();
    var w = won, d = drawn, l = lost;
    while (buffer.length < 5 && (w + d + l) > 0) {
      if (w > 0) {
        buffer.write('V');
        w--;
      } else if (d > 0) {
        buffer.write('N');
        d--;
      } else {
        buffer.write('D');
        l--;
      }
    }
    return buffer.isEmpty ? '—' : buffer.toString();
  }

  /// Moyenne de buts marqués par match (0 si aucun match).
  double get goalsPerMatch => played == 0 ? 0 : goalsFor / played;

  /// Pourcentage de victoires, borné 0–100.
  int get winRate => played == 0 ? 0 : ((won / played) * 100).round();

  /// Cohérence du bilan : utile pour détecter un payload API incohérent.
  bool get isStatsConsistent => won + drawn + lost == played;

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconTeam copyWith({
    String? id,
    String? name,
    String? shortName,
    AfconCountry? country,
    String? flagUrl,
    String? logoUrl,
    Object? coachName = kAfconUnset,
    Object? captainName = kAfconUnset,
    Object? worldRanking = kAfconUnset,
    int? groupPosition,
    int? points,
    int? played,
    int? won,
    int? drawn,
    int? lost,
    int? goalsFor,
    int? goalsAgainst,
    List<String>? playerIds,
    Object? lastUpdated = kAfconUnset,
  }) =>
      AfconTeam(
        id: id ?? this.id,
        name: name ?? this.name,
        shortName: shortName ?? this.shortName,
        country: country ?? this.country,
        flagUrl: flagUrl ?? this.flagUrl,
        logoUrl: logoUrl ?? this.logoUrl,
        coachName: afconResolve<String>(coachName, this.coachName),
        captainName: afconResolve<String>(captainName, this.captainName),
        worldRanking: afconResolve<int>(worldRanking, this.worldRanking),
        groupPosition: groupPosition ?? this.groupPosition,
        points: points ?? this.points,
        played: played ?? this.played,
        won: won ?? this.won,
        drawn: drawn ?? this.drawn,
        lost: lost ?? this.lost,
        goalsFor: goalsFor ?? this.goalsFor,
        goalsAgainst: goalsAgainst ?? this.goalsAgainst,
        playerIds: playerIds ?? this.playerIds,
        lastUpdated: afconResolve<DateTime>(lastUpdated, this.lastUpdated),
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconTeam &&
          other.id == id &&
          other.name == name &&
          other.shortName == shortName &&
          other.country == country &&
          other.flagUrl == flagUrl &&
          other.logoUrl == logoUrl &&
          other.coachName == coachName &&
          other.captainName == captainName &&
          other.worldRanking == worldRanking &&
          other.groupPosition == groupPosition &&
          other.points == points &&
          other.played == played &&
          other.won == won &&
          other.drawn == drawn &&
          other.lost == lost &&
          other.goalsFor == goalsFor &&
          other.goalsAgainst == goalsAgainst &&
          afconListEquals(other.playerIds, playerIds) &&
          other.lastUpdated == lastUpdated;

  @override
  int get hashCode => Object.hashAll([
        id, name, shortName, country, flagUrl, logoUrl,
        coachName, captainName, worldRanking, groupPosition,
        points, played, won, drawn, lost, goalsFor, goalsAgainst,
        afconListHash(playerIds), lastUpdated,
      ]);

  @override
  String toString() =>
      'AfconTeam($id, $shortName, ${country.code}, pts=$points, pos=$groupPosition)';
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => trim().isEmpty ? null : this;
}
