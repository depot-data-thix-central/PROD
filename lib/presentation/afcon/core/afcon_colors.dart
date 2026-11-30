// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/core/afcon_colors.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🎨 DESIGN SYSTEM CAN 2027 — Source unique de vérité chromatique
// ─ Palette CAF : Or / Vert africain / Rouge passion
// ─ Thème sombre par défaut
// ─ Dégradés héro & cartes
// ─ Générateur ThemeData Material 3 complet
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../widgets/team_flag_chip.dart' show QualificationStatus;
import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE BRUTE
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconPalette {
  static const Color gold = Color(0xFFFFB800);
  static const Color goldLight = Color(0xFFFFD75E);
  static const Color goldDark = Color(0xFFCC9300);
  static const Color green = Color(0xFF006233);
  static const Color greenLight = Color(0xFF00A86B);
  static const Color greenDark = Color(0xFF004225);
  static const Color red = Color(0xFFE30613);
  static const Color redLight = Color(0xFFFF6B6B);
  static const Color redDark = Color(0xFFB8050F);

  static const Color dark = Color(0xFF0A0E21);
  static const Color darkAlt = Color(0xFF0E1230);
  static const Color cardBg = Color(0xFF1A1F3A);
  static const Color surface = Color(0xFF232A4D);
  static const Color surfaceLight = Color(0xFF2D3561);

  static const Color blue = Color(0xFF2E9BFF);
  static const Color violet = Color(0xFF9333EA);
  static const Color teal = Color(0xFF14B8A6);
  static const Color amber = Color(0xFFF59E0B);

  static const Color silver = Color(0xFFC9D4E4);
  static const Color bronze = Color(0xFFCD7F32);

  static const Color kenya = Color(0xFF006600);
  static const Color uganda = Color(0xFFFCDC04);
  static const Color tanzania = Color(0xFF1EB53A);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF);
  static const Color textTertiary = Color(0x80FFFFFF);
  static const Color textDisabled = Color(0x40FFFFFF);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 ACCESSEURS SÉMANTIQUES
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconColors {
  static const Color primary = AfconPalette.gold;
  static const Color secondary = AfconPalette.green;
  static const Color accent = AfconPalette.red;

  static const Color background = AfconPalette.dark;
  static const Color backgroundAlt = AfconPalette.darkAlt;
  static const Color card = AfconPalette.cardBg;
  static const Color surface = AfconPalette.surface;
  static const Color surfaceLight = AfconPalette.surfaceLight;
  static const Color divider = Color(0x14FFFFFF);

  static const Color text = AfconPalette.textPrimary;
  static const Color textSubtle = AfconPalette.textSecondary;
  static const Color textFaint = AfconPalette.textTertiary;
  static const Color textDisabled = AfconPalette.textDisabled;

  static const Color live = AfconPalette.red;
  static const Color upcoming = AfconPalette.gold;
  static const Color finished = AfconPalette.greenLight;
  static const Color postponed = AfconPalette.amber;
  static const Color cancelled = AfconPalette.textDisabled;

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

  static const Color success = AfconPalette.greenLight;
  static const Color error = AfconPalette.red;
  static const Color warning = AfconPalette.amber;
  static const Color info = AfconPalette.blue;

  static const Color qualified = AfconPalette.greenLight;
  static const Color bestThird = AfconPalette.gold;
  static const Color eliminated = AfconPalette.red;
  static const Color host = AfconPalette.gold;

  static const Color goalDiffPositive = AfconPalette.greenLight;
  static const Color goalDiffNegative = AfconPalette.red;
  static const Color goalDiffNeutral = AfconPalette.textTertiary;

  static Color forGoalDiff(int diff) {
    if (diff > 0) return goalDiffPositive;
    if (diff < 0) return goalDiffNegative;
    return goalDiffNeutral;
  }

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

  static Color forGroup(int index) {
    return AfconGroupColors.ordered[index % AfconGroupColors.ordered.length];
  }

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

  static Color forNewsCategory(String? raw) {
    final c = (raw ?? '').toLowerCase();
    if (c.contains('flash') || c.contains('breaking')) return AfconPalette.red;
    if (c.contains('analyse') || c.contains('tactique')) return AfconPalette.violet;
    if (c.contains('stade') || c.contains('host')) return AfconPalette.greenLight;
    if (c.contains('official') || c.contains('caf')) return AfconPalette.blue;
    if (c.contains('player') || c.contains('joueur')) return AfconPalette.gold;
    return AfconPalette.gold;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌈 DÉGRADÉS
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconGradients {
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.dark, AfconPalette.green, AfconPalette.dark],
    stops: [0.0, 0.6, 1.0],
  );

  static const LinearGradient card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AfconPalette.cardBg, AfconPalette.surfaceLight],
  );

  static LinearGradient liveBanner = LinearGradient(
    colors: [
      AfconPalette.red.withOpacity(0.15),
      AfconPalette.red.withOpacity(0.05),
    ],
  );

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
    );
  }
}
