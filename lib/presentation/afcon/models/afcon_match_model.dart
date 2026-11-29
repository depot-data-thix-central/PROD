// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_match_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// ⚽ MATCH + ÉVÉNEMENTS + STATISTIQUES
// ─ Chronomètre, temps additionnel, prolongations, tirs au but
// ─ displayScore / timeIndicator prêts pour l'UI (aucune logique dans les vues)
// ─ MatchEvent.parseList : ignore les événements de type inconnu (jamais de crash)
// ─ Statistiques bornées (possession 0–100, compteurs ≥ 0)
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_enums.dart';
import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 📋 ÉVÉNEMENT DE MATCH
// ═══════════════════════════════════════════════════════════════════════════

class MatchEvent {
  final String id;
  final MatchEventType type;
  final int minute;
  final int? addedTime;
  final String? playerId;
  final String? playerName;
  final String? playerTeamId;
  final String? assistedById;
  final String? replacedById;
  final bool isHomeTeam;
  final String? varDecision;
  final bool isConfirmed;

  const MatchEvent({
    required this.id,
    required this.type,
    required this.minute,
    this.addedTime,
    this.playerId,
    this.playerName,
    this.playerTeamId,
    this.assistedById,
    this.replacedById,
    this.isHomeTeam = false,
    this.varDecision,
    this.isConfirmed = false,
  });

  factory MatchEvent.fromJson(Map<String, dynamic> json) {
    final type = MatchEventType.parse(json['type'] ?? json['eventType']);
    if (type == null) {
      throw FormatException(
        'Type d\'événement inconnu : ${json['type'] ?? json['eventType']}',
      );
    }
    return MatchEvent(
      id: afconString(json['id'] ?? json['eventId']),
      type: type,
      minute: afconInt(json['minute']).clamp(0, 130),
      addedTime: afconIntOrNull(json['addedTime'] ?? json['extraMinute']),
      playerId: afconStringOrNull(json['playerId']),
      playerName: AfconSanitizer.sanitizeLine(
        afconString(json['playerName']),
        maxLength: 80,
      ).nullIfEmpty,
      playerTeamId: afconStringOrNull(json['playerTeamId'] ?? json['teamId']),
      assistedById: afconStringOrNull(json['assistedById'] ?? json['assistId']),
      replacedById: afconStringOrNull(json['replacedById'] ?? json['playerOutId']),
      isHomeTeam: afconBool(json['isHomeTeam'] ?? json['home']),
      varDecision: AfconSanitizer.sanitizeLine(
        afconString(json['varDecision']),
        maxLength: 120,
      ).nullIfEmpty,
      isConfirmed: afconBool(json['isConfirmed'], fallback: true),
    );
  }

