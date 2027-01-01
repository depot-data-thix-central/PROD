// lib/presentation/discovery/discovery_widgets/discovery_tokens.dart
// THIX DISCOVERY — Design System « BLEU SAPHIR PRO »
// Light Premium · Glassmorphism · Soft UI · Editorial · Dynamic Accent Colors.
// Palette signature : Bleu Saphir #1D4ED8 / #3B82F6 / #93C5FD sur blanc frais #F6F8FB.
// Accents catégories conservés (cahier §3.1) : formation bleu doux, opps violet,
// événements orange, investissement bleu sauge, bourses or doux.
// Mode clair ET sombre supportés. Vert conservé UNIQUEMENT en sémantique (succès).
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../discovery_models/discovery_item.dart';

class Dsc {
  Dsc._();

  // ─── Palette principale (bleu saphir pro) ───
  static const Color white = Color(0xFFFFFFFF);
  static const Color ivory = Color(0xFFF6F8FB);   // fond clair frais
  static const Color forest = Color(0xFF1D4ED8);  // signature = bleu saphir (nom conservé)
  static const Color sage = Color(0xFF93C5FD);    // accent clair sur foncé / done
  static const Color accentSoft = Color(0xFF3B82F6);
  static const Color graphite = Color(0xFF1E293B); // texte principal clair
  static const Color softGrey = Color(0xFFEEF2F7);
  static const Color borderGrey = Color(0xFFE3E8F0);
  static const Color danger = Color(0xFFDC2626);
  static const Color live = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A); // sémantique uniquement (online/succès)

  // ─── Accents par catégorie (dynamic accent colors) ───
  static const Color learnBg = Color(0xFFDCEBFA), learnFg = Color(0xFF1D4ED8); // Formation
  static const Color oppBg = Color(0xFFEAE2FA), oppFg = Color(0xFF6D28D9);     // Opportunités
  static const Color eventBg = Color(0xFFFCE8D5), eventFg = Color(0xFFB45309); // Événements/challenges
  static const Color investBg = Color(0xFFDCE7FB), investFg = Color(0xFF1D4ED8); // Investissement
  static const Color goldBg = Color(0xFFF5E8B8), goldFg = Color(0xFF92600A);   // Bourses/programmes

  // ─── Dégradé signature (aligné Ent.brandGradient) ───
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  // ─── Rayons (cahier : cartes 16–22, boutons 12–16) ───
  static const double rCard = 20, rBtn = 14, rChip = 10;

  // ─── Surfaces adaptatives clair / sombre ───
  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) => isDark(c) ? const Color(0xFF0B1220) : ivory;
  static Color card(BuildContext c) => isDark(c) ? const Color(0xFF141C2F) : white;
  static Color textMain(BuildContext c) => isDark(c) ? const Color(0xFFF1F5F9) : graphite;
  static Color textSub(BuildContext c) => isDark(c) ? const Color(0xFF94A3B8) : const Color(0xFF5B6472);
  static Color border(BuildContext c) =>
      isDark(c) ? Colors.white.withValues(alpha: 0.08) : borderGrey;
  static Color chipBg(BuildContext c) => isDark(c) ? const Color(0xFF1E293B) : softGrey;

  static List<BoxShadow> shadow(BuildContext c) => [
    BoxShadow(color: forest.withValues(alpha: isDark(c) ? 0.35 : 0.06), blurRadius: 16, offset: const Offset(0, 4)),
  ];

  // ─── Métadonnées par kind (badge catégorie) ───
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

  // ─── Titres de sections (page Découvrir + bandes du fil) ───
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
    DiscoveryKind.deal => (title: 'Bons plans', subtitle: "Offres vérifiées d'entreprises"),
  };
}

