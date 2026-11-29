

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as html_dom;

part 'afcon_models.freezed.dart';
part 'afcon_models.g.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 ENUMS & CONSTANTES (Pays co-organisateurs CAN 2027 + participants)
// ═══════════════════════════════════════════════════════════════════════════

enum AfconCountry {
  @JsonValue('KEN') kenya,
  @JsonValue('UGA') uganda,
  @JsonValue('TAN') tanzania,
  @JsonValue('COD') drCongo,
  @JsonValue('CGO') congo,
  @JsonValue('MAR') morocco,
  @JsonValue('SEN') senegal,
  @JsonValue('EGY') egypt,
  @JsonValue('NGA') nigeria,
  @JsonValue('CIV') ivoryCoast,
  @JsonValue('CMR') cameroon,
  @JsonValue('GHA') ghana,
  @JsonValue('ALG') algeria,
  @JsonValue('TUN') tunisia,
  @JsonValue('RSA') southAfrica,
  @JsonValue('MLI') mali,
  @JsonValue('BFA') burkinaFaso,
  @JsonValue('GUI') guinea,
  @JsonValue('ZAM') zambia,
  @JsonValue('ANG') angola,
  @JsonValue('MOZ') mozambique,
  @JsonValue('ZIM') zimbabwe,
  @JsonValue('EQG') equatorialGuinea,
  @JsonValue('GAB') gabon;

  String get flagEmoji {
    switch (this) {
      case AfconCountry.kenya: return '🇰🇪';
      case AfconCountry.uganda: return '🇺🇬';
      case AfconCountry.tanzania: return '🇹🇿';
      case AfconCountry.drCongo: return '🇨🇩';
      case AfconCountry.congo: return '🇨🇬';
      case AfconCountry.morocco: return '🇲🇦';
      case AfconCountry.senegal: return '🇸🇳';
      case AfconCountry.egypt: return '🇪🇬';
      case AfconCountry.nigeria: return '🇳🇬';
      case AfconCountry.ivoryCoast: return '🇨🇮';
      case AfconCountry.cameroon: return '🇨🇲';
      case AfconCountry.ghana: return '🇬🇭';
      case AfconCountry.algeria: return '🇩🇿';
      case AfconCountry.tunisia: return '🇹🇳';
      case AfconCountry.southAfrica: return '🇿🇦';
      case AfconCountry.mali: return '🇲🇱';
      case AfconCountry.burkinaFaso: return '🇧🇫';
      case AfconCountry.guinea: return '🇬🇳';
      case AfconCountry.zambia: return '🇿🇲';
      case AfconCountry.angola: return '🇦🇴';
      case AfconCountry.mozambique: return '🇲🇿';
      case AfconCountry.zimbabwe: return '🇿🇼';
      case AfconCountry.equatorialGuinea: return '🇬🇶';
      case AfconCountry.gabon: return '🇬🇦';
    }
  }

  bool get isHost => this == kenya || this == uganda || this == tanzania;
}

enum MatchStatus {
  @JsonValue('UPCOMING') upcoming,
  @JsonValue('LIVE') live,
  @JsonValue('HALFTIME') halftime,
  @JsonValue('FINISHED') finished,
  @JsonValue('POSTPONED') postponed,
  @JsonValue('CANCELLED') cancelled,
  @JsonValue('ABANDONED') abandoned,
  @JsonValue('EXTRA_TIME') extraTime,
  @JsonValue('PENALTIES') penalties;

  bool get isLive => this == live || this == halftime || this == extraTime || this == penalties;
  bool get isCompleted => this == finished;
  bool get isPlayable => this == upcoming;
}

enum CompetitionStage {
  @JsonValue('GROUP_STAGE') groupStage,
  @JsonValue('ROUND_OF_16') roundOf16,
  @JsonValue('QUARTER_FINAL') quarterFinal,
  @JsonValue('SEMI_FINAL') semiFinal,
  @JsonValue('THIRD_PLACE') thirdPlace,
  @JsonValue('FINAL') finalMatch;
}

