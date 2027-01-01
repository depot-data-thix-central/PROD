// THIX PREMIUM LIGHT — Glassmorphism · Editorial · Soft UI.
// Indépendant de Ent (aucun token existant modifié). Clair + sombre.
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../discovery_models/discovery_item.dart';

class Dsc {
  Dsc._();
  // Palette principale (cahier §3.1)
  static const Color white = Color(0xFFFFFFFF);
  static const Color ivory = Color(0xFFF7F8F5);
  static const Color forest = Color(0xFF153F32);
  static const Color sage = Color(0xFFA8C9B5);
  static const Color graphite = Color(0xFF252B29);
  static const Color softGrey = Color(0xFFEFF1EF);
  static const Color borderGrey = Color(0xFFE5E9E6);
  static const Color danger = Color(0xFFC2410C);
  static const Color live = Color(0xFFDC2626);

  // Accents par catégorie (dynamic accent colors)
  static const Color learnBg = Color(0xFFDCEBFA), learnFg = Color(0xFF1D4ED8);
  static const Color oppBg = Color(0xFFEAE2FA), oppFg = Color(0xFF6D28D9);
  static const Color eventBg = Color(0xFFFCE8D5), eventFg = Color(0xFFB45309);
  static const Color investBg = Color(0xFFDCEBE2), investFg = Color(0xFF15803D);
  static const Color goldBg = Color(0xFFF5E8B8), goldFg = Color(0xFF92600A);

  static const double rCard = 20, rBtn = 14, rChip = 10;

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) => isDark(c) ? const Color(0xFF101613) : ivory;
  static Color card(BuildContext c) => isDark(c) ? const Color(0xFF18211D) : white;
  static Color textMain(BuildContext c) => isDark(c) ? const Color(0xFFF2F5F3) : graphite;
  static Color textSub(BuildContext c) => isDark(c) ? const Color(0xFF9DB4A8) : const Color(0xFF5C6660);
  static Color border(BuildContext c) => isDark(c) ? Colors.white.withValues(alpha: 0.08) : borderGrey;
  static Color chipBg(BuildContext c) => isDark(c) ? const Color(0xFF212B26) : softGrey;

  static List<BoxShadow> shadow(BuildContext c) => [
    BoxShadow(color: forest.withValues(alpha: isDark(c) ? 0.40 : 0.06), blurRadius: 16, offset: const Offset(0, 4)),
  ];

  static ({Color bg, Color fg, IconData icon, String label}) kindMeta(DiscoveryKind k) => switch (k) {
    DiscoveryKind.learning => (bg: learnBg, fg: learnFg, icon: Icons.school_rounded, label: 'Formation'),
    DiscoveryKind.people => (bg: investBg, fg: forest, icon: Icons.person_add_alt_1_rounded, label: 'Suggestion'),
    DiscoveryKind.talent => (bg: investBg, fg: investFg, icon: Icons.workspace_premium_rounded, label: 'Talent'),
    DiscoveryKind.project => (bg: oppBg, fg: oppFg, icon: Icons.rocket_launch_rounded, label: 'Projet'),
    DiscoveryKind.investor => (bg: investBg, fg: investFg, icon: Icons.account_balance_rounded, label: 'Investisseur'),
    DiscoveryKind.program => (bg: goldBg, fg: goldFg, icon: Icons.card_membership_rounded, label: 'Programme'),
    DiscoveryKind.competition => (bg: eventBg, fg: eventFg, icon: Icons.emoji_events_rounded, label: 'Concours'),
    DiscoveryKind.mentor => (bg: learnBg, fg: learnFg, icon: Icons.psychology_rounded, label: 'Mentor'),
    DiscoveryKind.partnership => (bg: oppBg, fg: oppFg, icon: Icons.handshake_rounded, label: 'Partenariat'),
    DiscoveryKind.mission => (bg: investBg, fg: investFg, icon: Icons.volunteer_activism_rounded, label: 'Mission'),
    DiscoveryKind.question => (bg: learnBg, fg: learnFg, icon: Icons.help_center_rounded, label: 'Question'),
    DiscoveryKind.newMember => (bg: investBg, fg: forest, icon: Icons.waving_hand_rounded, label: 'Nouveau'),
    DiscoveryKind.challenge => (bg: eventBg, fg: eventFg, icon: Icons.flag_rounded, label: 'Défi'),
    DiscoveryKind.local => (bg: investBg, fg: investFg, icon: Icons.place_rounded, label: 'Local'),
    DiscoveryKind.collection => (bg: goldBg, fg: goldFg, icon: Icons.collections_bookmark_rounded, label: 'Collection'),
    DiscoveryKind.deal => (bg: eventBg, fg: eventFg, icon: Icons.local_offer_rounded, label: 'Bon plan'),
  };

  static ({String title, String subtitle}) sectionMeta(DiscoveryKind k) => switch (k) {
    DiscoveryKind.learning => (title: 'Formations à la une', subtitle: 'Développez vos compétences'),
    DiscoveryKind.people => (title: 'Personnes que vous connaissez peut-être', subtitle: 'Élargissez votre réseau'),
    DiscoveryKind.talent => (title: 'Talents à découvrir', subtitle: 'Des compétences près de vous'),
    DiscoveryKind.project => (title: 'Projets cherchant des collaborateurs', subtitle: 'Rejoignez une aventure'),
    DiscoveryKind.program => (title: 'Bourses & programmes', subtitle: 'Financements et accompagnement'),
    DiscoveryKind.competition => (title: 'Concours & challenges', subtitle: 'Mesurez-vous aux meilleurs'),
    DiscoveryKind.investor => (title: 'Investisseurs à découvrir', subtitle: 'Partenaires financiers'),
    DiscoveryKind.mentor => (title: 'Mentors recommandés', subtitle: 'Un accompagnement personnalisé'),
    DiscoveryKind.partnership => (title: 'Appels à partenariat', subtitle: 'Collaborez entre organisations'),
    DiscoveryKind.mission => (title: 'Initiatives communautaires', subtitle: 'Agissez près de chez vous'),
    DiscoveryKind.question => (title: 'Questions de la communauté', subtitle: 'Partagez vos connaissances'),
    DiscoveryKind.newMember => (title: 'Nouveaux membres', subtitle: 'Souhaitez-leur bienvenue'),
    DiscoveryKind.challenge => (title: 'Défis de la semaine', subtitle: 'Progressez chaque semaine'),
    DiscoveryKind.local => (title: 'Découverte locale', subtitle: 'Autour de vous'),
    DiscoveryKind.collection => (title: 'Collections populaires', subtitle: 'Ressources sélectionnées'),
    DiscoveryKind.deal => (title: 'Bons plans', subtitle: 'Offres vérifiées d\'entreprises'),
  };
}