// ════════════════════════════════════════════════════════════════
// GLASSMORPHISM — surfaces translucides (headers, menus, overlays)
// Jamais sur les cartes de texte : lisibilité garantie.
// ════════════════════════════════════════════════════════════════
class DscGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  const DscGlass({super.key, required this.child, this.radius = 22, this.padding});
  @override
  Widget build(BuildContext context) {
    final dark = Dsc.isDark(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (dark ? const Color(0xFF141C2F) : Colors.white).withValues(alpha: dark ? 0.86 : 0.80),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: dark ? Colors.white.withValues(alpha: 0.09) : Colors.white.withValues(alpha: 0.9),
              width: 1,
            ),
            boxShadow: Dsc.shadow(context),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// MICRO-INTERACTION pressable (180 ms + feedback tactile)
// ════════════════════════════════════════════════════════════════
class DscPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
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
    onTapUp: (_) {
      setState(() => _down = false);
      HapticFeedback.selectionClick();
      widget.onTap?.call();
    },
    child: AnimatedScale(
      scale: _down ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

// ════════════════════════════════════════════════════════════════
// BOUTON doux — UN SEUL (height paramétrable : 38 cartes / 30–32 tuiles)
// États : normal · busy (spinner) · done (check sage) · disabled
// ════════════════════════════════════════════════════════════════
class DscBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary, busy, done, disabled;
  final IconData? icon;
  final double height;
  const DscBtn({
    super.key,
    required this.label,
    this.onTap,
    this.primary = true,
    this.busy = false,
    this.done = false,
    this.disabled = false,
    this.icon,
    this.height = 38,
  });
  @override
  Widget build(BuildContext context) {
    final off = disabled || done || busy;
    final dark = Dsc.isDark(context);
    final darkPrimary = dark && primary && !done;
    final fg = done
        ? (dark ? Dsc.sage : Dsc.forest)
        : (primary ? Colors.white : (dark ? Dsc.sage : Dsc.forest));
    final bg = done
        ? Dsc.sage.withValues(alpha: dark ? 0.18 : 0.35)
        : (primary ? Dsc.forest : Colors.transparent);
    return GestureDetector(
      onTap: off ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: darkPrimary ? Dsc.forest.withValues(alpha: 0.28) : bg,
          borderRadius: BorderRadius.circular(Dsc.rBtn),
          border: primary && !done ? null : Border.all(color: Dsc.border(context)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          if (busy)
            SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: darkPrimary ? Dsc.sage : fg))
          else if (done)
            Icon(Icons.check_circle_rounded, size: 14, color: dark ? Dsc.sage : Dsc.forest)
          else if (icon != null)
            Icon(icon, size: 14, color: darkPrimary ? Dsc.sage : fg),
          if (icon != null || busy || done) const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: darkPrimary ? Dsc.sage : fg))),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// CHIP discret + BADGE CATÉGORIE + VÉRIFIÉ + DEADLINE
// ════════════════════════════════════════════════════════════════
class DscChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? bg, fg;
  const DscChip({super.key, required this.icon, required this.text, this.bg, this.fg});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(color: bg ?? Dsc.chipBg(context), borderRadius: BorderRadius.circular(Dsc.rChip)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 10, color: fg ?? Dsc.textSub(context)),
      const SizedBox(width: 3),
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
    return DscChip(icon: m.icon, text: m.label,
      bg: m.bg.withValues(alpha: Dsc.isDark(context) ? 0.20 : 1), fg: m.fg);
  }
}

/// Badge vérifié : affiché UNIQUEMENT si la donnée serveur est vraie.
class DscVerified extends StatelessWidget {
  const DscVerified({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(left: 3),
    child: Icon(Icons.verified_rounded, size: 13, color: Dsc.forest),
  );
}

/// Étiquette deadline dynamique : jamais « ouvert » si expiré.
class DscDeadline extends StatelessWidget {
  final DateTime? deadline;
  const DscDeadline({super.key, this.deadline});
  @override
  Widget build(BuildContext context) {
    if (deadline == null) return const SizedBox.shrink();
    final d = deadline!.difference(DateTime.now());
    if (d.isNegative) return DscChip(icon: Icons.event_busy_rounded, text: 'Clôturé',
      bg: Dsc.live.withValues(alpha: 0.10), fg: Dsc.live);
    if (d.inHours < 24) return DscChip(icon: Icons.timer_rounded, text: 'Clôture dans ${d.inHours} h',
      bg: Dsc.eventBg, fg: Dsc.eventFg);
    if (d.inDays <= 3) return DscChip(icon: Icons.timer_rounded, text: 'Clôture dans ${d.inDays} j',
      bg: Dsc.eventBg, fg: Dsc.eventFg);
    return DscChip(icon: Icons.event_available_rounded, text: 'Ouvert · ${deadline!.day}/${deadline!.month}',
      bg: Dsc.investBg, fg: Dsc.investFg);
  }
}

// ════════════════════════════════════════════════════════════════
// SHELLS pour Bottom Sheets (poignée + coquille arrondie)
// ════════════════════════════════════════════════════════════════
class DscHandle extends StatelessWidget {
  const DscHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36, height: 4,
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      decoration: BoxDecoration(
        color: Dsc.textSub(context).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );
}

class DscSheetShell extends StatelessWidget {
  final Widget child;
  const DscSheetShell({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Dsc.card(context),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      boxShadow: Dsc.shadow(context),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