enum GroupLetter {
  @JsonValue('A') a, @JsonValue('B') b, @JsonValue('C') c, @JsonValue('D') d,
  @JsonValue('E') e, @JsonValue('F') f, @JsonValue('G') g, @JsonValue('H') h;

  String get displayName => 'Groupe ${name.toUpperCase()}';
}

enum MatchEventType {
  @JsonValue('GOAL') goal,
  @JsonValue('PENALTY_GOAL') penaltyGoal,
  @JsonValue('OWN_GOAL') ownGoal,
  @JsonValue('YELLOW_CARD') yellowCard,
  @JsonValue('RED_CARD') redCard,
  @JsonValue('SECOND_YELLOW') secondYellow,
  @JsonValue('SUBSTITUTION_IN') substitutionIn,
  @JsonValue('SUBSTITUTION_OUT') substitutionOut,
  @JsonValue('PENALTY_MISSED') penaltyMissed,
  @JsonValue('VAR_CHECK') varCheck,
  @JsonValue('VAR_DECISION') varDecision,
  @JsonValue('INJURY') injury;
}

enum PlayerPosition {
  @JsonValue('GK') goalkeeper,
  @JsonValue('DF') defender,
  @JsonValue('MF') midfielder,
  @JsonValue('FW') forward;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏟️ MODÈLES PRINCIPAUX
// ═══════════════════════════════════════════════════════════════════════════

@freezed
class AfconTeam with _$AfconTeam {
  const AfconTeam._();

  const factory AfconTeam({
    required String id,
    required String name,
    required String shortName,
    required AfconCountry country,
    required String flagUrl,
    required String logoUrl,
    String? coachName,
    String? captainName,
    int? worldRanking,
    @Default(0) int groupPosition,
    @Default(0) int points,
    @Default(0) int played,
    @Default(0) int won,
    @Default(0) int drawn,
    @Default(0) int lost,
    @Default(0) int goalsFor,
    @Default(0) int goalsAgainst,
    @Default([]) List<String> playerIds,
    DateTime? lastUpdated,
  }) = _AfconTeam;

  factory AfconTeam.fromJson(Map<String, dynamic> json) => _$AfconTeamFromJson(json);

  /// Différence de buts (utilisée pour le classement)
  int get goalDifference => goalsFor - goalsAgainst;

  /// Forme sur les 5 derniers matchs (W/D/L)
  String get formIndicator {
    if (played == 0) return '-';
    final lastResults = <String>[];
    if (won > 0) lastResults.add('W');
    if (drawn > 0) lastResults.add('D');
    if (lost > 0) lastResults.add('L');
    return lastResults.join('');
  }

  /// Vérifie si l'équipe est qualifiée pour la phase suivante
  bool get isQualified => groupPosition <= 2 || (groupPosition == 3 && points >= 4);
}

@freezed
class AfconStadium with _$AfconStadium {
  const AfconStadium._();

  const factory AfconStadium({
    required String id,
    required String name,
    required String city,
    required AfconCountry country,
    required int capacity,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? description,
    @Default(false) bool isHostStadium,
    DateTime? inaugurationDate,
  }) = _AfconStadium;

  factory AfconStadium.fromJson(Map<String, dynamic> json) => _$AfconStadiumFromJson(json);

  /// Capacité formatée avec séparateur (ex: "60 000")
  String get formattedCapacity {
    final str = capacity.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(str[i]);
    }
    return '$buffer places';
  }

  /// Taux de remplissage estimé
  double get estimatedOccupancyRate => isHostStadium ? 0.95 : 0.75;
}

@freezed
class AfconPlayer with _$AfconPlayer {
  const AfconPlayer._();

  const factory AfconPlayer({
    required String id,
    required String firstName,
    required String lastName,
    required int jerseyNumber,
    required PlayerPosition position,
    required String teamId,
    String? photoUrl,
    @Default(0) int goals,
    @Default(0) int assists,
    @Default(0) int yellowCards,
    @Default(0) int redCards,
    int? age,
    String? club,
    @Default(false) bool isCaptain,
    @Default(false) bool isStarPlayer,
  }) = _AfconPlayer;

  factory AfconPlayer.fromJson(Map<String, dynamic> json) => _$AfconPlayerFromJson(json);

