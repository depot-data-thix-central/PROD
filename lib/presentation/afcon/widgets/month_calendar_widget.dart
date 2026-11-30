// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/month_calendar_widget.dart
// 🗓️ VUE MOIS — CHARTE CLAIRE PRO (maquettes thix Hub)
// ─ Carte blanche, titre navy, chevrons bleu roi, sélection roi,
//   pastilles sémantiques (live rouge / à venir roi / terminé vert)
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/afcon_light_theme.dart';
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

  static DateTime _cellKey(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;

    final byDay = <DateTime, List<AfconMatch>>{};
    for (final m in matches) {
      byDay
          .putIfAbsent(
              AfconTimezoneService.dayKey(m.scheduledAt, mode), () => [])
          .add(m);
    }

    return Container(
      decoration: AfconLight.cardDecoration(),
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
            headerStyle: HeaderStyle(
              titleCentered: true,
              formatButtonVisible: false,
              titleTextStyle: AfconLight.sectionTitle,
              titleTextFormatter: (date, locale) => _monthTitle(date),
              headerPadding: const EdgeInsets.symmetric(vertical: 12),
              leftChevronIcon:
                  const Icon(Icons.chevron_left, color: AfconLight.royal),
              rightChevronIcon:
                  const Icon(Icons.chevron_right, color: AfconLight.royal),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle:
                  AfconLight.caption.copyWith(color: AfconLight.muted),
              weekendStyle:
                  AfconLight.caption.copyWith(color: AfconLight.muted),
              dowTextFormatter: (date, _) => _dow(date),
            ),
            calendarStyle: CalendarStyle(
              cellMargin: const EdgeInsets.all(3),
              defaultTextStyle: AfconLight.cardTitle,
              weekendTextStyle: AfconLight.cardTitle,
              outsideTextStyle:
                  AfconLight.cardTitle.copyWith(color: AfconLight.faint),
              disabledTextStyle:
                  AfconLight.cardTitle.copyWith(color: AfconLight.faint),
              todayTextStyle: AfconLight.cardTitle.copyWith(
                color: AfconLight.royal,
                fontWeight: FontWeight.bold,
              ),
              selectedTextStyle: AfconLight.cardTitle.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              todayDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AfconLight.royal.withOpacity(0.5)),
              ),
              selectedDecoration: const BoxDecoration(
                color: AfconLight.royal,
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
      final s = DateFormat('EEE', 'fr_FR').format(day).replaceAll('.', '');
      return s[0].toUpperCase() + s.substring(1);
    } catch (_) {
      return DateFormat('EEE').format(day);
    }
  }
}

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
      if (hasLive) AfconLight.liveRed,
      if (hasUpcoming) AfconLight.royal,
      if (hasFinished) AfconLight.success,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in dots) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 2),
          ],
          Text('${events.length}',
              style: AfconLight.badge
                  .copyWith(fontSize: 8, color: AfconLight.faint)),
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
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(label,
                style: AfconLight.caption.copyWith(color: AfconLight.muted)),
          ],
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        item(AfconLight.liveRed, 'Live'),
        const SizedBox(width: 14),
        item(AfconLight.royal, 'À venir'),
        const SizedBox(width: 14),
        item(AfconLight.success, 'Terminé'),
      ],
    );
  }
}
