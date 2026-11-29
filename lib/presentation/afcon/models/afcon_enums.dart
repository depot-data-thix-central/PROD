// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_enums.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🌍 ENUMS PARTAGÉS CAN 2027 — codes API stables + parseurs tolérants
// ─ 24 sélections + 3 pays co-organisateurs (KEN / UGA / TAN)
// ─ Chaque enum expose `code`, `label` et un parseur insensible à la casse
// ─ Accepte indifféremment le code API ('COD') ou le nom Dart ('drCongo')
// ═══════════════════════════════════════════════════════════════════════════

import 'afcon_json.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🏳️ PAYS
// ═══════════════════════════════════════════════════════════════════════════

enum AfconCountry {
  kenya('KEN', 'Kenya', '🇰🇪'),
  uganda('UGA', 'Ouganda', '🇺🇬'),
  tanzania('TAN', 'Tanzanie', '🇹🇿'),
  drCongo('COD', 'RD Congo', '🇨🇩'),
  congo('CGO', 'Congo', '🇨🇬'),
  morocco('MAR', 'Maroc', '🇲🇦'),
  senegal('SEN', 'Sénégal', '🇸🇳'),
  egypt('EGY', 'Égypte', '🇪🇬'),
  nigeria('NGA', 'Nigeria', '🇳🇬'),
  ivoryCoast('CIV', "Côte d'Ivoire", '🇨🇮'),
  cameroon('CMR', 'Cameroun', '🇨🇲'),
  ghana('GHA', 'Ghana', '🇬🇭'),
  algeria('ALG', 'Algérie', '🇩🇿'),
  tunisia('TUN', 'Tunisie', '🇹🇳'),
  southAfrica('RSA', 'Afrique du Sud', '🇿🇦'),
  mali('MLI', 'Mali', '🇲🇱'),
  burkinaFaso('BFA', 'Burkina Faso', '🇧🇫'),
  guinea('GUI', 'Guinée', '🇬🇳'),
  zambia('ZAM', 'Zambie', '🇿🇲'),
  angola('ANG', 'Angola', '🇦🇴'),
  mozambique('MOZ', 'Mozambique', '🇲🇿'),
  zimbabwe('ZIM', 'Zimbabwe', '🇿🇼'),
  equatorialGuinea('EQG', 'Guinée équatoriale', '🇬🇶'),
  gabon('GAB', 'Gabon', '🇬🇦'),
  unknown('UNK', 'Non communiqué', '🏳️');

  const AfconCountry(this.code, this.label, this.flagEmoji);

  final String code;
  final String label;
  final String flagEmoji;

  /// Pays co-organisateur de l'édition 2027.
  bool get isHost =>
      this == AfconCountry.kenya ||
      this == AfconCountry.uganda ||
      this == AfconCountry.tanzania;

  static const List<AfconCountry> hosts = [
    AfconCountry.kenya,
    AfconCountry.uganda,
    AfconCountry.tanzania,
  ];

  static AfconCountry parse(
    Object? raw, {
    AfconCountry fallback = AfconCountry.unknown,
  }) {
    final key = afconString(raw).trim().toLowerCase();
    if (key.isEmpty) return fallback;
    for (final value in AfconCountry.values) {
      if (value.code.toLowerCase() == key ||
          value.name.toLowerCase() == key ||
          value.label.toLowerCase() == key) {
        return value;
      }
    }
    return fallback;
  }

  String toJson() => code;
}

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ STATUT DE MATCH
// ═══════════════════════════════════════════════════════════════════════════

enum MatchStatus {
  upcoming('UPCOMING', 'À venir'),
  live('LIVE', 'En direct'),
  halftime('HALFTIME', 'Mi-temps'),
  finished('FINISHED', 'Terminé'),
  postponed('POSTPONED', 'Reporté'),
  cancelled('CANCELLED', 'Annulé'),
  abandoned('ABANDONED', 'Interrompu'),
  extraTime('EXTRA_TIME', 'Prolongations'),
  penalties('PENALTIES', 'Tirs au but');

  const MatchStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isLive =>
      this == MatchStatus.live ||
      this == MatchStatus.halftime ||
      this == MatchStatus.extraTime ||
      this == MatchStatus.penalties;

  bool get isCompleted => this == MatchStatus.finished;

  bool get isPlayable => this == MatchStatus.upcoming;

  bool get isDisrupted =>
      this == MatchStatus.postponed ||
      this == MatchStatus.cancelled ||
      this == MatchStatus.abandoned;

  /// Le chronomètre doit-il tourner côté client ?
  bool get isTicking =>
      this == MatchStatus.live || this == MatchStatus.extraTime;

  static MatchStatus parse(
    Object? raw, {
    MatchStatus fallback = MatchStatus.upcoming,
  }) {
    final key = afconString(raw).trim().toUpperCase();
    if (key.isEmpty) return fallback;
    for (final value in MatchStatus.values) {
      if (value.code == key || value.name.toUpperCase() == key) return value;
    }
    return fallback;
  }

