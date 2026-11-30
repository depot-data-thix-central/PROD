// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_colors.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🎨 DESIGN SYSTEM CAN 2027 — Source unique de vérité chromatique
// ─ Palette CAF : Or / Vert africain / Rouge passion
// ─ Couleurs sémantiques (fond, surface, texte, états)
// ─ Couleurs par pays hôte, statut de match, phase, position joueur
// ─ Dégradés réutilisables (hero, cards, podium)
// ─ Thèmes Material 3 complets : dark (défaut) + light
// ─ Compatible Flutter 3.50+ : *ThemeData pour Card/Dialog/TabBar
// ─ Aucun codegen : ni freezed, ni json_serializable
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/afcon_models.dart';
import '../widgets/team_flag_chip.dart' show QualificationStatus;

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE BRUTE
// ═══════════════════════════════════════════════════════════════════════════

/// Valeurs brutes de la charte. À utiliser via [AfconColors] en priorité.
abstract final class AfconPalette {
  // ─── Identité CAF ───
  static const Color gold = Color(0xFFFFB800);
  static const Color goldLight = Color(0xFFFFD75E);
  static const Color goldDark = Color(0xFFCC9300);
  static const Color green = Color(0xFF006233);
  static const Color greenLight = Color(0xFF00A86B);
  static const Color greenDark = Color(0xFF004225);
  static const Color red = Color(0xFFE30613);
  static const Color redLight = Color(0xFFFF6B6B);
  static const Color redDark = Color(0xFFB8050F);

  // ─── Surfaces sombres ───
  static const Color dark = Color(0xFF0A0E21);
  static const Color darkAlt = Color(0xFF0E1230);
  static const Color cardBg = Color(0xFF1A1F3A);
  static const Color surface = Color(0xFF232A4D);
  static const Color surfaceLight = Color(0xFF2D3561);

  // ─── Accents secondaires ───
  static const Color blue = Color(0xFF2E9BFF);
  static const Color violet = Color(0xFF9333EA);
  static const Color teal = Color(0xFF14B8A6);
  static const Color amber = Color(0xFFF59E0B);

  // ─── Métaux (podium) ───
  static const Color silver = Color(0xFFC9D4E4);
  static const Color bronze = Color(0xFFCD7F32);

  // ─── Pays hôtes ───
  static const Color kenya = Color(0xFF006600);
  static const Color uganda = Color(0xFFFCDC04);
  static const Color tanzania = Color(0xFF1EB53A);

  // ─── Texte sur fond sombre ───
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF); // 70%
  static const Color textTertiary = Color(0x80FFFFFF); // 50%
  static const Color textDisabled = Color(0x40FFFFFF); // 25%
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 ACCESSEURS SÉMANTIQUES
// ═══════════════════════════════════════════════════════════════════════════

/// Utilisation dans les widgets : `AfconColors.live`, `AfconColors.card`, …
abstract final class AfconColors {
  // ─── Marque ───
  static const Color primary = AfconPalette.gold;
  static const Color secondary = AfconPalette.green;
  static const Color accent = AfconPalette.red;

  // ─── Fonds ───
  static const Color background = AfconPalette.dark;
  static const Color backgroundAlt = AfconPalette.darkAlt;
  static const Color card = AfconPalette.cardBg;
  static const Color surface = AfconPalette.surface;
  static const Color surfaceLight = AfconPalette.surfaceLight;
  static const Color divider = Color(0x14FFFFFF); // blanc 8%

  // ─── Texte ───
  static const Color text = AfconPalette.textPrimary;
  static const Color textSubtle = AfconPalette.textSecondary;
  static const Color textFaint = AfconPalette.textTertiary;
  static const Color textDisabled = AfconPalette.textDisabled;

  // ─── Statut de match ───
  static const Color live = AfconPalette.red;
  static const Color upcoming = AfconPalette.gold;
  static const Color finished = AfconPalette.greenLight;
  static const Color postponed = AfconPalette.amber;
  static const Color cancelled = AfconPalette.textDisabled;

  /// Couleur associée à un [MatchStatus].
  static Color forStatus(MatchStatus status) {
    switch (status) {
      case MatchStatus.live:
      case MatchStatus.halftime:
      case MatchStatus.extraTime:
      case MatchStatus.penalties:
        return live;
      case MatchStatus.upcoming:
        return upcoming;
      case MatchStatus.finished:
        return finished;
      case MatchStatus.postponed:
        return postponed;
      case MatchStatus.cancelled:
      case MatchStatus.abandoned:
        return cancelled;
    }
  }

