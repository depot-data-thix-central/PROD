// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/lineup_pitch_widget.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🏟️ TERRAIN 2D — compositions CAN 2027 (charte afcon_home_page.dart)
// ─ Pelouse rayée + lignes réglementaires (CustomPainter, RepaintBoundary)
// ─ Placement automatique selon la formation (GK bas, attaque haut)
// ─ Badges live : ⚽ buts, 🟨/🟥 cartons, 🔁 changes (sorti = grisé), notes
// ─ Banc + sélectionneur, badge OFFICIELLE ✅ / PROBABLE 🔮
// ─ Tap joueur → fiche détaillée (sheet interne ou callback parent)
// ─ Animation d'apparition staggered, Semantics, zéro logique métier
//   (tout dérive de AfconPlayerMatchSummary / AfconFormation)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../core/afcon_match_theme.dart';
import '../models/afcon_lineup_model.dart';
import '../models/afcon_models.dart';

class AfconLineupPitch extends StatelessWidget {
  const AfconLineupPitch({
    super.key,
    required this.lineup,
    this.team,
    this.events = const [],
    this.onTapPlayer,
    this.showBench = true,
    this.showLegend = true,
  });

  final AfconLineup? lineup;
  final AfconTeam? team;
  final List<MatchEvent> events;
  final void Function(AfconLineupPlayer, AfconPlayerMatchSummary)? onTapPlayer;
  final bool showBench;
  final bool showLegend;