  String get fullName => '$firstName $lastName';
  String get shortName => '${firstName[0]}. $lastName';

  /// Score de performance (pour fantasy league)
  int get performanceScore {
    int score = 0;
    switch (position) {
      case PlayerPosition.goalkeeper:
        score += (goals * -2) + (assists * 2);
        break;
      case PlayerPosition.defender:
        score += (goals * 4) + (assists * 3);
        break;
      case PlayerPosition.midfielder:
        score += (goals * 5) + (assists * 3);
        break;
      case PlayerPosition.forward:
        score += (goals * 6) + (assists * 3);
        break;
    }
    score -= (yellowCards * 1) + (redCards * 3);
    return score;
  }
}

@freezed
class MatchEvent with _$MatchEvent {
  const MatchEvent._();

  const factory MatchEvent({
    required String id,
    required MatchEventType type,
    required int minute,
    int? addedTime,
    String? playerId,
    String? playerName,
    String? playerTeamId,
    String? assistedById,
    String? replacedById, // pour substitution
    @Default(false) bool isHomeTeam,
    String? varDecision,
    @Default(false) bool isConfirmed,
  }) = _MatchEvent;

  factory MatchEvent.fromJson(Map<String, dynamic> json) => _$MatchEventFromJson(json);

  /// Affichage formaté (ex: "45+2' ⚽ Chadrac Mbemba (assist: Bakambu)")
  String get displayText {
    final minuteStr = addedTime != null ? "$minute+$addedTime'" : "$minute'";
    String icon;
    switch (type) {
      case MatchEventType.goal: icon = '⚽'; break;
      case MatchEventType.penaltyGoal: icon = '⚽ (pen.)'; break;
      case MatchEventType.ownGoal: icon = '⚽️ CSC'; break;
      case MatchEventType.yellowCard: icon = '🟨'; break;
      case MatchEventType.redCard: icon = '🟥'; break;
      case MatchEventType.secondYellow: icon = '🟨🟥'; break;
      case MatchEventType.substitutionIn: icon = '🟩'; break;
      case MatchEventType.substitutionOut: icon = '🟥'; break;
      case MatchEventType.penaltyMissed: icon = '❌ (pen.)'; break;
      case MatchEventType.varCheck: icon = '📺 VAR'; break;
      case MatchEventType.varDecision: icon = '📺 Décision VAR'; break;
      case MatchEventType.injury: icon = '🩺'; break;
    }
    return '$minuteStr $icon ${playerName ?? ""}';
  }
}

@freezed
class MatchStatistics with _$MatchStatistics {
  const MatchStatistics._();

  const factory MatchStatistics({
    @Default(50) int homePossession,
    @Default(50) int awayPossession,
    @Default(0) int homeShots,
    @Default(0) int awayShots,
    @Default(0) int homeShotsOnTarget,
    @Default(0) int awayShotsOnTarget,
    @Default(0) int homeCorners,
    @Default(0) int awayCorners,
    @Default(0) int homeFouls,
    @Default(0) int awayFouls,
    @Default(0) int homeOffsides,
    @Default(0) int awayOffsides,
    @Default(0) int homeYellowCards,
    @Default(0) int awayYellowCards,
    @Default(0) int homeRedCards,
    @Default(0) int awayRedCards,
    double? homeExpectedGoals,
    double? awayExpectedGoals,
  }) = _MatchStatistics;

  factory MatchStatistics.fromJson(Map<String, dynamic> json) => _$MatchStatisticsFromJson(json);

  /// Dominant team based on shots on target
  bool get isHomeDominant => homeShotsOnTarget > awayShotsOnTarget;
}

@freezed
class AfconMatch with _$AfconMatch {
  const AfconMatch._();