  String toJson() => code;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 PHASE DE COMPÉTITION
// ═══════════════════════════════════════════════════════════════════════════

enum CompetitionStage {
  groupStage('GROUP_STAGE', 'Phase de groupes'),
  roundOf16('ROUND_OF_16', '8èmes de finale'),
  quarterFinal('QUARTER_FINAL', 'Quarts de finale'),
  semiFinal('SEMI_FINAL', 'Demi-finales'),
  thirdPlace('THIRD_PLACE', 'Match pour la 3ᵉ place'),
  finalMatch('FINAL', 'Finale');

  const CompetitionStage(this.code, this.label);

  final String code;
  final String label;

  bool get isKnockout => this != CompetitionStage.groupStage;

  /// Une prolongation / séance de tirs au but est possible.
  bool get allowsExtraTime => isKnockout && this != CompetitionStage.thirdPlace;

  static CompetitionStage parse(
    Object? raw, {
    CompetitionStage fallback = CompetitionStage.groupStage,
  }) {
    final key = afconString(raw).trim().toUpperCase();
    if (key.isEmpty) return fallback;
    for (final value in CompetitionStage.values) {
      if (value.code == key || value.name.toUpperCase() == key) return value;
    }
    return fallback;
  }

  String toJson() => code;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔤 GROUPES
// ═══════════════════════════════════════════════════════════════════════════

enum GroupLetter {
  a('A'), b('B'), c('C'), d('D'), e('E'), f('F'), g('G'), h('H');

  const GroupLetter(this.code);

  final String code;

  String get displayName => 'Groupe $code';

  /// Parseur nullable : `groupLetter` est nul en phase à élimination.
  static GroupLetter? parse(Object? raw) {
    final key = afconString(raw).trim().toUpperCase();
    if (key.isEmpty) return null;
    for (final value in GroupLetter.values) {
      if (value.code == key || value.name.toUpperCase() == key) return value;
    }
    return null;
  }

  String toJson() => code;
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 ÉVÉNEMENTS DE MATCH
// ═══════════════════════════════════════════════════════════════════════════

enum MatchEventType {
  goal('GOAL', 'But'),
  penaltyGoal('PENALTY_GOAL', 'But sur penalty'),
  ownGoal('OWN_GOAL', 'But contre son camp'),
  yellowCard('YELLOW_CARD', 'Carton jaune'),
  redCard('RED_CARD', 'Carton rouge'),
  secondYellow('SECOND_YELLOW', 'Second carton jaune'),
  substitutionIn('SUBSTITUTION_IN', 'Entrée en jeu'),
  substitutionOut('SUBSTITUTION_OUT', 'Sortie'),
  penaltyMissed('PENALTY_MISSED', 'Penalty manqué'),
  varCheck('VAR_CHECK', 'Vérification VAR'),
  varDecision('VAR_DECISION', 'Décision VAR'),
  injury('INJURY', 'Blessure');

  const MatchEventType(this.code, this.label);

  final String code;
  final String label;

  bool get isGoal =>
      this == MatchEventType.goal ||
      this == MatchEventType.penaltyGoal ||
      this == MatchEventType.ownGoal;

  bool get isCard =>
      this == MatchEventType.yellowCard ||
      this == MatchEventType.redCard ||
      this == MatchEventType.secondYellow;

  bool get isSubstitution =>
      this == MatchEventType.substitutionIn ||
      this == MatchEventType.substitutionOut;

  bool get isVar =>
      this == MatchEventType.varCheck || this == MatchEventType.varDecision;

  /// Événement marquant à afficher dans un ticker / une notification.
  bool get isHighlight =>
      isGoal ||
      this == MatchEventType.redCard ||
      this == MatchEventType.secondYellow ||
      this == MatchEventType.penaltyMissed;

  /// `null` si le code est inconnu : l'appelant doit ignorer l'événement.
  static MatchEventType? parse(Object? raw) {
    final key = afconString(raw).trim().toUpperCase();
    if (key.isEmpty) return null;
    for (final value in MatchEventType.values) {
      if (value.code == key || value.name.toUpperCase() == key) return value;
    }
    return null;
  }

  String toJson() => code;
}

// ═══════════════════════════════════════════════════════════════════════════
// 👕 POSTE DE JOUEUR
// ═══════════════════════════════════════════════════════════════════════════

enum PlayerPosition {
  goalkeeper('GK', 'Gardien', 'GAR'),
  defender('DF', 'Défenseur', 'DEF'),
  midfielder('MF', 'Milieu', 'MIL'),
  forward('FW', 'Attaquant', 'ATT');

  const PlayerPosition(this.code, this.label, this.shortLabel);

  final String code;
  final String label;
  final String shortLabel;

  static PlayerPosition parse(
    Object? raw, {
    PlayerPosition fallback = PlayerPosition.midfielder,
  }) {
    final key = afconString(raw).trim().toUpperCase();
    if (key.isEmpty) return fallback;
    for (final value in PlayerPosition.values) {
      if (value.code == key ||
          value.name.toUpperCase() == key ||
          value.shortLabel == key) {
        return value;
      }
    }
    return fallback;
  }

  String toJson() => code;
}
