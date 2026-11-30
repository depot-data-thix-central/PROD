// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/core/afcon_light_theme.dart
// 🎨 CHARTE CLAIRE PRO « MATCHS & CALENDRIER » (maquettes thix Hub)
// ─ Fond blanc bleuté, cartes blanches + ombre douce, headers navy,
//   pills bleu roi, accents or, tuiles pastel
// ─ Widgets partagés : carte, header navy, segmented, tuile service, anneau stat
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

abstract final class AfconLight {
  // ─── Surfaces ───
  static const Color background = Color(0xFFF4F7FE);
  static const Color card = Colors.white;
  static const Color outline = Color(0xFFE6EAF2);

  // ─── Marque ───
  static const Color navy = Color(0xFF0A1F44);
  static const Color navyDeep = Color(0xFF071530);
  static const Color royal = Color(0xFF1E56D6);
  static const Color royalDeep = Color(0xFF123C9B);
  static const Color gold = Color(0xFFFFC93C);
  static const Color goldDeep = Color(0xFFFFB300);

  // ─── Texte ───
  static const Color textDark = Color(0xFF12203F);
  static const Color muted = Color(0xFF6B7590);
  static const Color faint = Color(0xFF9AA3B8);

  // ─── Sémantique ───
  static const Color liveRed = Color(0xFFE30613);
  static const Color success = Color(0xFF27AE60);
  static const Color amber = Color(0xFFF59E0B);
  static const Color violet = Color(0xFF8B5CF6);

  // ─── Teintes tuiles / lignes ───
  static const Color sky = Color(0xFFE3EDFF);
  static const Color mint = Color(0xFFDFF5EC);
  static const Color cream = Color(0xFFFFF0DC);
  static const Color yellowTint = Color(0xFFFFF4D6);
  static const Color redTint = Color(0xFFFFE3E3);
  static const Color purpleTint = Color(0xFFEDE7FB);

  // ─── Dégradés ───
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyDeep, royalDeep, navyDeep],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient goldPill = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [gold, goldDeep],
  );

  // ─── Rayons & ombres ───
  static const double rCard = 18;
  static const double rTile = 16;
  static const double rChip = 12;
  static const double rPill = 999;

  static List<BoxShadow> get softShadow => const [
        BoxShadow(
          color: Color(0x14101828),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ];

  static BoxDecoration cardDecoration({double radius = rCard}) => BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: outline),
        boxShadow: softShadow,
      );

  // ─── Typographie ───
  static const String fontFamily = 'Inter';

  static const TextStyle heroTitle = TextStyle(
      color: Colors.white,
      fontSize: 26,
      fontWeight: FontWeight.bold,
      fontFamily: fontFamily);
  static const TextStyle appBarTitle = TextStyle(
      color: navy,
      fontSize: 18,
      fontWeight: FontWeight.bold,
      fontFamily: fontFamily);
  static const TextStyle sectionTitle = TextStyle(
      color: navy,
      fontSize: 16,
      fontWeight: FontWeight.bold,
      fontFamily: fontFamily);
  static const TextStyle cardTitle = TextStyle(
      color: textDark,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily);
  static const TextStyle body = TextStyle(
      color: muted, fontSize: 13, height: 1.45, fontFamily: fontFamily);
  static const TextStyle caption =
      TextStyle(color: faint, fontSize: 11, fontFamily: fontFamily);
  static const TextStyle badge = TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.6,
      fontFamily: fontFamily);
  static const TextStyle score = TextStyle(
      color: navy,
      fontSize: 26,
      fontWeight: FontWeight.bold,
      fontFamily: fontFamily);
  static const TextStyle time = TextStyle(
      color: navy,
      fontSize: 17,
      fontWeight: FontWeight.bold,
      fontFamily: fontFamily);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧱 CARTE BLANCHE
// ═══════════════════════════════════════════════════════════════════════════

class AfconLightCard extends StatelessWidget {
  const AfconLightCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = AfconLight.rCard,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        decoration: AfconLight.cardDecoration(radius: radius),
        clipBehavior: Clip.antiAlias,
        padding: padding,
        child: child,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🟦 HEADER NAVY (barre de titre de carte, façon maquette « Groupe A »)
// ═══════════════════════════════════════════════════════════════════════════

class AfconNavyHeader extends StatelessWidget {
  const AfconNavyHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        color: AfconLight.navy,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: AfconLight.cardTitle
                      .copyWith(color: Colors.white, fontSize: 13)),
            ),
            if (actionLabel != null)
              InkWell(
                onTap: onAction,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(actionLabel!,
                        style: AfconLight.badge
                            .copyWith(color: AfconLight.gold, fontSize: 10)),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward,
                        size: 12, color: AfconLight.gold),
                  ],
                ),
              ),
          ],
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔘 SEGMENTED CONTROL (pills bleu roi sur fond blanc)
// ═══════════════════════════════════════════════════════════════════════════

class AfconSegmented extends StatelessWidget {
  const AfconSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.scrollable = false,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final pills = <Widget>[
      for (var i = 0; i < labels.length; i++)
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(AfconLight.rPill),
            onTap: () => onChanged(i),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: i == index ? AfconLight.royal : Colors.transparent,
                borderRadius: BorderRadius.circular(AfconLight.rPill),
              ),
              child: Text(
                labels[i],
                style: AfconLight.badge.copyWith(
                  fontSize: 11,
                  color: i == index ? Colors.white : AfconLight.muted,
                ),
              ),
            ),
          ),
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AfconLight.card,
        borderRadius: BorderRadius.circular(AfconLight.rPill),
        border: Border.all(color: AfconLight.outline),
      ),
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal, child: Row(children: pills))
          : Row(
              children: [
                for (final p in pills) Expanded(child: p),
              ],
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 TUILE SERVICE (grille de rubriques, façon maquette accueil)
// ═══════════════════════════════════════════════════════════════════════════

class AfconServiceTile extends StatelessWidget {
  const AfconServiceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tint = AfconLight.sky,
    this.iconColor = AfconLight.royal,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color tint;
  final Color iconColor;
  final int badgeCount;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AfconLight.rTile),
        child: Container(
          decoration: AfconLight.cardDecoration(radius: AfconLight.rTile),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration:
                        BoxDecoration(color: tint, shape: BoxShape.circle),
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                            color: AfconLight.liveRed,
                            shape: BoxShape.circle),
                        child: Text('$badgeCount',
                            style: AfconLight.badge.copyWith(
                                fontSize: 8, color: Colors.white)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AfconLight.badge
                    .copyWith(fontSize: 11, color: AfconLight.textDark),
              ),
            ],
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// ⭕ ANNEAU DE STATISTIQUE (donut façon maquette détail match)
// ═══════════════════════════════════════════════════════════════════════════

class AfconStatRing extends StatelessWidget {
  const AfconStatRing({
    super.key,
    required this.value,
    required this.max,
    required this.label,
    this.display,
    this.color = AfconLight.royal,
    this.size = 74,
  });

  final double value;
  final double max;
  final String label;
  final String? display;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(ratio: ratio, color: color),
            child: Center(
              child: Text(
                display ?? '${value.round()}',
                style: AfconLight.cardTitle
                    .copyWith(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: AfconLight.caption
                .copyWith(color: AfconLight.muted, fontSize: 10),
            textAlign: TextAlign.center),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.ratio, required this.color});
  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final track = Paint()
      ..color = AfconLight.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708,
      6.2832 * ratio,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.ratio != ratio || old.color != color;
}