  const factory AfconMatch({
    required String id,
    required String homeTeamId,
    required String awayTeamId,
    required DateTime scheduledAt,
    required String stadiumId,
    required CompetitionStage stage,
    GroupLetter? groupLetter,
    @Default(MatchStatus.upcoming) MatchStatus status,
    int? homeScore,
    int? awayScore,
    int? homePenaltyScore,
    int? awayPenaltyScore,
    int? currentMinute,
    int? addedTime,
    String? refereeName,
    String? assistantReferee1,
    String? assistantReferee2,
    String? varReferee,
    String? broadcastChannel,
    String? streamUrl,
    @Default([]) List<String> eventIds,
    MatchStatistics? statistics,
    @Default(0) int predictionCount,
    @Default(0) int viewersCount,
    @Default(false) bool isFeatured,
    DateTime? lastUpdated,
  }) = _AfconMatch;

  factory AfconMatch.fromJson(Map<String, dynamic> json) => _$AfconMatchFromJson(json);

  /// Temps restant avant le coup d'envoi
  Duration? get timeUntilKickoff {
    if (status != MatchStatus.upcoming) return null;
    final diff = scheduledAt.difference(DateTime.now());
    return diff.isNegative ? null : diff;
  }

  /// Format "J+2" ou "H-3" ou "En direct 65'"
  String get timeIndicator {
    if (status.isLive) return "En direct ${currentMinute ?? 0}'";
    final diff = scheduledAt.difference(DateTime.now());
    if (diff.inDays > 0) return "J+${diff.inDays}";
    if (diff.inHours > 0) return "H-${diff.inHours}";
    if (diff.inMinutes > 0) return "${diff.inMinutes} min";
    return "Imminent";
  }

  /// Score complet affiché (avec tirs au but si applicable)
  String get displayScore {
    if (status == MatchStatus.upcoming) return 'vs';
    final baseScore = '${homeScore ?? 0} - ${awayScore ?? 0}';
    if (status == MatchStatus.penalties && homePenaltyScore != null) {
      return '$baseScore (${homePenaltyScore!}-${awayPenaltyScore!} TAB)';
    }
    return baseScore;
  }
}

@freezed
class AfconGroup with _$AfconGroup {
  const AfconGroup._();

  const factory AfconGroup({
    required GroupLetter letter,
    required List<String> teamIds,
    @Default([]) List<String> matchIds,
    DateTime? lastUpdated,
  }) = _AfconGroup;

  factory AfconGroup.fromJson(Map<String, dynamic> json) => _$AfconGroupFromJson(json);
}

@freezed
class AfconNews with _$AfconNews {
  const AfconNews._();

  const factory AfconNews({
    required String id,
    required String title,
    required String body,
    String? imageUrl,
    String? author,
    required DateTime publishedAt,
    @Default([]) List<String> relatedTeamIds,
    @Default([]) List<String> relatedMatchIds,
    @Default([]) List<String> tags,
    @Default(false) bool isBreakingNews,
    @Default(false) bool isFeatured,
    @Default(0) int viewsCount,
    @Default(0) int likesCount,
    String? category,
    @Default(false) bool isPublished,
  }) = _AfconNews;

  factory AfconNews.fromJson(Map<String, dynamic> json) => _$AfconNewsFromJson(json);

  /// Corps de l'article SANITIZÉ (protection XSS)
  String get sanitizedBody => AfconSanitizer.sanitizeHtml(body);
  String get sanitizedTitle => AfconSanitizer.sanitizeText(title);

  /// Temps de lecture estimé (250 mots/minute)
  int get readingTimeMinutes {
    final wordCount = body.split(' ').length;
    return (wordCount / 250).ceil();
  }
}

@freezed
class AfconUserPrediction with _$AfconUserPrediction {
  const AfconUserPrediction._();

  const factory AfconUserPrediction({
    required String id,
    required String userId,
    required String matchId,
    required int predictedHomeScore,
    required int predictedAwayScore,
    required DateTime createdAt,
    int? pointsEarned,
    @Default(false) bool isScored,
  }) = _AfconUserPrediction;

  factory AfconUserPrediction.fromJson(Map<String, dynamic> json) => _$AfconUserPredictionFromJson(json);