String dscT(BuildContext c, String key, String fb) {
  // Réutilise le système l10n existant sans le modifier.
  try {
    final l = Localizations.of<dynamic>(c, dynamic);
    final v = l?.t(key);
    if (v is String && v.isNotEmpty && v != key) return v;
  } catch (_) {}
  return fb;
}

// ─── Glassmorphism (menus, panneaux, overlays — PAS les cartes de texte) ───
class DscBtn extends StatelessWidget {
  final String label; final VoidCallback? onTap;
  final bool primary, busy, done, disabled; final IconData? icon;
  final double height; // ✅ nouveau (tuiles du fil = 32)
  const DscBtn({super.key, required this.label, this.onTap, this.primary = true, this.busy = false, this.done = false, this.disabled = false, this.icon, this.height = 38});
  @override
  Widget build(BuildContext context) {
    final off = disabled || done || busy;
    final bg = done ? Dsc.sage.withValues(alpha: 0.35) : (primary ? Dsc.forest : Colors.transparent);
    final fg = done ? Dsc.forest : (primary ? Colors.white : Dsc.forest);
    return GestureDetector(
      onTap: off ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height, padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Dsc.isDark(context) && primary && !done ? Dsc.sage.withValues(alpha: 0.22) : bg,
          borderRadius: BorderRadius.circular(Dsc.rBtn),
          border: primary && !done ? null : Border.all(color: Dsc.border(context)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          if (busy) SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: primary ? Dsc.sage : Dsc.forest))
          else if (done) const Icon(Icons.check_circle_rounded, size: 14, color: Dsc.forest)
          else if (icon != null) Icon(icon, size: 14, color: Dsc.isDark(context) && primary ? Dsc.sage : fg),
          if (icon != null || busy || done) const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Dsc.isDark(context) && primary && !done ? Dsc.sage : fg))),
        ]),
      ),
    );
  }
}
// ─── Micro-interaction pressable (180 ms, feedback tactile) ───
class DscPressable extends StatefulWidget {
  final Widget child; final VoidCallback? onTap;
  const DscPressable({super.key, required this.child, this.onTap});
  @override
  State<DscPressable> createState() => _DscPressableState();
}
class _DscPressableState extends State<DscPressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapCancel: () => setState(() => _down = false),
    onTapUp: (_) { setState(() => _down = false); HapticFeedback.selectionClick(); widget.onTap?.call(); },
    child: AnimatedScale(scale: _down ? 0.975 : 1.0, duration: const Duration(milliseconds: 180), curve: Curves.easeOut, child: widget.child),
  );
}