  @override
  Widget build(BuildContext context) {
    final l = lineup;
    if (l == null || l.startingXI.isEmpty) {
      return Container(
        decoration: AfconMatchTheme.card(),
        padding: const EdgeInsets.all(32),
        child: const Column(
          children: [
            Icon(Icons.groups_outlined,
                size: 48, color: AfconMatchTheme.textDisabled),
            SizedBox(height: 12),
            Text('Compositions non disponibles',
                style: AfconMatchTheme.sectionTitle),
            SizedBox(height: 6),
            Text(
              'Les compositions officielles sont annoncées '
              'environ 1 h avant le coup d\'envoi.',
              style: AfconMatchTheme.body,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final summaries = <String, AfconPlayerMatchSummary>{
      for (final p in l.allPlayers)
        p.playerId: AfconPlayerMatchSummary.fromEvents(p.playerId, events),
    };

    return Container(
      decoration: AfconMatchTheme.card(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(lineup: l, team: team),
          const SizedBox(height: 12),
          RepaintBoundary(
            child: AspectRatio(
              aspectRatio: 10 / 14,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  final slots = _computeSlots(l);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Positioned.fill(
                          child: CustomPaint(painter: _PitchPainter())),
                      for (var i = 0; i < slots.length; i++)
                        Positioned(
                          left: slots[i].$1 * w - 28,
                          top: slots[i].$2 * h - 22,
                          width: 56,
                          child: _PlayerNode(
                            key: ValueKey(l.startingXI[i].playerId),
                            player: l.startingXI[i],
                            summary: summaries[l.startingXI[i].playerId] ??
                                const AfconPlayerMatchSummary(),
                            index: i,
                            onTap: () => _openPlayer(
                                context, l.startingXI[i],
                                summaries[l.startingXI[i].playerId] ??
                                    const AfconPlayerMatchSummary()),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (showLegend) ...[
            const SizedBox(height: 10),
            const _Legend(),
          ],
          if (showBench && l.substitutes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Remplaçants',
                style: AfconMatchTheme.caption
                    .copyWith(color: AfconMatchTheme.textSecondary)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: l.substitutes.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final p = l.substitutes[i];
                  final s = summaries[p.playerId] ??
                      const AfconPlayerMatchSummary();
                  return _BenchChip(
                    player: p,
                    summary: s,
                    onTap: () => _openPlayer(context, p, s),
                  );
                },
              ),
            ),
          ],
          if (l.coachName != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.badge_outlined,
                    size: 14, color: AfconMatchTheme.textFaint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Sélectionneur : ${l.coachName}',
                    style: AfconMatchTheme.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openPlayer(BuildContext context, AfconLineupPlayer player,
      AfconPlayerMatchSummary summary) {
    if (onTapPlayer != null) {
      onTapPlayer!(player, summary);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerSheet(player: player, summary: summary),
    );
  }

  /// GK en bas (y≈0.90), lignes de champ réparties de 0.74 → 0.18.
  static List<(double, double)> _computeSlots(AfconLineup lineup) {
    final slots = <(double, double)>[];
    final xi = lineup.startingXI;
    final gk = xi.where((p) => p.position == PlayerPosition.goalkeeper);
    final field = xi.where((p) => p.position != PlayerPosition.goalkeeper);

    slots.add((0.5, 0.90)); // GK (toujours 1 slot)
    final gkPlayer = gk.firstOrNull;
    if (gkPlayer == null) {
      // XI incomplet : on répartit tel quel, ligne unique.
    }

    final lines = lineup.formation.lines;
    final fieldList = field.toList();
    var cursor = 0;
    for (var i = 0; i < lines.length; i++) {
      final count = lines[i];
      final t = lines.length == 1 ? 0.5 : i / (lines.length - 1);
      final y = 0.74 - t * (0.74 - 0.18);
      for (var j = 0; j < count; j++) {
        if (cursor >= fieldList.length) break;
        slots.add(((j + 1) / (count + 1), y));
        cursor++;
      }
    }
    // Slots restants (XI > 11 improbable) : centrés en secours.
    while (slots.length < xi.length) {
      slots.add((0.5, 0.5));
    }
    return slots;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ HEADER : drapeau + équipe + formation + disponibilité
// ═══════════════════════════════════════════════════════════════════════════

class _Header extends StatelessWidget {
  const _Header({required this.lineup, this.team});
  final AfconLineup lineup;
  final AfconTeam? team;

  @override
  Widget build(BuildContext context) {
    final official = lineup.isOfficial;
    final badgeColor = official
        ? AfconMatchTheme.greenLight
        : AfconMatchTheme.violet;
    return Row(
      children: [
        Text(team?.country.flagEmoji ?? '🏳️',
            style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            team?.name ?? 'Équipe',
            style: AfconMatchTheme.sectionTitle,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: AfconMatchTheme.pill(AfconMatchTheme.primaryGold),
          child: Text(
            lineup.formation.label,
            style: AfconMatchTheme.badge
                .copyWith(color: AfconMatchTheme.primaryGold),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: AfconMatchTheme.pill(badgeColor),
          child: Text(
            official ? 'OFFICIELLE ✅' : 'PROBABLE 🔮',
            style: AfconMatchTheme.badge
                .copyWith(color: badgeColor, fontSize: 8),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PELOUSE + LIGNES (CustomPainter)
// ═══════════════════════════════════════════════════════════════════════════

class _PitchPainter extends CustomPainter {
  const _PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rrect = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(12));
    canvas.save();
    canvas.clipRRect(rrect);

    // Rayures de tonte alternées.
    final stripeCount = 8;
    final stripeH = h / stripeCount;
    for (var i = 0; i < stripeCount; i++) {
      final color = i.isEven
          ? AfconMatchTheme.deepGreen
          : Color.lerp(AfconMatchTheme.deepGreen, Colors.black, 0.14)!;
      canvas.drawRect(
          Rect.fromLTWH(0, i * stripeH, w, stripeH + 0.5),
          Paint()..color = color);
    }

    final line = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fill = Paint()..color = Colors.white.withOpacity(0.28);

    // Contour + médiane + rond central.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(6, 6, w - 12, h - 12), const Radius.circular(8)),
        line);
    canvas.drawLine(Offset(6, h / 2), Offset(w - 6, h / 2), line);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.11, line);
    canvas.drawCircle(Offset(w / 2, h / 2), 2, fill);

    // Surfaces (haut et bas) + points de penalty + arcs.
    for (final top in [true, false]) {
      final boxW = w * 0.56;
      final boxH = h * 0.14;
      final smallW = w * 0.28;
      final smallH = h * 0.055;
      final y = top ? 6.0 : h - 6 - boxH;
      final smallY = top ? 6.0 : h - 6 - smallH;
      canvas.drawRect(
          Rect.fromLTWH((w - boxW) / 2, y, boxW, boxH), line);
      canvas.drawRect(
          Rect.fromLTWH((w - smallW) / 2, smallY, smallW, smallH), line);
      final spotY = top ? 6 + boxH * 0.72 : h - 6 - boxH * 0.72;
      canvas.drawCircle(Offset(w / 2, spotY), 2, fill);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w / 2, spotY), radius: w * 0.09),
        top ? 0.35 : 3.49,
        2.44,
        false,
        line,
      );
    }

    // Arcs de corner.
    for (final c in [
      Offset(6, 6),
      Offset(w - 6, 6),
      Offset(6, h - 6),
      Offset(w - 6, h - 6),
    ]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: 8), 0, 6.28, false, line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧑‍🦱 NŒUD JOUEUR (numéro, nom, capitaine, badges, note, animation)
// ═══════════════════════════════════════════════════════════════════════════

class _PlayerNode extends StatelessWidget {
  const _PlayerNode({
    super.key,
    required this.player,
    required this.summary,
    required this.index,
    required this.onTap,
  });

  final AfconLineupPlayer player;
  final AfconPlayerMatchSummary summary;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subbedOff = summary.wasSubbedOff;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AfconMatchTheme.animNormal + Duration(milliseconds: index * 35),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(
        scale: 0.6 + 0.4 * t,
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: Semantics(
        button: true,
        label: '${player.name}, ${player.positionLabel}'
            '${player.isCaptain ? ', capitaine' : ''}'
            '${summary.goals > 0 ? ', ${summary.goals} but(s)' : ''}',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Opacity(
            opacity: subbedOff ? 0.45 : 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Maillot (cercle numéro).
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AfconMatchTheme.midnightBlack.withOpacity(0.85),
                          border: Border.all(
                            color: player.isCaptain
                                ? AfconMatchTheme.primaryGold
                                : Colors.white.withOpacity(0.5),
                            width: player.isCaptain ? 2 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '${player.shirtNumber ?? '•'}',
                          style: AfconMatchTheme.cardTitle.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // Capitaine.
                      if (player.isCaptain)
                        Positioned(
                          left: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AfconMatchTheme.primaryGold,
                              shape: BoxShape.circle,
                            ),
                            child: const Text('C',
                                style: TextStyle(
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold,
                                    color: AfconMatchTheme.midnightBlack)),
                          ),
                        ),
                      // Buts.
                      if (summary.goals > 0)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: _Badge(
                            color: Colors.white,
                            child: Text(
                              summary.goals > 1 ? '⚽${summary.goals}' : '⚽',
                              style: const TextStyle(fontSize: 8),
                            ),
                          ),
                        ),
                      // Cartons.
                      if (summary.yellowCards > 0 || summary.sentOff)
                        Positioned(
                          right: -2,
                          bottom: 0,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (summary.yellowCards > 0 && !summary.sentOff)
                                _CardRect(color: AfconMatchTheme.amber),
                              if (summary.sentOff)
                                _CardRect(color: AfconMatchTheme.passionateRed),
                            ],
                          ),
                        ),
                      // Sorti / blessé.
                      if (subbedOff)
                        const Positioned(
                          left: -2,
                          bottom: 0,
                          child: Icon(Icons.arrow_downward,
                              size: 12, color: AfconMatchTheme.passionateRed),
                        )
                      else if (summary.injured)
                        const Positioned(
                          left: -2,
                          bottom: 0,
                          child: Icon(Icons.medical_services,
                              size: 11, color: AfconMatchTheme.amber),
                        ),
                      // Note.
                      if (player.rating != null)
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: _ratingColor(player.rating!),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              player.rating!.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: AfconMatchTheme.midnightBlack),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  player.shortName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AfconMatchTheme.badge.copyWith(
                    fontSize: 9,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 3),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _ratingColor(double r) {
    if (r >= 7.5) return AfconMatchTheme.greenLight;
    if (r >= 6.5) return AfconMatchTheme.primaryGold;
    if (r >= 5.0) return AfconMatchTheme.amber;
    return AfconMatchTheme.red;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AfconMatchTheme.midnightBlack,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1),
        ),
        child: child,
      );
}

class _CardRect extends StatelessWidget {
  const _CardRect({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(1.5),
          border: Border.all(color: Colors.white24, width: 0.5),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🪑 BANC
// ═══════════════════════════════════════════════════════════════════════════

class _BenchChip extends StatelessWidget {
  const _BenchChip({
    required this.player,
    required this.summary,
    required this.onTap,
  });

  final AfconLineupPlayer player;
  final AfconPlayerMatchSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cameOn = summary.cameOn;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AfconMatchTheme.rPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: cameOn
              ? AfconMatchTheme.greenLight.withOpacity(0.15)
              : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(AfconMatchTheme.rPill),
          border: Border.all(
            color: cameOn
                ? AfconMatchTheme.greenLight.withOpacity(0.5)
                : AfconMatchTheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${player.shirtNumber ?? '•'}',
                style: AfconMatchTheme.badge.copyWith(
                    color: AfconMatchTheme.textFaint)),
            const SizedBox(width: 6),
            Text(player.shortName,
                style: AfconMatchTheme.badge.copyWith(
                    color: AfconMatchTheme.textPrimary, fontSize: 10)),
            if (cameOn) ...[
              const SizedBox(width: 4),
              const Icon(Icons.arrow_upward,
                  size: 11, color: AfconMatchTheme.greenLight),
              Text("${summary.subInMinute}'",
                  style: AfconMatchTheme.badge.copyWith(
                      color: AfconMatchTheme.greenLight, fontSize: 8)),
            ],
            if (summary.goals > 0) ...[
              const SizedBox(width: 4),
              Text('⚽${summary.goals > 1 ? summary.goals : ''}',
                  style: const TextStyle(fontSize: 9)),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 FICHE JOUEUR (sheet interne)
// ═══════════════════════════════════════════════════════════════════════════

class _PlayerSheet extends StatelessWidget {
  const _PlayerSheet({required this.player, required this.summary});
  final AfconLineupPlayer player;
  final AfconPlayerMatchSummary summary;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, Color color, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 10),
              Text(label, style: AfconMatchTheme.cardTitle),
            ],
          ),
        );

    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: AfconMatchTheme.midnightBlack,
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AfconMatchTheme.rSheet)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AfconMatchTheme.surface,
                    border: Border.all(
                        color: player.isCaptain
                            ? AfconMatchTheme.primaryGold
                            : AfconMatchTheme.outline),
                  ),
                  child: Text('${player.shirtNumber ?? '•'}',
                      style: AfconMatchTheme.heroTitle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(player.name, style: AfconMatchTheme.sectionTitle),
                      Text(
                        '${player.positionLabel}'
                        '${player.isCaptain ? ' · Capitaine ©' : ''}',
                        style: AfconMatchTheme.caption,
                      ),
                    ],
                  ),
                ),
                if (player.rating != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: AfconMatchTheme.pill(
                        _PlayerNode._ratingColor(player.rating!)),
                    child: Text(
                      player.rating!.toStringAsFixed(1),
                      style: AfconMatchTheme.heroTitle.copyWith(
                          color:
                              _PlayerNode._ratingColor(player.rating!)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(color: AfconMatchTheme.outline),
            if (!summary.hasEvents)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Aucun événement notable pour le moment.',
                    style: AfconMatchTheme.body),
              )
            else ...[
              if (summary.goals > 0)
                row(Icons.sports_soccer, AfconMatchTheme.greenLight,
                    '${summary.goals} but${summary.goals > 1 ? 's' : ''}'),
              if (summary.assists > 0)
                row(Icons.handshake_outlined, AfconMatchTheme.blue,
                    '${summary.assists} passe${summary.assists > 1 ? 's' : ''} décisive${summary.assists > 1 ? 's' : ''}'),
              if (summary.ownGoals > 0)
                row(Icons.sports_soccer, AfconMatchTheme.amber,
                    '${summary.ownGoals} but contre son camp'),
              if (summary.penaltiesMissed > 0)
                row(Icons.cancel_outlined, AfconMatchTheme.amber,
                    'Penalty manqué'),
              if (summary.yellowCards > 0)
                row(Icons.square, AfconMatchTheme.amber,
                    '${summary.yellowCards} carton${summary.yellowCards > 1 ? 's' : ''} jaune${summary.yellowCards > 1 ? 's' : ''}'),
              if (summary.sentOff)
                row(Icons.square, AfconMatchTheme.passionateRed, 'Expulsé'),
              if (summary.cameOn)
                row(Icons.arrow_upward, AfconMatchTheme.greenLight,
                    'Entré en jeu à la ${summary.subInMinute}ᵉ'),
              if (summary.wasSubbedOff)
                row(Icons.arrow_downward, AfconMatchTheme.passionateRed,
                    'Remplacé à la ${summary.subOutMinute}ᵉ'),
              if (summary.injured)
                row(Icons.medical_services_outlined, AfconMatchTheme.amber,
                    'Blessure signalée'),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗝️ LÉGENDE
// ═══════════════════════════════════════════════════════════════════════════

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget icon, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 4),
            Text(label, style: AfconMatchTheme.caption),
          ],
        );

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        item(const Text('⚽', style: TextStyle(fontSize: 10)), 'But'),
        item(_CardRect(color: AfconMatchTheme.amber), 'Jaune'),
        item(_CardRect(color: AfconMatchTheme.passionateRed), 'Rouge'),
        item(
            const Icon(Icons.arrow_downward,
                size: 11, color: AfconMatchTheme.passionateRed),
            'Remplacé'),
        item(
            Container(
              width: 11,
              height: 11,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: AfconMatchTheme.primaryGold, shape: BoxShape.circle),
              child: const Text('C',
                  style: TextStyle(
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                      color: AfconMatchTheme.midnightBlack)),
            ),
            'Capitaine'),
      ],
    );
  }
}