  // ─── Résultats / feedback ───
  static const Color success = AfconPalette.greenLight;
  static const Color error = AfconPalette.red;
  static const Color warning = AfconPalette.amber;
  static const Color info = AfconPalette.blue;

  // ─── Classement ───
  static const Color qualified = AfconPalette.greenLight;
  static const Color bestThird = AfconPalette.gold;
  static const Color eliminated = AfconPalette.red;
  static const Color neutral = Color(0x40FFFFFF);

  /// Couleur de l'indicateur de position dans un classement.
  static Color forQualification(QualificationStatus status) {
    switch (status) {
      case QualificationStatus.qualified:
        return qualified;
      case QualificationStatus.bestThird:
        return bestThird;
      case QualificationStatus.eliminated:
        return eliminated;
      case QualificationStatus.host:
        return primary;
      case QualificationStatus.none:
        return neutral;
    }
  }

  // ─── Différence de buts ───
  static const Color goalDiffPositive = AfconPalette.greenLight;
  static const Color goalDiffNegative = AfconPalette.red;
  static const Color goalDiffNeutral = AfconPalette.textTertiary;

  static Color forGoalDiff(int diff) {
    if (diff > 0) return goalDiffPositive;
    if (diff < 0) return goalDiffNegative;
    return goalDiffNeutral;
  }

  // ─── Podium ───
  static const Color goldMedal = AfconPalette.gold;
  static const Color silverMedal = AfconPalette.silver;
  static const Color bronzeMedal = AfconPalette.bronze;

  static Color forRank(int rank) {
    switch (rank) {
      case 1:
        return goldMedal;
      case 2:
        return silverMedal;
      case 3:
        return bronzeMedal;
      default:
        return textFaint;
    }
  }

  // ─── Pays hôte ───
  static Color forHost(AfconCountry country) {
    switch (country) {
      case AfconCountry.kenya:
        return AfconPalette.kenya;
      case AfconCountry.uganda:
        return AfconPalette.uganda;
      case AfconCountry.tanzania:
        return AfconPalette.tanzania;
      default:
        return secondary;
    }
  }

  /// Couleur d'accent d'un groupe (A → H) pour les cartes de poule.
  static Color forGroup(int index) {
    const cycle = <Color>[
      AfconPalette.gold,
      AfconPalette.green,
      AfconPalette.red,
      AfconPalette.blue,
      AfconPalette.violet,
      AfconPalette.redLight,
      AfconPalette.greenLight,
      AfconPalette.amber,
    ];
    return cycle[index % cycle.length];
  }

  // ─── Postes de joueurs ───
  static Color forPosition(PlayerPosition position) {
    switch (position) {
      case PlayerPosition.goalkeeper:
        return AfconPalette.amber;
      case PlayerPosition.defender:
        return AfconPalette.blue;
      case PlayerPosition.midfielder:
        return AfconPalette.greenLight;
      case PlayerPosition.forward:
        return AfconPalette.red;
    }
  }

  // ─── Catégories éditoriales ───
  static Color forNewsCategory(String? raw) {
    final c = (raw ?? '').toLowerCase();
    if (c.contains('flash') || c.contains('breaking')) {
      return AfconPalette.red;
    }
    if (c.contains('analyse') || c.contains('tactique')) {
      return AfconPalette.violet;
    }
    if (c.contains('stade') || c.contains('host')) {
      return AfconPalette.greenLight;
    }
    if (c.contains('official') || c.contains('caf')) {
      return AfconPalette.blue;
    }
    if (c.contains('player') || c.contains('joueur')) {
      return AfconPalette.gold;
    }
    return AfconPalette.gold;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌈 DÉGRADÉS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconGradients {
  /// Fond des headers héro (app bar étendues, bannières).
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.dark, AfconPalette.green, AfconPalette.dark],
    stops: [0.0, 0.6, 1.0],
  );

