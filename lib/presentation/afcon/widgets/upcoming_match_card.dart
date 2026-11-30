// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/upcoming_match_card.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📅 CARTE MATCH À VENIR — avec compte à rebours + date formatée
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/afcon_models.dart';

const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kGold = Color(0xFFFFB800);

class UpcomingMatchCard extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback? onTap;

  const UpcomingMatchCard({
    super.key,
    required this.match,
    this.homeTeam,
    this.awayTeam,
    this.onTap,
  });

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return 'Dans ${d.inDays} jour${d.inDays > 1 ? 's' : ''}';
    if (d.inHours > 0) return 'Dans ${d.inHours}h ${d.inMinutes % 60}min';
    return 'Dans ${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final timeUntil = match.timeUntilKickoff;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kGold.withOpacity(0.08), _kCardBg],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kGold.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.timer, color: _kGold, size: 14),
                const SizedBox(width: 6),
                Text(
                  timeUntil != null ? _formatDuration(timeUntil) : 'Imminent',
                  style: const TextStyle(
                      color: _kGold, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  DateFormat('dd MMM • HH:mm', 'fr_FR').format(match.scheduledAt),
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _MiniTeamDisplay(team: homeTeam)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(children: [
                    const Text('VS',
                        style: TextStyle(color: Colors.white38, fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(DateFormat('HH:mm').format(match.scheduledAt),
                        style: const TextStyle(color: _kGold, fontSize: 11, fontWeight: FontWeight.bold)),
                  ]),
                ),
                Expanded(child: _MiniTeamDisplay(team: awayTeam)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTeamDisplay extends StatelessWidget {
  final AfconTeam? team;
  const _MiniTeamDisplay({required this.team});

  @override
  Widget build(BuildContext context) {
    if (team == null) {
      return const Center(child: Text('TBD', style: TextStyle(color: Colors.white38, fontSize: 10)));
    }
    return Column(children: [
      Container(
        width: 40, height: 40,
        decoration: const BoxDecoration(shape: BoxShape.circle),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: team!.flagUrl, fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: Colors.white12,
                child: Center(child: Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 20)))),
            errorWidget: (_, __, ___) => Center(
                child: Text(team!.country.flagEmoji, style: const TextStyle(fontSize: 20))),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(team!.shortName,
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
    ]);
  }
}