  /// Calcule les points obtenus selon la prédiction
  int calculatePoints(int actualHome, int actualAway) {
    // 5 pts = score exact
    if (predictedHomeScore == actualHome && predictedAwayScore == actualAway) return 5;
    // 3 pts = vainqueur + différence de buts correcte
    final predictedDiff = predictedHomeScore - predictedAwayScore;
    final actualDiff = actualHome - actualAway;
    if (predictedDiff == actualDiff) return 3;
    // 1 pt = bon vainqueur
    final predictedWinner = predictedHomeScore.compareTo(predictedAwayScore);
    final actualWinner = actualHome.compareTo(actualAway);
    if (predictedWinner == actualWinner) return 1;
    return 0;
  }
}

@freezed
class AfconUserPreferences with _$AfconUserPreferences {
  const factory AfconUserPreferences({
    required String userId,
    @Default([]) List<String> favoriteTeamIds,
    @Default([]) List<String> favoritePlayerIds,
    @Default(true) bool pushNotificationsEnabled,
    @Default(true) bool matchRemindersEnabled,
    @Default(30) int reminderMinutesBefore,
    @Default('fr') String language,
    @Default(true) bool darkMode,
    @Default(true) bool showLiveScores,
    @Default(true) bool showNews,
  }) = _AfconUserPreferences;

  factory AfconUserPreferences.fromJson(Map<String, dynamic> json) => _$AfconUserPreferencesFromJson(json);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ SANITIZER (Protection XSS & injection)
// ═══════════════════════════════════════════════════════════════════════════

class AfconSanitizer {
  AfconSanitizer._();

  /// Sanitize du texte brut (supprime HTML, scripts, caractères dangereux)
  static String sanitizeText(String input) {
    if (input.isEmpty) return '';
    // Décoder les entités HTML potentielles
    var decoded = input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");

    // Supprimer toute balise HTML
    final doc = html_parser.parse(decoded);
    final text = doc.body?.text ?? decoded;

    // Supprimer caractères de contrôle non-imprimables
    final cleaned = text.replaceAll(RegExp(r'[\x00-\x08\x0B-\x0C\x0E-\x1F]'), '');

    // Tronquer à une longueur raisonnable
    return cleaned.length > 1000 ? cleaned.substring(0, 1000) : cleaned;
  }

  /// Sanitize du HTML (pour les articles/news) - whitelist stricte
  static String sanitizeHtml(String input) {
    if (input.isEmpty) return '';
    final doc = html_parser.parse(input);

    // Tags autorisés (whitelist)
    const allowedTags = {'p', 'b', 'i', 'u', 'strong', 'em', 'a', 'br', 'h1', 'h2', 'h3', 'h4', 'ul', 'ol', 'li', 'blockquote'};
    const allowedAttrs = {'href', 'title'};

    void sanitizeNode(html_dom.Node node) {
      if (node is html_dom.Element) {
        if (!allowedTags.contains(node.localName)) {
          // Remplace par son contenu texte
          final text = html_dom.Text(node.text);
          node.replaceWith(text);
          return;
        }
        // Supprimer les attributs non autorisés
        final attrsToRemove = <String>[];
        node.attributes.forEach((key, value) {
          final attrName = key.toString().toLowerCase();
          if (!allowedAttrs.contains(attrName)) {
            attrsToRemove.add(key as String);
          }
          // Bloquer les javascript: URLs
          if (attrName == 'href' && value.trim().toLowerCase().startsWith('javascript:')) {
            node.attributes[key] = '#';
          }
        });
        for (final attr in attrsToRemove) {
          node.attributes.remove(attr);
        }
        // Bloquer événements
        node.attributes.removeWhere((k, v) => k.toString().toLowerCase().startsWith('on'));
      }
      // Sanitize récursif
      for (final child in List.from(node.nodes)) {
        sanitizeNode(child);
      }
    }

    sanitizeNode(doc.body ?? doc.documentElement!);
    return doc.body?.innerHtml ?? '';
  }

  /// Valide un username (lettres, chiffres, underscore, 3-30 chars)
  static bool isValidUsername(String input) {
    final sanitized = sanitizeText(input);
    return RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(sanitized);
  }

  /// Valide une bio (max 500 caractères)
  static String sanitizeBio(String input) {
    final sanitized = sanitizeText(input);
    return sanitized.length > 500 ? sanitized.substring(0, 500) : sanitized;
  }
}
