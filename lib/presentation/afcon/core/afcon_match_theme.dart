// 🎨 CHARTE « MATCHS & CALENDRIER » — miroir exact de afcon_home_page.dart
// Tokens centralisés (aucun import circulaire page ↔ widgets).
import 'package:flutter/material.dart';

import '../models/afcon_models.dart'
    show MatchStatus, CompetitionStage, GroupLetter;
import 'afcon_colors.dart'
    show AfconPalette, AfconGradients, AfconStageColors, AfconGroupColors;

abstract final class AfconMatchTheme {
  // ─── Identité (valeurs EXACTES du home) ───
  static const Color primaryGold = AfconPalette.gold; // 0xFFFFB800
  static const Color deepGreen = AfconPalette.green; // 0xFF006233
  static const Color passionateRed = AfconPalette.red; // 0xFFE30613
  static const Color midnightBlack = AfconPalette.dark; // 0xFF0A0E21
  static const Color softGray = Color(0xFFF5F7FA);
  static const Color liveRed = Color(0xFFFF3B30);

  /// Alias court (compat widgets).
  static const Color red = passionateRed;

  // ─── Surfaces sombres ───
  static const Color cardBg = AfconPalette.cardBg;
  static const Color surface = AfconPalette.surface;
  static const Color surfaceLight = AfconPalette.surfaceLight;

  // ─── Accents sémantiques ───
  static const Color greenLight = AfconPalette.greenLight;
  static const Color amber = AfconPalette.amber;
  static const Color blue = AfconPalette.blue;
  static const Color violet = AfconPalette.violet;

  // ─── Texte & contours ───
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const Color textFaint = Colors.white54;
  static const Color textDisabled = Colors.white38;
  static const Color outline = Colors.white12;

  // ─── Dégradés (identiques au home) ───
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [midnightBlack, deepGreen, midnightBlack],
    stops: [0.0, 0.6, 1.0],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardBg, surfaceLight],
  );

  static LinearGradient get liveCardGradient => AfconGradients.liveCard;
  static LinearGradient get ctaGradient => AfconGradients.cta;
  static List<Color> get shimmerColors => AfconGradients.shimmer;

  // ─── Groupes A → H ───
  static const List<Color> groupColors = AfconGroupColors.ordered;

  // ─── Statuts & phases ───
  static Color forStatus(MatchStatus status) {
    switch (status) {
      case MatchStatus.live:
      case MatchStatus.halftime:
      case MatchStatus.extraTime:
      case MatchStatus.penalties:
        return liveRed;
      case MatchStatus.upcoming:
        return primaryGold;
      case MatchStatus.finished:
        return greenLight;
      case MatchStatus.postponed:
        return amber;
      case MatchStatus.cancelled:
      case MatchStatus.abandoned:
        return textDisabled;
    }
  }

  static String statusLabel(MatchStatus status) {
    switch (status) {
      case MatchStatus.live:
        return 'LIVE';
      case MatchStatus.halftime:
        return 'MI-TEMPS';
      case MatchStatus.extraTime:
        return 'PROLONG.';
      case MatchStatus.penalties:
        return 'T.A.B.';
      case MatchStatus.upcoming:
        return 'À VENIR';
      case MatchStatus.finished:
        return 'TERMINÉ';
      case MatchStatus.postponed:
        return 'REPORTÉ';
      case MatchStatus.cancelled:
        return 'ANNULÉ';
      case MatchStatus.abandoned:
        return 'INTERROMPU';
    }
  }

  static Color forStage(CompetitionStage stage) => AfconStageColors.of(stage);

  static String stageLabel(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage:
        return 'Phase de groupes';
      case CompetitionStage.roundOf16:
        return '8èmes de finale';
      case CompetitionStage.quarterFinal:
        return 'Quarts de finale';
      case CompetitionStage.semiFinal:
        return 'Demi-finales';
      case CompetitionStage.thirdPlace:
        return 'Match pour la 3ᵉ place';
      case CompetitionStage.finalMatch:
        return '🏆 FINALE';
    }
  }

  static Color forGroup(GroupLetter letter) => AfconGroupColors.of(letter);

  // ─── Rayons, espacements, durées ───
  static const double rBadge = 6;
  static const double rCard = 12;
  static const double rCardLarge = 16;
  static const double rHero = 18;
  static const double rButton = 12;
  static const double rPill = 20;
  static const double rSheet = 24;

  static const double gapXs = 4;
  static const double gapSm = 8;
  static const double gapMd = 12;
  static const double gapLg = 16;
  static const double gapXl = 24;
  static const double gapXxl = 32;

  static const EdgeInsets pagePadding = EdgeInsets.all(gapLg);
  static const EdgeInsets cardPadding = EdgeInsets.all(14);

  static const Duration animFast = Duration(milliseconds: 200);
  static const Duration animNormal = Duration(milliseconds: 300);
  static const Duration animSlow = Duration(milliseconds: 500);
  static const Duration livePulse = Duration(milliseconds: 1200);

  // ─── Typographie (Inter) ───
  static const String fontFamily = 'Inter';

  static const TextStyle score = TextStyle(
    color: textPrimary,
    fontSize: 42,
    fontWeight: FontWeight.bold,
    letterSpacing: 4,
    fontFamily: fontFamily,
  );

  static const TextStyle heroTitle = TextStyle(
    color: textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.bold,
    fontFamily: fontFamily,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.bold,
    fontFamily: fontFamily,
  );

  static const TextStyle cardTitle = TextStyle(
    color: textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    fontFamily: fontFamily,
  );

  static const TextStyle body = TextStyle(
    color: textSecondary,
    fontSize: 13,
    height: 1.45,
    fontFamily: fontFamily,
  );

  static const TextStyle caption = TextStyle(
    color: textFaint,
    fontSize: 11,
    fontFamily: fontFamily,
  );

  static const TextStyle badge = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.8,
    fontFamily: fontFamily,
  );

  static const TextStyle minute = TextStyle(
    color: liveRed,
    fontSize: 14,
    fontWeight: FontWeight.bold,
    fontFamily: fontFamily,
  );

  // ─── Décorations & ombres ───
  static BoxDecoration card({bool isLive = false, bool isFeatured = false}) {
    return BoxDecoration(
      gradient: isLive ? liveCardGradient : cardGradient,
      borderRadius: BorderRadius.circular(rCard),
      border: Border.all(
        color: isLive
            ? liveRed.withOpacity(0.4)
            : isFeatured
                ? primaryGold.withOpacity(0.5)
                : outline,
      ),
    );
  }

  static BoxDecoration statusBadge(MatchStatus status) {
    final color = forStatus(status);
    return BoxDecoration(
      color: status == MatchStatus.live ? liveRed : color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(rBadge),
    );
  }

  static BoxDecoration pill(Color color, {double opacity = 0.15}) {
    return BoxDecoration(
      color: color.withOpacity(opacity),
      borderRadius: BorderRadius.circular(rPill),
    );
  }

  static List<BoxShadow> liveGlow({double intensity = 0.25}) => [
        BoxShadow(
          color: liveRed.withOpacity(intensity),
          blurRadius: 18,
          spreadRadius: 1,
        ),
      ];

  static List<BoxShadow> goldGlow({double intensity = 0.25}) => [
        BoxShadow(
          color: primaryGold.withOpacity(intensity),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
}