  /// Fond standard des cartes.
  static const LinearGradient card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.cardBg, AfconPalette.surfaceLight],
  );

  /// Carte de match en direct (halo rouge).
  static LinearGradient liveCard = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x1FE30613), AfconPalette.cardBg, AfconPalette.cardBg],
  );

  /// Podium or.
  static const LinearGradient gold = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x47FFB800), AfconPalette.cardBg],
  );

  /// Podium argent.
  static const LinearGradient silver = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x47C9D4E4), AfconPalette.cardBg],
  );

  /// Podium bronze.
  static const LinearGradient bronze = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x47CD7F32), AfconPalette.cardBg],
  );

  /// Overlay de lisibilité sur images (haut transparent → bas sombre).
  static const LinearGradient imageOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Color(0xB80A0E21),
      Color(0xF50A0E21),
    ],
    stops: [0.25, 0.68, 1.0],
  );

  /// Bouton principal (CTA).
  static const LinearGradient cta = LinearGradient(
    colors: [AfconPalette.goldLight, AfconPalette.gold, AfconPalette.goldDark],
  );

  /// Shimmer / skeleton.
  static const List<Color> shimmer = <Color>[
    AfconPalette.cardBg,
    AfconPalette.surface,
    AfconPalette.cardBg,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 COULEURS PAR PAYS HÔTE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconHostColors {
  static const Map<AfconCountry, Color> byCountry = <AfconCountry, Color>{
    AfconCountry.kenya: AfconPalette.kenya,
    AfconCountry.uganda: AfconPalette.uganda,
    AfconCountry.tanzania: AfconPalette.tanzania,
  };

  static Color of(AfconCountry country, {Color fallback = AfconPalette.green}) =>
      byCountry[country] ?? fallback;
}

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ COULEURS PAR STATUT DE MATCH
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconMatchStatusColors {
  static Color of(MatchStatus status) => AfconColors.forStatus(status);

  static Color badgeBackground(MatchStatus status) =>
      of(status).withOpacity(0.16);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 COULEURS PAR PHASE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconStageColors {
  static Color of(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage:
        return AfconPalette.blue;
      case CompetitionStage.roundOf16:
        return AfconPalette.violet;
      case CompetitionStage.quarterFinal:
        return AfconPalette.amber;
      case CompetitionStage.semiFinal:
        return AfconPalette.goldLight;
      case CompetitionStage.thirdPlace:
        return AfconPalette.bronze;
      case CompetitionStage.finalMatch:
        return AfconPalette.gold;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 COULEURS PAR GROUPE (A → H)
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconGroupColors {
  static const List<Color> ordered = <Color>[
    Color(0xFFFFB800), // A — Or
    Color(0xFF006233), // B — Vert
    Color(0xFFE30613), // C — Rouge
    Color(0xFF1E90FF), // D — Bleu
    Color(0xFF9333EA), // E — Violet
    Color(0xFFEF4444), // F — Corail
    Color(0xFF10B981), // G — Émeraude
    Color(0xFFF59E0B), // H — Ambre
  ];

  static Color of(GroupLetter letter) =>
      ordered[letter.index % ordered.length];
}

// ═══════════════════════════════════════════════════════════════════════════
// 👕 COULEURS PAR POSTE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconPositionColors {
  static Color of(PlayerPosition position) => AfconColors.forPosition(position);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏅 COULEURS PODIUM
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconPodiumColors {
  static const Color first = AfconPalette.gold;
  static const Color second = AfconPalette.silver;
  static const Color third = AfconPalette.bronze;

  static Color forRank(int rank) => AfconColors.forRank(rank);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌗 THÈMES MATERIAL 3
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconTheme {
  static const String fontFamily = 'Inter';

  /// Thème sombre par défaut (expérience stade / soirée).
  static ThemeData dark() => _build(Brightness.dark);

  /// Thème clair (lisibilité diurne).
  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: AfconPalette.gold,
      onPrimary: isDark ? AfconPalette.dark : Colors.white,
      secondary: AfconPalette.green,
      onSecondary: Colors.white,
      tertiary: AfconPalette.red,
      surface: isDark ? AfconPalette.cardBg : Colors.white,
      onSurface: isDark ? Colors.white : AfconPalette.dark,
      error: AfconPalette.red,
      onError: Colors.white,
      outline: isDark ? const Color(0x29FFFFFF) : const Color(0xFFD5DAE6),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? AfconColors.background : const Color(0xFFF6F7FB),
      fontFamily: fontFamily,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );

    return base.copyWith(
      // ─── App Bar ───
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AfconColors.background : Colors.white,
        foregroundColor: isDark ? Colors.white : AfconPalette.dark,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: isDark ? Colors.white : AfconPalette.dark,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          fontFamily: fontFamily,
        ),
        iconTheme: IconThemeData(
          color: isDark ? Colors.white : AfconPalette.dark,
        ),
      ),

      // ─── Card (Flutter 3.50+ : CardThemeData) ───
      cardTheme: CardThemeData(
        color: isDark ? AfconColors.card : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AfconRadius.card),
          side: const BorderSide(color: AfconColors.divider),
        ),
        margin: EdgeInsets.zero,
      ),

      // ─── Boutons ───
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AfconPalette.gold,
          foregroundColor: AfconPalette.dark,
          disabledBackgroundColor: isDark ? Colors.white12 : Colors.black12,
          disabledForegroundColor: isDark ? Colors.white38 : Colors.black38,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AfconRadius.button),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            fontFamily: fontFamily,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AfconPalette.gold,
          side: const BorderSide(color: AfconPalette.gold),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AfconRadius.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AfconPalette.gold),
      ),

      // ─── Dialog (Flutter 3.50+ : DialogThemeData) ───
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AfconColors.card : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // ─── Bottom Sheet ───
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AfconColors.background : Colors.white,
        modalBackgroundColor: isDark ? AfconColors.background : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
      ),

      // ─── SnackBar ───
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AfconPalette.surface : AfconPalette.dark,
        contentTextStyle:
            const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AfconRadius.snackbar),
        ),
      ),

      // ─── Inputs ───
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.06)
            : Colors.white,
        hintStyle: TextStyle(
          color: isDark ? AfconColors.textDisabled : const Color(0xFF9AA1B5),
          fontSize: 13,
        ),
        prefixIconColor: AfconPalette.gold,
        suffixIconColor: AfconColors.textFaint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AfconRadius.field),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AfconRadius.field),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AfconRadius.field),
          borderSide:
              const BorderSide(color: AfconPalette.gold, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AfconRadius.field),
          borderSide:
              const BorderSide(color: AfconPalette.red, width: 1.2),
        ),
      ),

      // ─── Chips ───
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark
            ? Colors.white.withOpacity(0.06)
            : const Color(0xFFEDEFF5),
        selectedColor: AfconPalette.gold.withOpacity(0.18),
        labelStyle: TextStyle(
          color: isDark ? Colors.white70 : AfconPalette.dark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AfconRadius.chip),
        ),
      ),

      // ─── Tab Bar (Flutter 3.50+ : TabBarThemeData) ───
      tabBarTheme: TabBarThemeData(
        labelColor: AfconPalette.gold,
        unselectedLabelColor:
            isDark ? Colors.white54 : const Color(0xFF8A90A6),
        indicatorColor: AfconPalette.gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
        dividerColor: Colors.transparent,
      ),

      // ─── Progress Indicator ───
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AfconPalette.gold,
        linearTrackColor: Color(0x12FFFFFF),
      ),

      // ─── Floating Action Button ───
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AfconPalette.red,
        foregroundColor: Colors.white,
      ),

      // ─── Divider ───
      dividerTheme: const DividerThemeData(
        color: AfconColors.divider,
        thickness: 1,
        space: 1,
      ),

      // ─── Icon ───
      iconTheme: const IconThemeData(color: AfconPalette.textSecondary),

      // ─── Text Theme ───
      textTheme: _textTheme(isDark),
    );
  }

  static TextTheme _textTheme(bool isDark) {
    final color = isDark ? Colors.white : AfconPalette.dark;
    final secondary =
        isDark ? AfconColors.textSubtle : const Color(0xFF5B6172);

    return TextTheme(
      displayLarge: TextStyle(
        color: color,
        fontSize: 40,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      displayMedium: TextStyle(
        color: color,
        fontSize: 34,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      displaySmall: TextStyle(
        color: color,
        fontSize: 28,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      headlineMedium: TextStyle(
        color: color,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      headlineSmall: TextStyle(
        color: color,
        fontSize: 19,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      titleLarge: TextStyle(
        color: color,
        fontSize: 17,
        fontWeight: FontWeight.bold,
        fontFamily: fontFamily,
      ),
      titleMedium: TextStyle(
        color: color,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        fontFamily: fontFamily,
      ),
      titleSmall: TextStyle(
        color: color,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: fontFamily,
      ),
      bodyLarge: TextStyle(
        color: color,
        fontSize: 15,
        height: 1.5,
        fontFamily: fontFamily,
      ),
      bodyMedium: TextStyle(
        color: secondary,
        fontSize: 13,
        height: 1.45,
        fontFamily: fontFamily,
      ),
      bodySmall: TextStyle(
        color: secondary,
        fontSize: 11.5,
        height: 1.4,
        fontFamily: fontFamily,
      ),
      labelLarge: TextStyle(
        color: color,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: fontFamily,
      ),
      labelMedium: TextStyle(
        color: secondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        fontFamily: fontFamily,
      ),
      labelSmall: TextStyle(
        color: secondary,
        fontSize: 9.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        fontFamily: fontFamily,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📐 RAYONS CENTRALISÉS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconRadius {
  static const double chip = 16;
  static const double field = 11;
  static const double button = 12;
  static const double card = 14;
  static const double snackbar = 12;
  static const double sheet = 24;
  static const double hero = 18;

  static BorderRadius get cardRadius => BorderRadius.circular(card);
  static BorderRadius get heroRadius => BorderRadius.circular(hero);
  static BorderRadius get sheetRadius =>
      const BorderRadius.vertical(top: Radius.circular(sheet));
}
