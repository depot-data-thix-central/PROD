// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_user_model.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🎯 PRÉDICTION + PRÉFÉRENCES SUPPORTER
// ─ Barème : score exact 5 pts · différence exacte 3 pts · bon vainqueur 1 pt
// ─ Validation dure des scores avant tout envoi réseau
// ─ Préférences : rappels, langue (fr/en/sw/ln), thème, confidentialité
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_json.dart';
import 'afcon_sanitizer.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🔮 PRÉDICTION
// ═══════════════════════════════════════════════════════════════════════════

class AfconUserPrediction {
  final String id;
  final String userId;
  final String matchId;
  final int predictedHomeScore;
  final int predictedAwayScore;
  final DateTime createdAt;
  final int? pointsEarned;
  final bool isScored;

  const AfconUserPrediction({
    required this.id,
    required this.userId,
    required this.matchId,
    required this.predictedHomeScore,
    required this.predictedAwayScore,
    required this.createdAt,
    this.pointsEarned,
    this.isScored = false,
  });

  static const int maxScore = 20;

  factory AfconUserPrediction.fromJson(Map<String, dynamic> json) {
    return AfconUserPrediction(
      id: afconString(json['id'] ?? json['predictionId']),
      userId: afconString(json['userId']),
      matchId: afconString(json['matchId']),
      predictedHomeScore:
          afconInt(json['predictedHomeScore']).clamp(0, maxScore),
      predictedAwayScore:
          afconInt(json['predictedAwayScore']).clamp(0, maxScore),
      createdAt: afconDate(json['createdAt']),
      pointsEarned: afconIntOrNull(json['pointsEarned']),
      isScored: afconBool(json['isScored']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'matchId': matchId,
        'predictedHomeScore': predictedHomeScore,
        'predictedAwayScore': predictedAwayScore,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'pointsEarned': pointsEarned,
        'isScored': isScored,
      };

  /// Validation avant POST — bloque les payloads aberrants côté client.
  bool get isValid =>
      id.isNotEmpty &&
      userId.isNotEmpty &&
      matchId.isNotEmpty &&
      AfconSanitizer.isValidScore(predictedHomeScore, max: maxScore) &&
      AfconSanitizer.isValidScore(predictedAwayScore, max: maxScore);

  String get displayPrediction => '$predictedHomeScore - $predictedAwayScore';

  /// Barème officiel du jeu de prédictions.
  int calculatePoints(int actualHome, int actualAway) {
    if (predictedHomeScore == actualHome && predictedAwayScore == actualAway) {
      return 5;
    }
    final predictedDiff = predictedHomeScore - predictedAwayScore;
    final actualDiff = actualHome - actualAway;
    if (predictedDiff == actualDiff) return 3;

    final predictedWinner = predictedHomeScore.compareTo(predictedAwayScore);
    final actualWinner = actualHome.compareTo(actualAway);
    if (predictedWinner == actualWinner) return 1;
    return 0;
  }

  /// Marque la prédiction comme évaluée après le coup de sifflet final.
  AfconUserPrediction settle(int actualHome, int actualAway) => copyWith(
        pointsEarned: calculatePoints(actualHome, actualAway),
        isScored: true,
      );

  AfconUserPrediction copyWith({
    String? id,
    String? userId,
    String? matchId,
    int? predictedHomeScore,
    int? predictedAwayScore,
    DateTime? createdAt,
    Object? pointsEarned = kAfconUnset,
    bool? isScored,
  }) =>
      AfconUserPrediction(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        matchId: matchId ?? this.matchId,
        predictedHomeScore: predictedHomeScore ?? this.predictedHomeScore,
        predictedAwayScore: predictedAwayScore ?? this.predictedAwayScore,
        createdAt: createdAt ?? this.createdAt,
        pointsEarned: afconResolve<int>(pointsEarned, this.pointsEarned),
        isScored: isScored ?? this.isScored,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconUserPrediction &&
          other.id == id &&
          other.userId == userId &&
          other.matchId == matchId &&
          other.predictedHomeScore == predictedHomeScore &&
          other.predictedAwayScore == predictedAwayScore &&
          other.createdAt == createdAt &&
          other.pointsEarned == pointsEarned &&
          other.isScored == isScored;

  @override
  int get hashCode => Object.hashAll([
        id, userId, matchId, predictedHomeScore, predictedAwayScore,
        createdAt, pointsEarned, isScored,
      ]);

  @override
  String toString() =>
      'AfconUserPrediction($id, match=$matchId, $displayPrediction, '
      'pts=${pointsEarned ?? "—"})';
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ PRÉFÉRENCES SUPPORTER
// ═══════════════════════════════════════════════════════════════════════════

class AfconUserPreferences {
  final String userId;
  final List<String> favoriteTeamIds;
  final List<String> favoritePlayerIds;
  final bool pushNotificationsEnabled;
  final bool matchRemindersEnabled;
  final int reminderMinutesBefore;
  final String language;
  final bool darkMode;
  final bool showLiveScores;
  final bool showNews;

  const AfconUserPreferences({
    required this.userId,
    this.favoriteTeamIds = const [],
    this.favoritePlayerIds = const [],
    this.pushNotificationsEnabled = true,
    this.matchRemindersEnabled = true,
    this.reminderMinutesBefore = 30,
    this.language = 'fr',
    this.darkMode = true,
    this.showLiveScores = true,
    this.showNews = true,
  });

  /// Langues supportées par le module (français, anglais, swahili, lingala).
  static const List<String> supportedLanguages = ['fr', 'en', 'sw', 'ln'];

  static const List<int> allowedReminderMinutes = [5, 15, 30, 60, 120];

  factory AfconUserPreferences.fromJson(Map<String, dynamic> json) {
    final lang = afconString(json['language'], fallback: 'fr').toLowerCase();
    final minutes = afconInt(json['reminderMinutesBefore'], fallback: 30);

    return AfconUserPreferences(
      userId: afconString(json['userId']),
      favoriteTeamIds: afconStringList(json['favoriteTeamIds']),
      favoritePlayerIds: afconStringList(json['favoritePlayerIds']),
      pushNotificationsEnabled:
          afconBool(json['pushNotificationsEnabled'], fallback: true),
      matchRemindersEnabled:
          afconBool(json['matchRemindersEnabled'], fallback: true),
      reminderMinutesBefore:
          allowedReminderMinutes.contains(minutes) ? minutes : 30,
      language: supportedLanguages.contains(lang) ? lang : 'fr',
      darkMode: afconBool(json['darkMode'], fallback: true),
      showLiveScores: afconBool(json['showLiveScores'], fallback: true),
      showNews: afconBool(json['showNews'], fallback: true),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'favoriteTeamIds': favoriteTeamIds,
        'favoritePlayerIds': favoritePlayerIds,
        'pushNotificationsEnabled': pushNotificationsEnabled,
        'matchRemindersEnabled': matchRemindersEnabled,
        'reminderMinutesBefore': reminderMinutesBefore,
        'language': language,
        'darkMode': darkMode,
        'showLiveScores': showLiveScores,
        'showNews': showNews,
      };

  bool get hasFavorites =>
      favoriteTeamIds.isNotEmpty || favoritePlayerIds.isNotEmpty;

  bool followsTeam(String teamId) => favoriteTeamIds.contains(teamId);

  bool followsPlayer(String playerId) => favoritePlayerIds.contains(playerId);

  /// Rappel effectif : les deux interrupteurs doivent être actifs.
  bool get willNotify => pushNotificationsEnabled && matchRemindersEnabled;

  AfconUserPreferences toggleTeam(String teamId) {
    final next = List<String>.from(favoriteTeamIds);
    next.contains(teamId) ? next.remove(teamId) : next.add(teamId);
    return copyWith(favoriteTeamIds: List.unmodifiable(next));
  }

  AfconUserPreferences togglePlayer(String playerId) {
    final next = List<String>.from(favoritePlayerIds);
    next.contains(playerId) ? next.remove(playerId) : next.add(playerId);
    return copyWith(favoritePlayerIds: List.unmodifiable(next));
  }

  AfconUserPreferences copyWith({
    String? userId,
    List<String>? favoriteTeamIds,
    List<String>? favoritePlayerIds,
    bool? pushNotificationsEnabled,
    bool? matchRemindersEnabled,
    int? reminderMinutesBefore,
    String? language,
    bool? darkMode,
    bool? showLiveScores,
    bool? showNews,
  }) =>
      AfconUserPreferences(
        userId: userId ?? this.userId,
        favoriteTeamIds: favoriteTeamIds ?? this.favoriteTeamIds,
        favoritePlayerIds: favoritePlayerIds ?? this.favoritePlayerIds,
        pushNotificationsEnabled:
            pushNotificationsEnabled ?? this.pushNotificationsEnabled,
        matchRemindersEnabled:
            matchRemindersEnabled ?? this.matchRemindersEnabled,
        reminderMinutesBefore:
            reminderMinutesBefore ?? this.reminderMinutesBefore,
        language: language ?? this.language,
        darkMode: darkMode ?? this.darkMode,
        showLiveScores: showLiveScores ?? this.showLiveScores,
        showNews: showNews ?? this.showNews,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AfconUserPreferences &&
          other.userId == userId &&
          afconListEquals(other.favoriteTeamIds, favoriteTeamIds) &&
          afconListEquals(other.favoritePlayerIds, favoritePlayerIds) &&
          other.pushNotificationsEnabled == pushNotificationsEnabled &&
          other.matchRemindersEnabled == matchRemindersEnabled &&
          other.reminderMinutesBefore == reminderMinutesBefore &&
          other.language == language &&
          other.darkMode == darkMode &&
          other.showLiveScores == showLiveScores &&
          other.showNews == showNews;

  @override
  int get hashCode => Object.hashAll([
        userId,
        afconListHash(favoriteTeamIds),
        afconListHash(favoritePlayerIds),
        pushNotificationsEnabled,
        matchRemindersEnabled,
        reminderMinutesBefore,
        language,
        darkMode,
        showLiveScores,
        showNews,
      ]);

  @override
  String toString() =>
      'AfconUserPreferences($userId, lang=$language, '
      'favTeams=${favoriteTeamIds.length})';
}
