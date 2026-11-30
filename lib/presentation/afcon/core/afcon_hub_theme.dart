// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/core/afcon_hub_theme.dart
// 🎨 HUB CAN 2027 — Palette claire (maquette THIX HUB) + source de vérité dates
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

/// 🗓️ SOURCE UNIQUE DE VÉRITÉ — aligne MatchSchedulePage & l'ancienne home dessus.
abstract final class AfconTournament {
  static final DateTime start = DateTime(2027, 7, 1);
  static final DateTime end = DateTime(2027, 7, 19);
  static const String edition = 'AFCON 2027';
  static const String slogan = 'PAMOJA';
  static const String tagline = 'Unis par le football, unis par l\'Afrique';
  static const String datesLabel = '1er – 19 Juillet 2027';
  static const String subtitle = '3 Pays • 1 Passion';
  static const String timeZone = 'EAT';
}

abstract final class AfconHub {
  // ─── Header / hero ───
  static const Color navy = Color(0xFF0A1F44);
  static const Color navyDeep = Color(0xFF071530);
  static const Color navyCard = Color(0xFF0C2450);
  static const Color gold = Color(0xFFFFC93C);
  static const Color goldDeep = Color(0xFFFFB300);

  // ─── Surfaces claires ───
  static const Color background = Color(0xFFF4F6FB);
  static const Color card = Colors.white;
  static const Color outline = Color(0xFFE6EAF2);

  // ─── Texte ───
  static const Color textDark = Color(0xFF12203F);
  static const Color textMuted = Color(0xFF6B7590);
  static const Color textFaint = Color(0xFF9AA3B8);

  // ─── Accents ───
  static const Color sosRed = Color(0xFFFF2D4D);
  static const Color liveRed = Color(0xFFE30613);
  static const Color blue = Color(0xFF2F80ED);
  static const Color success = Color(0xFF27AE60);

  // ─── Bandeau alerte ───
  static const Color alertText = Color(0xFF5B4300);
  static const Color alertButton = Color(0xFF7A4F01);

  // ─── Fan Zone ───
  static const Color fanViolet1 = Color(0xFF4C1D95);
  static const Color fanViolet2 = Color(0xFF7C3AED);
  static const Color fanViolet3 = Color(0xFF9D5CF6);

  // ─── Tuiles services (fond pastel / icône) ───
  static const Color tileBlue = Color(0xFFE3EDFF);
  static const Color tileMint = Color(0xFFDFF5EC);
  static const Color tileCream = Color(0xFFFFF0DC);
  static const Color tileGreen = Color(0xFFE4F6E4);
  static const Color tileRed = Color(0xFFFFE3E3);
  static const Color tileYellow = Color(0xFFFFF4D6);
  static const Color tilePurple = Color(0xFFEDE7FB);
  static const Color tileSky = Color(0xFFE0F0FF);

  static const Color iconBlue = Color(0xFF2F80ED);
  static const Color iconTeal = Color(0xFF12A594);
  static const Color iconOrange = Color(0xFFF2994A);
  static const Color iconGreen = Color(0xFF27AE60);
  static const Color iconRed = Color(0xFFEB3B3B);
  static const Color iconBrown = Color(0xFFB7791F);
  static const Color iconPurple = Color(0xFF8B5CF6);

  // ─── Dégradés ───
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyDeep, Color(0xFF0E2C5C), navyDeep],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient alert = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD75E), goldDeep],
  );

  static const LinearGradient fanZone = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [fanViolet1, fanViolet2, fanViolet3],
  );

  static BoxDecoration cardDecoration({double radius = 20}) => BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: outline),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14101828),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      );
}