// ─── Boutons doux avec état busy / done (jamais de faux succès) ───
class DscBtn extends StatelessWidget {
  final String label; final VoidCallback? onTap;
  final bool primary, busy, done, disabled; final IconData? icon;
  const DscBtn({super.key, required this.label, this.onTap, this.primary = true, this.busy = false, this.done = false, this.disabled = false, this.icon});
  @override
  Widget build(BuildContext context) {
    final off = disabled || done || busy;
    final bg = done ? Dsc.sage.withValues(alpha: 0.35) : (primary ? Dsc.forest : Colors.transparent);
    final fg = done ? Dsc.forest : (primary ? Colors.white : Dsc.forest);
    return GestureDetector(
      onTap: off ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 38, padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Dsc.isDark(context) && primary && !done ? Dsc.sage.withValues(alpha: 0.22) : bg,
          borderRadius: BorderRadius.circular(Dsc.rBtn),
          border: primary && !done ? null : Border.all(color: Dsc.border(context)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          if (busy) const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: Dsc.sage))
          else if (done) const Icon(Icons.check_circle_rounded, size: 14, color: Dsc.forest)
          else if (icon != null) Icon(icon, size: 14, color: Dsc.isDark(context) && primary ? Dsc.sage : fg),
          const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Dsc.isDark(context) && primary && !done ? Dsc.sage : fg))),
        ]),
      ),
    );
  }
}

class DscChip extends StatelessWidget {
  final IconData icon; final String text; final Color? bg, fg;
  const DscChip({super.key, required this.icon, required this.text, this.bg, this.fg});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(color: bg ?? Dsc.chipBg(context), borderRadius: BorderRadius.circular(Dsc.rChip)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 10, color: fg ?? Dsc.textSub(context)), const SizedBox(width: 3),
      Text(text, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: fg ?? Dsc.textSub(context))),
    ]),
  );
}

class DscCatBadge extends StatelessWidget {
  final DiscoveryKind kind;
  const DscCatBadge({super.key, required this.kind});
  @override
  Widget build(BuildContext context) {
    final m = Dsc.kindMeta(kind);
    return DscChip(icon: m.icon, text: m.label, bg: m.bg.withValues(alpha: Dsc.isDark(context) ? 0.20 : 1), fg: m.fg);
  }
}

// Badge vérifié : UNIQUEMENT si la donnée est vraie (jamais inventé)
class DscVerified extends StatelessWidget {
  const DscVerified({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(left: 3),
    child: Icon(Icons.verified_rounded, size: 13, color: Dsc.forest),
  );
}

class DscDeadline extends StatelessWidget {
  final DateTime? deadline;
  const DscDeadline({super.key, this.deadline});
  @override
  Widget build(BuildContext context) {
    if (deadline == null) return const SizedBox.shrink();
    final d = deadline!.difference(DateTime.now());
    if (d.isNegative) return DscChip(icon: Icons.event_busy_rounded, text: 'Clôturé', bg: Dsc.live.withValues(alpha: 0.10), fg: Dsc.live);
    if (d.inHours < 24) return DscChip(icon: Icons.timer_rounded, text: 'Clôture dans ${d.inHours} h', bg: Dsc.eventBg, fg: Dsc.eventFg);
    if (d.inDays <= 3) return DscChip(icon: Icons.timer_rounded, text: 'Clôture dans ${d.inDays} j', bg: Dsc.eventBg, fg: Dsc.eventFg);
    return DscChip(icon: Icons.event_available_rounded, text: 'Ouvert · ${deadline!.day}/${deadline!.month}', bg: Dsc.investBg, fg: Dsc.investFg);
  }
}

class DscHandle extends StatelessWidget {
  const DscHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(child: Container(
    width: 36, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 6),
    decoration: BoxDecoration(color: Dsc.textSub(context).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4))));
}

class DscSheetShell extends StatelessWidget {
  final Widget child;
  const DscSheetShell({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Dsc.card(context), borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), boxShadow: Dsc.shadow(context)),
    clipBehavior: Clip.antiAlias, child: child);
}
