// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_match_theme.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CHARTE « MATCHS & CALENDRIER » — miroir exact de afcon_home_page.dart
// ─ Mêmes noms, mêmes hex que la classe AfconTheme du home (source : AfconPalette)
// ─ Centralisée ici pour éviter les imports circulaires page ↔ widgets
// ─ Tokens ajoutés : statuts, phases, rayons, espacements, typo, ombres, anims
// ─ Aucun codegen, aucune dépendance supplémentaire
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/afcon_models.dart'
    show MatchStatus, CompetitionStage, GroupLetter;
import 'afcon_colors.dart'
    show AfconPalette, AfconGradients, AfconStageColors, AfconGroupColors;

/// Charte du module Matchs. Utilisation : `AfconMatchTheme.primaryGold`,
/// `AfconMatchTheme.card(isLive: true)`, `AfconMatchTheme.forStatus(status)`…
abstract final class AfconMatchTheme {
  // ─── Identité (valeurs EXACTES du home) ───
  static const Color primaryGold = AfconPalette.gold; // 0xFFFFB800
  static const Color deepGreen = AfconPalette.green; // 0xFF006233
  static const Color passionateRed = AfconPalette.red; // 0xFFE30613
  static const Color midnightBlack = AfconPalette.dark; // 0xFF0A0E21
  static const Color softGray = Color(0xFFF5F7FA);
  static const Color liveRed = Color(0xFFFF3B30); // rouge "pulse" du home

  // ─── Surfaces sombres ───
  static const Color cardBg = AfconPalette.cardBg; // 0xFF1A1F3A
  static const Color surface = AfconPalette.surface; // 0xFF232A4D
  static const Color surfaceLight = AfconPalette.surfaceLight; // 0xFF2D3561

  // ─── Accents sémantiques ───
  static const Color greenLight = AfconPalette.greenLight; // 0xFF00A86B
  static const Color amber = AfconPalette.amber; // 0xFFF59E0B
  static const Color blue = AfconPalette.blue; // 0xFF2E9BFF
  static const Color violet = AfconPalette.violet; // 0xFF9333EA

  // ─── Texte & contours (conventions du home) ───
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

  /// Halo rouge des cartes LIVE (délègue à la source chromatique).
  static LinearGradient get liveCardGradient => AfconGradients.liveCard;

  /// CTA principal (or clair → or → or foncé).
  static LinearGradient get ctaGradient => AfconGradients.cta;

  /// Skeleton / shimmer.
  static List<Color> get shimmerColors => AfconGradients.shimmer;

  // ─── Groupes A → H (liste du home, ordre identique) ───
  static const List<Color> groupColors = AfconGroupColors.ordered;

  // ═══════════════════════════════════════════════════════════════════════
  // ⏱️ STATUTS & PHASES
  // ═══════════════════════════════════════════════════════════════════════

  /// Couleur d'un statut. Famille live = [liveRed] (charte home),
  /// terminé = vert lisible sur fond sombre, reporté = ambre.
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

  /// Libellé court pour badges (UI uniquement, pas de logique métier).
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

  // ═══════════════════════════════════════════════════════════════════════
  // 📐 RAYONS, ESPACEMENTS, DURÉES (valeurs observées dans le home)
  // ═══════════════════════════════════════════════════════════════════════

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

  /// Durée d'un cycle du pulse LIVE (badge, point, FAB).
  static const Duration livePulse = Duration(milliseconds: 1200);

  // ═══════════════════════════════════════════════════════════════════════
  // ✍️ TYPOGRAPHIE (Inter — même police que le design system)
  // ═══════════════════════════════════════════════════════════════════════

  static const String fontFamily = 'Inter';

  /// Score central des héros (42 / bold / letterSpacing 4 — charte home).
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

  // ═══════════════════════════════════════════════════════════════════════
  // 🧱 DÉCORATIONS & OMBRES PRÊTES À L'EMPLOI
  // ═══════════════════════════════════════════════════════════════════════

  /// Carte standard du module. LIVE → halo rouge, vedette → liseré or.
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

  /// Badge de statut (fond teinté 15 %, texte plein — convention home).
  static BoxDecoration statusBadge(MatchStatus status) {
    final color = forStatus(status);
    return BoxDecoration(
      color: status == MatchStatus.live ? liveRed : color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(rBadge),
    );
  }

  /// Pastille générique (compteur, chip, tag).
  static BoxDecoration pill(Color color, {double opacity = 0.15}) {
    return BoxDecoration(
      color: color.withOpacity(opacity),
      borderRadius: BorderRadius.circular(rPill),
    );
  }

  /// Lueur rouge pour les éléments live (FAB, point pulsant).
  static List<BoxShadow> liveGlow({double intensity = 0.25}) => [
        BoxShadow(
          color: liveRed.withOpacity(intensity),
          blurRadius: 18,
          spreadRadius: 1,
        ),
      ];

  /// Lueur or pour les éléments vedettes / CTA.
  static List<BoxShadow> goldGlow({double intensity = 0.25}) => [
        BoxShadow(
          color: primaryGold.withOpacity(intensity),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
}
