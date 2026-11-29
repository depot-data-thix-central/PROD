// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_colors.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🎨 DESIGN SYSTEM CAN 2027 — Source unique de vérité chromatique
// ─ Palette CAF : Or / Vert africain / Rouge passion
// ─ Thème sombre par défaut (lisibilité stade + économie OLED)
// ─ Tokens sémantiques : statut match, pays hôte, position classement
// ─ Dégradés héro & cartes
// ─ Générateur ThemeData Material 3 complet
// ─ Aucune couleur hardcodée dans les pages : tout passe par ici
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE BRUTE
// ═══════════════════════════════════════════════════════════════════════════

/// Valeurs brutes, organisées par famille. Les pages utilisent [AfconColors].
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
    const cycle = [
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
    if (c.contains('flash') || c.contains('breaking')) return red;
    if (c.contains('analyse') || c.contains('tactique')) return violet;
    if (c.contains('stade') || c.contains('host')) return greenLight;
    if (c.contains('official') || c.contains('caf')) return blue;
    if (c.contains('player') || c.contains('joueur')) return gold;
    return gold;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌈 DÉGRADÉS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconGradients {
  /// Fond héro des en-têtes de page.
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.dark, AfconPalette.green, AfconPalette.dark],
    stops: [0.0, 0.6, 1.0],
  );

  /// Carte standard en relief.
  static const LinearGradient card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.cardBg, AfconPalette.surfaceLight],
  );

  /// Bandeau live.
  static LinearGradient liveBanner = LinearGradient(
    colors: [
      AfconPalette.red.withOpacity(0.15),
      AfconPalette.red.withOpacity(0.05),
    ],
  );

  /// Overlay lecture sur image (bas d'image).
  static const LinearGradient imageOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x00000000),
      Color(0xB80A0E21),
      Color(0xF50A0E21),
    ],
    stops: [0.25, 0.68, 1.0],
  );

  /// Dégradé or pour éléments premium (finale, trophée).
  static const LinearGradient goldPremium = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.goldLight, AfconPalette.gold, AfconPalette.goldDark],
  );

  static LinearGradient groupAccent(Color color) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withOpacity(0.22), AfconPalette.cardBg],
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 THÈME MATERIAL 3
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconTheme {
  static const String fontFamily = 'Inter';

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AfconPalette.gold,
      onPrimary: AfconPalette.dark,
      secondary: AfconPalette.green,
      onSecondary: Colors.white,
      tertiary: AfconPalette.red,
      surface: AfconPalette.cardBg,
      onSurface: AfconPalette.textPrimary,
      error: AfconPalette.red,
      onError: Colors.white,
      outline: Color(0x29FFFFFF),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AfconPalette.dark,
      fontFamily: fontFamily,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AfconPalette.dark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      cardTheme: CardTheme(
        color: AfconPalette.cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0x14FFFFFF)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x14FFFFFF),
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AfconPalette.textSecondary),
      textTheme: base.textTheme.apply(
        bodyColor: AfconPalette.textPrimary,
        displayColor: AfconPalette.textPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AfconPalette.surface,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AfconPalette.dark,
        modalBackgroundColor: AfconPalette.dark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: AfconPalette.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AfconPalette.surface,
        selectedColor: AfconPalette.gold.withOpacity(0.2),
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
        side: const BorderSide(color: Color(0x24FFFFFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        hintStyle: const TextStyle(color: AfconPalette.textDisabled),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AfconPalette.gold, width: 1.3),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AfconPalette.gold,
          foregroundColor: AfconPalette.dark,
          disabledBackgroundColor: Colors.white12,
          disabledForegroundColor: AfconPalette.textDisabled,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AfconPalette.gold,
          side: const BorderSide(color: AfconPalette.gold),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AfconPalette.gold),
      ),
      tabBarTheme: const TabBarTheme(
        labelColor: AfconPalette.gold,
        unselectedLabelColor: AfconPalette.textTertiary,
        indicatorColor: AfconPalette.gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AfconPalette.gold),
      refreshIndicatorTheme:
          const RefreshIndicatorThemeData(color: AfconPalette.gold),
    );
  }
}
