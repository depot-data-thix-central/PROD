// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/month_calendar_widget.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🗓️ VUE MOIS CAN 2027 — table_calendar (déjà dans le pubspec)
// ─ Pastilles par statut : 🔴 live / 🟡 à venir / 🟢 terminé + compteur du jour
// ─ Groupement par jour EAT (journée stade) ou local selon les préférences
// ─ Cellules traitées comme dates pures (UTC neutre) → immunisé DST/fuseaux
// ─ Header custom (pas de locale table_calendar → zéro dépendance symbols)
// ─ Légende intégrée, thème AfconMatchTheme, aucune logique métier
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/afcon_match_theme.dart';
import '../models/afcon_models.dart';
import '../services/afcon_timezone_service.dart';

class AfconMonthCalendar extends ConsumerWidget {
  const AfconMonthCalendar({
    super.key,
    required this.matches,
    required this.selectedDay,
    required this.focusedDay,
    required this.firstDay,
    required this.lastDay,
    required this.onDaySelected,
    this.onPageChanged,
  });

  final List<AfconMatch> matches;
  final DateTime selectedDay;
  final DateTime focusedDay;
  final DateTime firstDay;
  final DateTime lastDay;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime>? onPageChanged;

  /// Les cellules table_calendar sont des dates pures (minuit UTC).
  /// On compare les champs y/m/d tels quels — jamais de conversion fuseau.
  static DateTime _cellKey(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;

    // Un seul regroupement par build (52 matchs → trivial).
    final byDay = <DateTime, List<AfconMatch>>{};
    for (final m in matches) {
      byDay
          .putIfAbsent(
              AfconTimezoneService.dayKey(m.scheduledAt, mode), () => [])
          .add(m);
    }

    return Container(
      decoration: AfconMatchTheme.card(),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: Column(
        children: [
          TableCalendar<AfconMatch>(
            firstDay: _cellKey(firstDay),
            lastDay: _cellKey(lastDay),
            focusedDay: focusedDay,
            calendarFormat: CalendarFormat.month,
            availableCalendarFormats: const {CalendarFormat.month: 'Mois'},
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 56,
            daysOfWeekHeight: 22,
            selectedDayPredicate: (d) => _cellKey(d) == _cellKey(selectedDay),
            onDaySelected: onDaySelected,
            onPageChanged: onPageChanged,
            eventLoader: (d) => byDay[_cellKey(d)] ?? const [],
            headerTitleFormatter: _monthTitle,
            headerStyle: HeaderStyle(
              titleCentered: true,
              formatButtonVisible: false,
              titleTextStyle: AfconMatchTheme.sectionTitle,
              headerPadding: const EdgeInsets.symmetric(vertical: 12),
              leftChevronIcon: const Icon(Icons.chevron_left,
                  color: AfconMatchTheme.primaryGold),
              rightChevronIcon: const Icon(Icons.chevron_right,
                  color: AfconMatchTheme.primaryGold),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: AfconMatchTheme.caption,
              weekendStyle: AfconMatchTheme.caption,
              dowTextFormatter: (date, _) => _dow(date),
            ),
            calendarStyle: CalendarStyle(
              cellMargin: const EdgeInsets.all(3),
              defaultTextStyle: AfconMatchTheme.cardTitle,
              weekendTextStyle: AfconMatchTheme.cardTitle,
              outsideTextStyle:
                  AfconMatchTheme.cardTitle.copyWith(color: Colors.white24),
              disabledTextStyle:
                  AfconMatchTheme.cardTitle.copyWith(color: Colors.white24),
              todayTextStyle: AfconMatchTheme.cardTitle.copyWith(
                color: AfconMatchTheme.primaryGold,
                fontWeight: FontWeight.bold,
              ),
              selectedTextStyle: AfconMatchTheme.cardTitle.copyWith(
                color: AfconMatchTheme.midnightBlack,
                fontWeight: FontWeight.bold,
              ),
              todayDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AfconMatchTheme.primaryGold.withOpacity(0.6)),
              ),
              selectedDecoration: const BoxDecoration(
                color: AfconMatchTheme.primaryGold,
                shape: BoxShape.circle,
              ),
              markersMaxCount: 1,
              markersAlignment: Alignment.bottomCenter,
            ),
            calendarBuilders: CalendarBuilders<AfconMatch>(
              markerBuilder: (context, day, events) =>
                  _DayMarkers(events: events),
            ),
          ),
          const SizedBox(height: 8),
          const _Legend(),
        ],
      ),
    );
  }

  static String _monthTitle(DateTime day) {
    try {
      final s = DateFormat('MMMM yyyy', 'fr_FR').format(day);
      return s[0].toUpperCase() + s.substring(1);
    } catch (_) {
      return DateFormat('MMMM yyyy').format(day);
    }
  }

  static String _dow(DateTime day) {
    try {
      final s =
          DateFormat('EEE', 'fr_FR').format(day).replaceAll('.', '');
      return s[0].toUpperCase() + s.substring(1);
    } catch (_) {
      return DateFormat('EEE').format(day);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔴🟡🟢 PASTILLES + COMPTEUR (priorité : live > à venir > terminé)
// ═══════════════════════════════════════════════════════════════════════════

class _DayMarkers extends StatelessWidget {
  const _DayMarkers({required this.events});
  final List<AfconMatch> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();

    final hasLive = events.any((m) => m.status.isLive);
    final hasUpcoming = events.any((m) => m.status == MatchStatus.upcoming);
    final hasFinished = events.any((m) => m.status.isCompleted);

    final dots = <Color>[
      if (hasLive) AfconMatchTheme.liveRed,
      if (hasUpcoming) AfconMatchTheme.primaryGold,
      if (hasFinished) AfconMatchTheme.greenLight,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in dots) ...[
            Container(
              width: hasLive && color == AfconMatchTheme.liveRed ? 6 : 5,
              height: hasLive && color == AfconMatchTheme.liveRed ? 6 : 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 2),
          ],
          Text(
            '${events.length}',
            style: AfconMatchTheme.badge.copyWith(
              fontSize: 8,
              color: AfconMatchTheme.textFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(label, style: AfconMatchTheme.caption),
          ],
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        item(AfconMatchTheme.liveRed, 'Live'),
        const SizedBox(width: 14),
        item(AfconMatchTheme.primaryGold, 'À venir'),
        const SizedBox(width: 14),
        item(AfconMatchTheme.greenLight, 'Terminé'),
      ],
    );
  }
}
