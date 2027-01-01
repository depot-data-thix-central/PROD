// lib/presentation/network/ent_kit.dart
// Tokens design THIX « Fusion Premium » — partagés entre la home et le mix intelligent.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:thix_id/l10n/app_localizations.dart';

class Ent {
  Ent._();
  static const Color green = Color(0xFF2563EB);      // ✅ Bleu saphir (nom conservé)
  static const Color greenDeep = Color(0xFF1D4ED8);
  static const Color greenSoft = Color(0xFF60A5FA);
  static const Color greenPale = Color(0xFFDBEAFE);
  static const Color ink = Color(0xFF0A0A0B);
  static const Color inkSoft = Color(0xFF1F2023);
  static const Color zinc = Color(0xFF6B7280);
  static const Color zincLight = Color(0xFF9CA3AF);
  static const Color mist = Color(0xFFE5E7EB);
  static const Color live = Color(0xFFE5484D);
  static const Color success = Color(0xFF16A34A);    // ✅ vert sémantique (online/succès) uniquement
  static const Color gold = Color(0xFFF59E0B);
  static const Color goldDeep = Color(0xFFB54708);
  static const Color blue = green;
  static const Color blueDeep = greenDeep;
  static const Color rose = Color(0xFFFBE9EC);
  static const Color mint = Color(0xFFE5F6EB);
  static const Color amber = Color(0xFFFDF3E0);
  static const Color lilas = Color(0xFFF3E8FF);
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;
  static List<BoxShadow> shadow(Color base, {double a = 0.05, double blur = 12, double y = 3}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];
  static Color surface(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? const Color(0xFF0E0F11) : const Color(0xFFF6F8FB);
  static Color card(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? const Color(0xFF17181C) : Colors.white;
  static Color textMain(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? const Color(0xFFF5F6F7) : ink;
  static Color textSecondary(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? zincLight : zinc;
  static Color hairline(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE3E8F0);
  static const Gradient storyRing = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
}

/// Helper i18n public (équivalent du `_t` privé de la home).
String tr(AppLocalizations l10n, String key, String fb, {List<String>? args}) {
  final v = l10n.t(key, args: args);
  return (v.isEmpty || v == key) ? fb : v;
}