  /// `null` si le payload est invalide — l'appelant filtre simplement.
  static MatchEvent? tryFromJson(Map<String, dynamic> json) {
    try {
      return MatchEvent.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  /// Parse une collection en écartant silencieusement les entrées invalides.
  static List<MatchEvent> parseList(Object? raw) {
    final items = afconMapList(raw);
    final result = <MatchEvent>[];
    for (final item in items) {
      final event = tryFromJson(item);
      if (event != null) result.add(event);
    }
    result.sort((a, b) {
      final byMinute = a.minute.compareTo(b.minute);
      if (byMinute != 0) return byMinute;
      return (a.addedTime ?? 0).compareTo(b.addedTime ?? 0);
    });
    return List.unmodifiable(result);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.toJson(),
        'minute': minute,
        'addedTime': addedTime,
        'playerId': playerId,
        'playerName': playerName,
        'playerTeamId': playerTeamId,
        'assistedById': assistedById,
        'replacedById': replacedById,
        'isHomeTeam': isHomeTeam,
        'varDecision': varDecision,
        'isConfirmed': isConfirmed,
      };

  /// « 45+2' »
  String get minuteLabel =>
      addedTime != null && addedTime! > 0 ? '$minute+$addedTime\'' : '$minute\'';

  /// « 45+2' ⚽ C. Bakambu »
  String get displayText {
    final icon = switch (type) {
      MatchEventType.goal => '⚽',
      MatchEventType.penaltyGoal => '⚽ (pen.)',
      MatchEventType.ownGoal => '⚽ CSC',
      MatchEventType.yellowCard => '🟨',
      MatchEventType.redCard => '🟥',
      MatchEventType.secondYellow => '🟨🟥',
      MatchEventType.substitutionIn => '🟩',
      MatchEventType.substitutionOut => '🟥',
      MatchEventType.penaltyMissed => '❌ (pen.)',
      MatchEventType.varCheck => '📺 VAR',
      MatchEventType.varDecision => '📺 Décision VAR',
      MatchEventType.injury => '🩺',
    };
    final name = playerName ?? '';
    return '$minuteLabel $icon $name'.trim();
  }

  /// Ordre chronologique absolu (minute + temps additionnel).
  int get absoluteMinute => minute * 100 + (addedTime ?? 0);

  MatchEvent copyWith({
    String? id,
    MatchEventType? type,
    int? minute,
    Object? addedTime = kAfconUnset,
    Object? playerId = kAfconUnset,
    Object? playerName = kAfconUnset,
    Object? playerTeamId = kAfconUnset,
    Object? assistedById = kAfconUnset,
    Object? replacedById = kAfconUnset,
    bool? isHomeTeam,
    Object? varDecision = kAfconUnset,
    bool? isConfirmed,
  }) =>
      MatchEvent(
        id: id ?? this.id,
        type: type ?? this.type,
        minute: minute ?? this.minute,
        addedTime: afconResolve<int>(addedTime, this.addedTime),
        playerId: afconResolve<String>(playerId, this.playerId),
        playerName: afconResolve<String>(playerName, this.playerName),
        playerTeamId: afconResolve<String>(playerTeamId, this.playerTeamId),
        assistedById: afconResolve<String>(assistedById, this.assistedById),
        replacedById: afconResolve<String>(replacedById, this.replacedById),
        isHomeTeam: isHomeTeam ?? this.isHomeTeam,
        varDecision: afconResolve<String>(varDecision, this.varDecision),
        isConfirmed: isConfirmed ?? this.isConfirmed,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MatchEvent &&
          other.id == id &&
          other.type == type &&
          other.minute == minute &&
          other.addedTime == addedTime &&
          other.playerId == playerId &&
          other.playerName == playerName &&
          other.playerTeamId == playerTeamId &&
          other.assistedById == assistedById &&
          other.replacedById == replacedById &&
          other.isHomeTeam == isHomeTeam &&
          other.varDecision == varDecision &&
          other.isConfirmed == isConfirmed;

  @override
  int get hashCode => Object.hashAll([
        id, type, minute, addedTime, playerId, playerName, playerTeamId,
        assistedById, replacedById, isHomeTeam, varDecision, isConfirmed,
      ]);

  @override
  String toString() => 'MatchEvent($id, ${type.code}, $minuteLabel)';
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 STATISTIQUES DE MATCH
// ═══════════════════════════════════════════════════════════════════════════

class MatchStatistics {
  final int homePossession;
  final int awayPossession;
  final int homeShots;
  final int awayShots;
  final int homeShotsOnTarget;
  final int awayShotsOnTarget;
  final int homeCorners;
  final int awayCorners;
  final int homeFouls;
  final int awayFouls;
  final int homeOffsides;
  final int awayOffsides;
  final int homeYellowCards;
  final int awayYellowCards;
  final int homeRedCards;
  final int awayRedCards;
  final double? homeExpectedGoals;
  final double? awayExpectedGoals;

  const MatchStatistics({
    this.homePossession = 50,
    this.awayPossession = 50,
    this.homeShots = 0,
    this.awayShots = 0,
    this.homeShotsOnTarget = 0,
    this.awayShotsOnTarget = 0,
    this.homeCorners = 0,
    this.awayCorners = 0,
    this.homeFouls = 0,
    this.awayFouls = 0,
    this.homeOffsides = 0,
    this.awayOffsides = 0,
    this.homeYellowCards = 0,
    this.awayYellowCards = 0,
    this.homeRedCards = 0,
    this.awayRedCards = 0,
    this.homeExpectedGoals,
    this.awayExpectedGoals,
  });

  factory MatchStatistics.fromJson(Map<String, dynamic> json) {
    final home = afconMap(json['home']);
    final away = afconMap(json['away']);

    int pick(String key, String flatHome, String flatAway, bool isHome) {
      final scoped = isHome ? home : away;
      return afconInt(
        scoped[key] ?? json[isHome ? flatHome : flatAway],
      ).clamp(0, 999);
    }

    var hp = afconInt(json['homePossession'] ?? home['possession'], fallback: 50)
        .clamp(0, 100);
    var ap = afconInt(json['awayPossession'] ?? away['possession'], fallback: 50)
        .clamp(0, 100);
    // Normalisation : la somme doit valoir 100.
    final total = hp + ap;
    if (total != 100 && total > 0) {
      hp = ((hp / total) * 100).round();
      ap = 100 - hp;
    }

    return MatchStatistics(
      homePossession: hp,
      awayPossession: ap,
      homeShots: pick('shots', 'homeShots', 'awayShots', true),
      awayShots: pick('shots', 'homeShots', 'awayShots', false),
      homeShotsOnTarget:
          pick('shotsOnTarget', 'homeShotsOnTarget', 'awayShotsOnTarget', true),
      awayShotsOnTarget:
          pick('shotsOnTarget', 'homeShotsOnTarget', 'awayShotsOnTarget', false),
      homeCorners: pick('corners', 'homeCorners', 'awayCorners', true),
      awayCorners: pick('corners', 'homeCorners', 'awayCorners', false),
      homeFouls: pick('fouls', 'homeFouls', 'awayFouls', true),
      awayFouls: pick('fouls', 'homeFouls', 'awayFouls', false),
      homeOffsides: pick('offsides', 'homeOffsides', 'awayOffsides', true),
      awayOffsides: pick('offsides', 'homeOffsides', 'awayOffsides', false),
      homeYellowCards:
          pick('yellowCards', 'homeYellowCards', 'awayYellowCards', true),
      awayYellowCards:
          pick('yellowCards', 'homeYellowCards', 'awayYellowCards', false),
      homeRedCards: pick('redCards', 'homeRedCards', 'awayRedCards', true),
      awayRedCards: pick('redCards', 'homeRedCards', 'awayRedCards', false),
      homeExpectedGoals: afconDoubleOrNull(
        json['homeExpectedGoals'] ?? home['xg'],
      ),
      awayExpectedGoals: afconDoubleOrNull(
        json['awayExpectedGoals'] ?? away['xg'],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'homePossession': homePossession,
        'awayPossession': awayPossession,
        'homeShots': homeShots,
        'awayShots': awayShots,
        'homeShotsOnTarget': homeShotsOnTarget,
        'awayShotsOnTarget': awayShotsOnTarget,
        'homeCorners': homeCorners,
        'awayCorners': awayCorners,
        'homeFouls': homeFouls,
        'awayFouls': awayFouls,
        'homeOffsides': homeOffsides,
        'awayOffsides': awayOffsides,
        'homeYellowCards': homeYellowCards,
        'awayYellowCards': awayYellowCards,
        'homeRedCards': homeRedCards,
        'awayRedCards': awayRedCards,
        'homeExpectedGoals': homeExpectedGoals,
        'awayExpectedGoals': awayExpectedGoals,
      };

  bool get isHomeDominant => homeShotsOnTarget > awayShotsOnTarget;

  bool get hasExpectedGoals =>
      homeExpectedGoals != null && awayExpectedGoals != null;

  /// Part normalisée domicile (0.0 → 1.0) pour une statistique donnée.
  double homeShare(int home, int away) {
    final total = home + away;
    return total == 0 ? 0.5 : home / total;
  }

  double get shotsShare => homeShare(homeShots, awayShots);
  double get cornersShare => homeShare(homeCorners, awayCorners);

  MatchStatistics copyWith({
    int? homePossession,
    int? awayPossession,
    int? homeShots,
    int? awayShots,
    int? homeShotsOnTarget,
    int? awayShotsOnTarget,
    int? homeCorners,
    int? awayCorners,
    int? homeFouls,
    int? awayFouls,
    int? homeOffsides,
    int? awayOffsides,
    int? homeYellowCards,
    int? awayYellowCards,
    int? homeRedCards,
    int? awayRedCards,
    Object? homeExpectedGoals = kAfconUnset,
    Object? awayExpectedGoals = kAfconUnset,
  }) =>
      MatchStatistics(
        homePossession: homePossession ?? this.homePossession,
        awayPossession: awayPossession ?? this.awayPossession,
        homeShots: homeShots ?? this.homeShots,
        awayShots: awayShots ?? this.awayShots,
        homeShotsOnTarget: homeShotsOnTarget ?? this.homeShotsOnTarget,
        awayShotsOnTarget: awayShotsOnTarget ?? this.awayShotsOnTarget,
        homeCorners: homeCorners ?? this.homeCorners,
        awayCorners: awayCorners ?? this.awayCorners,
        homeFouls: homeFouls ?? this.homeFouls,
        awayFouls: awayFouls ?? this.awayFouls,
        homeOffsides: homeOffsides ?? this.homeOffsides,
        awayOffsides: awayOffsides ?? this.awayOffsides,
        homeYellowCards: homeYellowCards ?? this.homeYellowCards,
        awayYellowCards: awayYellowCards ?? this.awayYellowCards,
        homeRedCards: homeRedCards ?? this.homeRedCards,
        awayRedCards: awayRedCards ?? this.awayRedCards,
        homeExpectedGoals:
            afconResolve<double>(homeExpectedGoals, this.homeExpectedGoals),
        awayExpectedGoals:
            afconResolve<double>(awayExpectedGoals, this.awayExpectedGoals),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MatchStatistics &&
          other.homePossession == homePossession &&
          other.awayPossession == awayPossession &&
          other.homeShots == homeShots &&
          other.awayShots == awayShots &&
          other.homeShotsOnTarget == homeShotsOnTarget &&
          other.awayShotsOnTarget == awayShotsOnTarget &&
          other.homeCorners == homeCorners &&
          other.awayCorners == awayCorners &&
          other.homeFouls == homeFouls &&
          other.awayFouls == awayFouls &&
          other.homeOffsides == homeOffsides &&
          other.awayOffsides == awayOffsides &&
          other.homeYellowCards == homeYellowCards &&
          other.awayYellowCards == awayYellowCards &&
          other.homeRedCards == homeRedCards &&
          other.awayRedCards == awayRedCards &&
          other.homeExpectedGoals == homeExpectedGoals &&
          other.awayExpectedGoals == awayExpectedGoals;

  @override
  int get hashCode => Object.hashAll([
        homePossession, awayPossession, homeShots, awayShots,
        homeShotsOnTarget, awayShotsOnTarget, homeCorners, awayCorners,
        homeFouls, awayFouls, homeOffsides, awayOffsides,
        homeYellowCards, awayYellowCards, homeRedCards, awayRedCards,
        homeExpectedGoals, awayExpectedGoals,
      ]);

  @override
  String toString() =>
      'MatchStatistics(pos=$homePossession/$awayPossession, '
      'tirs=$homeShots/$awayShots)';
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚽ MATCH
// ═══════════════════════════════════════════════════════════════════════════

class AfconMatch {
  final String id;
  final String homeTeamId;
  final String awayTeamId;
  final DateTime scheduledAt;
  final String stadiumId;
  final CompetitionStage stage;
  final GroupLetter? groupLetter;
  final MatchStatus status;
  final int? homeScore;
  final int? awayScore;
  final int? homePenaltyScore;
  final int? awayPenaltyScore;
  final int? currentMinute;
  final int? addedTime;
  final String? refereeName;
  final String? assistantReferee1;
  final String? assistantReferee2;
  final String? varReferee;
  final String? broadcastChannel;
  final String? streamUrl;
  final List<String> eventIds;
  final MatchStatistics? statistics;
  final int predictionCount;
  final int viewersCount;
  final bool isFeatured;
  final DateTime? lastUpdated;

  const AfconMatch({
    required this.id,
    required this.homeTeamId,
    required this.awayTeamId,
    required this.scheduledAt,
    required this.stadiumId,
    required this.stage,
    this.groupLetter,
    this.status = MatchStatus.upcoming,
    this.homeScore,
    this.awayScore,
    this.homePenaltyScore,
    this.awayPenaltyScore,
    this.currentMinute,
    this.addedTime,
    this.refereeName,
    this.assistantReferee1,
    this.assistantReferee2,
    this.varReferee,
    this.broadcastChannel,
    this.streamUrl,
    this.eventIds = const [],
    this.statistics,
    this.predictionCount = 0,
    this.viewersCount = 0,
    this.isFeatured = false,
    this.lastUpdated,
  });

  // ═════════════════════════════════════════════════════════════════════
  // 📥 SÉRIALISATION
  // ═════════════════════════════════════════════════════════════════════

  factory AfconMatch.fromJson(Map<String, dynamic> json) {
    final score = afconMap(json['score']);
    final penalties = afconMap(json['penalties'] ?? score['penalties']);
    final officials = afconMap(json['officials'] ?? json['referees']);

    return AfconMatch(
      id: afconString(json['id'] ?? json['matchId']),
      homeTeamId: afconString(json['homeTeamId'] ?? afconMap(json['homeTeam'])['id']),
      awayTeamId: afconString(json['awayTeamId'] ?? afconMap(json['awayTeam'])['id']),
      scheduledAt: afconDate(
        json['scheduledAt'] ?? json['kickoff'] ?? json['date'],
      ),
      stadiumId: afconString(json['stadiumId'] ?? afconMap(json['stadium'])['id']),
      stage: CompetitionStage.parse(json['stage'] ?? json['round']),
      groupLetter: GroupLetter.parse(json['groupLetter'] ?? json['group']),
      status: MatchStatus.parse(json['status']),
      homeScore: afconIntOrNull(json['homeScore'] ?? score['home']),
      awayScore: afconIntOrNull(json['awayScore'] ?? score['away']),
      homePenaltyScore:
          afconIntOrNull(json['homePenaltyScore'] ?? penalties['home']),
      awayPenaltyScore:
          afconIntOrNull(json['awayPenaltyScore'] ?? penalties['away']),
      currentMinute: afconIntOrNull(json['currentMinute'] ?? json['minute']),
      addedTime: afconIntOrNull(json['addedTime']),
      refereeName: AfconSanitizer.sanitizeLine(
        afconString(json['refereeName'] ?? officials['main']),
        maxLength: 80,
      ).nullIfEmpty,
      assistantReferee1: AfconSanitizer.sanitizeLine(
        afconString(json['assistantReferee1'] ?? officials['assistant1']),
        maxLength: 80,
      ).nullIfEmpty,
      assistantReferee2: AfconSanitizer.sanitizeLine(
        afconString(json['assistantReferee2'] ?? officials['assistant2']),
        maxLength: 80,
      ).nullIfEmpty,
      varReferee: AfconSanitizer.sanitizeLine(
        afconString(json['varReferee'] ?? officials['var']),
        maxLength: 80,
      ).nullIfEmpty,
      broadcastChannel: AfconSanitizer.sanitizeLine(
        afconString(json['broadcastChannel'] ?? json['channel']),
        maxLength: 80,
      ).nullIfEmpty,
      streamUrl: AfconSanitizer.sanitizeMediaUrl(
        afconStringOrNull(json['streamUrl']),
      ),
      eventIds: afconStringList(json['eventIds']),
      statistics: json['statistics'] == null
          ? null
          : MatchStatistics.fromJson(afconMap(json['statistics'])),
      predictionCount: afconInt(json['predictionCount']).clamp(0, 1 << 31),
      viewersCount: afconInt(json['viewersCount']).clamp(0, 1 << 31),
      isFeatured: afconBool(json['isFeatured'] ?? json['featured']),
      lastUpdated: afconDateOrNull(json['lastUpdated'] ?? json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'homeTeamId': homeTeamId,
        'awayTeamId': awayTeamId,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        'stadiumId': stadiumId,
        'stage': stage.toJson(),
        'groupLetter': groupLetter?.toJson(),
        'status': status.toJson(),
        'homeScore': homeScore,
        'awayScore': awayScore,
        'homePenaltyScore': homePenaltyScore,
        'awayPenaltyScore': awayPenaltyScore,
        'currentMinute': currentMinute,
        'addedTime': addedTime,
        'refereeName': refereeName,
        'assistantReferee1': assistantReferee1,
        'assistantReferee2': assistantReferee2,
        'varReferee': varReferee,
        'broadcastChannel': broadcastChannel,
        'streamUrl': streamUrl,
        'eventIds': eventIds,
        'statistics': statistics?.toJson(),
        'predictionCount': predictionCount,
        'viewersCount': viewersCount,
        'isFeatured': isFeatured,
        'lastUpdated': afconDateToJson(lastUpdated),
      };

  // ═════════════════════════════════════════════════════════════════════
  // ⏱️ TEMPS
  // ═════════════════════════════════════════════════════════════════════

  Duration? get timeUntilKickoff {
    if (status != MatchStatus.upcoming) return null;
    final diff = scheduledAt.difference(DateTime.now());
    return diff.isNegative ? null : diff;
  }

  bool get hasStarted =>
      status.isLive || status.isCompleted || status == MatchStatus.abandoned;

  /// Les prédictions ne sont acceptées qu'avant le coup d'envoi réel.
  bool get isPredictionOpen =>
      status == MatchStatus.upcoming &&
      scheduledAt.isAfter(DateTime.now()) &&
      !status.isDisrupted;

  /// « En direct 65' » / « J+2 » / « H-3 » / « 12 min » / « Imminent »
  String get timeIndicator {
    if (status.isLive) return 'En direct ${currentMinute ?? 0}\'';
    if (status.isCompleted) return 'Terminé';
    if (status.isDisrupted) return status.label;

    final diff = scheduledAt.difference(DateTime.now());
    if (diff.isNegative) return 'Imminent';
    if (diff.inDays > 0) return 'J+${diff.inDays}';
    if (diff.inHours > 0) return 'H-${diff.inHours}';
    if (diff.inMinutes > 0) return '${diff.inMinutes} min';
    return 'Imminent';
  }

  /// Chronomètre affiché : « 90+4' ».
  String get liveClockLabel {
    final m = currentMinute ?? 0;
    final a = addedTime ?? 0;
    return a > 0 ? '$m+$a\'' : '$m\'';
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔢 SCORE
  // ═════════════════════════════════════════════════════════════════════

  bool get hasScore => homeScore != null && awayScore != null;

  bool get hasPenaltyShootout =>
      homePenaltyScore != null && awayPenaltyScore != null;

  /// « 2 - 1 » ou « 1 - 1 (4-3 TAB) » ou « vs » si non joué.
  String get displayScore {
    if (status == MatchStatus.upcoming || !hasScore) return 'vs';
    final base = '${homeScore ?? 0} - ${awayScore ?? 0}';
    if (hasPenaltyShootout) {
      return '$base ($homePenaltyScore-$awayPenaltyScore TAB)';
    }
    return base;
  }

  /// Identifiant du vainqueur, `null` en cas de nul ou de match non terminé.
  String? get winnerTeamId {
    if (!status.isCompleted || !hasScore) return null;
    if (homeScore! > awayScore!) return homeTeamId;
    if (awayScore! > homeScore!) return awayTeamId;
    if (hasPenaltyShootout) {
      if (homePenaltyScore! > awayPenaltyScore!) return homeTeamId;
      if (awayPenaltyScore! > homePenaltyScore!) return awayTeamId;
    }
    return null;
  }

  bool get isDraw =>
      status.isCompleted &&
      hasScore &&
      homeScore == awayScore &&
      !hasPenaltyShootout;

  int get totalGoals => (homeScore ?? 0) + (awayScore ?? 0);

  bool involvesTeam(String teamId) =>
      homeTeamId == teamId || awayTeamId == teamId;

  String opponentOf(String teamId) =>
      homeTeamId == teamId ? awayTeamId : homeTeamId;

  bool isHomeFor(String teamId) => homeTeamId == teamId;

  /// Clé de journée locale — regroupement calendaire fiable.
  DateTime get dayKey =>
      DateTime(scheduledAt.year, scheduledAt.month, scheduledAt.day);

  // ═════════════════════════════════════════════════════════════════════
  // 🔄 COPY WITH
  // ═════════════════════════════════════════════════════════════════════

  AfconMatch copyWith({
    String? id,
    String? homeTeamId,
    String? awayTeamId,
    DateTime? scheduledAt,
    String? stadiumId,
    CompetitionStage? stage,
    Object? groupLetter = kAfconUnset,
    MatchStatus? status,
    Object? homeScore = kAfconUnset,
    Object? awayScore = kAfconUnset,
    Object? homePenaltyScore = kAfconUnset,
    Object? awayPenaltyScore = kAfconUnset,
    Object? currentMinute = kAfconUnset,
    Object? addedTime = kAfconUnset,
    Object? refereeName = kAfconUnset,
    Object? assistantReferee1 = kAfconUnset,
    Object? assistantReferee2 = kAfconUnset,
    Object? varReferee = kAfconUnset,
    Object? broadcastChannel = kAfconUnset,
    Object? streamUrl = kAfconUnset,
    List<String>? eventIds,
    Object? statistics = kAfconUnset,
    int? predictionCount,
    int? viewersCount,
    bool? isFeatured,
    Object? lastUpdated = kAfconUnset,
  }) =>
      AfconMatch(
        id: id ?? this.id,
        homeTeamId: homeTeamId ?? this.homeTeamId,
        awayTeamId: awayTeamId ?? this.awayTeamId,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        stadiumId: stadiumId ?? this.stadiumId,
        stage: stage ?? this.stage,
        groupLetter: afconResolve<GroupLetter>(groupLetter, this.groupLetter),
        status: status ?? this.status,
        homeScore: afconResolve<int>(homeScore, this.homeScore),
        awayScore: afconResolve<int>(awayScore, this.awayScore),
        homePenaltyScore:
            afconResolve<int>(homePenaltyScore, this.homePenaltyScore),
        awayPenaltyScore:
            afconResolve<int>(awayPenaltyScore, this.awayPenaltyScore),
        currentMinute: afconResolve<int>(currentMinute, this.currentMinute),
        addedTime: afconResolve<int>(addedTime, this.addedTime),
        refereeName: afconResolve<String>(refereeName, this.refereeName),
        assistantReferee1:
            afconResolve<String>(assistantReferee1, this.assistantReferee1),
        assistantReferee2:
            afconResolve<String>(assistantReferee2, this.assistantReferee2),
        varReferee: afconResolve<String>(varReferee, this.varReferee),
        broadcastChannel:
            afconResolve<String>(broadcastChannel, this.broadcastChannel),
        streamUrl: afconResolve<String>(streamUrl, this.streamUrl),
        eventIds: eventIds ?? this.eventIds,
        statistics: afconResolve<MatchStatistics>(statistics, this.statistics),
        predictionCount: predictionCount ?? this.predictionCount,
        viewersCount: viewersCount ?? this.viewersCount,
        isFeatured: isFeatured ?? this.isFeatured,
        lastUpdated: afconResolve<DateTime>(lastUpdated, this.lastUpdated),
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚖️ ÉGALITÉ
  // ═════════════════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconMatch &&
          other.id == id &&
          other.homeTeamId == homeTeamId &&
          other.awayTeamId == awayTeamId &&
          other.scheduledAt == scheduledAt &&
          other.stadiumId == stadiumId &&
          other.stage == stage &&
          other.groupLetter == groupLetter &&
          other.status == status &&
          other.homeScore == homeScore &&
          other.awayScore == awayScore &&
          other.homePenaltyScore == homePenaltyScore &&
          other.awayPenaltyScore == awayPenaltyScore &&
          other.currentMinute == currentMinute &&
          other.addedTime == addedTime &&
          other.refereeName == refereeName &&
          other.assistantReferee1 == assistantReferee1 &&
          other.assistantReferee2 == assistantReferee2 &&
          other.varReferee == varReferee &&
          other.broadcastChannel == broadcastChannel &&
          other.streamUrl == streamUrl &&
          afconListEquals(other.eventIds, eventIds) &&
          other.statistics == statistics &&
          other.predictionCount == predictionCount &&
          other.viewersCount == viewersCount &&
          other.isFeatured == isFeatured &&
          other.lastUpdated == lastUpdated;

  @override
  int get hashCode => Object.hashAll([
        id, homeTeamId, awayTeamId, scheduledAt, stadiumId, stage, groupLetter,
        status, homeScore, awayScore, homePenaltyScore, awayPenaltyScore,
        currentMinute, addedTime, refereeName, assistantReferee1,
        assistantReferee2, varReferee, broadcastChannel, streamUrl,
        afconListHash(eventIds), statistics, predictionCount, viewersCount,
        isFeatured, lastUpdated,
      ]);

  @override
  String toString() =>
      'AfconMatch($id, $homeTeamId vs $awayTeamId, ${status.code}, $displayScore)';
}

extension _NullIfEmpty on String {
  String? get nullIfEmpty => trim().isEmpty ? null : this;
}
