// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_ics_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📅 EXPORT CALENDRIER CAN 2027 — RFC 5545 strict
// ─ VEVENT : UID stable, DTSTAMP, DTSTART/DTEND UTC (zéro VTIMEZONE requis),
//   STATUS (CONFIRMED / TENTATIVE / CANCELLED), LOCATION, URL, CATEGORIES
// ─ VALARM : rappels H−24 / H−1 / H−15 (offsets des favoris si fournis)
// ─ Pliage 75 octets UTF-8, CRLF, échappement TEXT (\\ ; , \n)
// ─ 3 exports : un match, une équipe, tout le tournoi (52 matchs)
// ─ Partage via share_plus (mobile + web) ; URI Google Calendar en bonus
// ─ Aucune dépendance supplémentaire, aucun dart:io (web-safe)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Rect;
import 'package:share_plus/share_plus.dart';

import '../models/afcon_models.dart';
import 'afcon_timezone_service.dart';

abstract final class AfconIcsService {
  /// Base web de l'app (deep links dans DESCRIPTION / URL).
  static const String webBaseUrl =
      'https://depot-data-thix-central.github.io/PROD';

  static const String _prodId = '-//THIX Central//CAN 2027 Matchs//FR';
  static const List<int> defaultOffsets = [1440, 60, 15];

  // ═══════════════════════════════════════════════════════════════════════
  // 🧱 CONSTRUCTION (pure → testable unitairement)
  // ═══════════════════════════════════════════════════════════════════════

  static String buildMatchIcs(
    AfconMatch match, {
    AfconTeam? home,
    AfconTeam? away,
    AfconStadium? stadium,
    List<int> alarmOffsets = defaultOffsets,
  }) =>
      buildIcs(
        [match],
        teams: {
          if (home != null) home.id: home,
          if (away != null) away.id: away,
        },
        stadiums: {if (stadium != null) stadium.id: stadium},
        calendarName:
            'CAN 2027 — ${home?.shortName ?? '?'} vs ${away?.shortName ?? '?'}',
        alarmOffsets: alarmOffsets,
      );

  static String buildTeamIcs(
    String teamId,
    List<AfconMatch> matches, {
    required Map<String, AfconTeam> teams,
    required Map<String, AfconStadium> stadiums,
    List<int> alarmOffsets = defaultOffsets,
  }) {
    final teamMatches = matches
        .where((m) => m.homeTeamId == teamId || m.awayTeamId == teamId)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return buildIcs(
      teamMatches,
      teams: teams,
      stadiums: stadiums,
      calendarName: 'CAN 2027 — ${teams[teamId]?.name ?? 'Équipe'}',
      alarmOffsets: alarmOffsets,
    );
  }

  static String buildTournamentIcs(
    List<AfconMatch> matches, {
    required Map<String, AfconTeam> teams,
    required Map<String, AfconStadium> stadiums,
  }) =>
      buildIcs(
        matches,
        teams: teams,
        stadiums: stadiums,
        calendarName: 'CAN 2027 — Tous les matchs',
      );

  static String buildIcs(
    List<AfconMatch> matches, {
    required Map<String, AfconTeam> teams,
    required Map<String, AfconStadium> stadiums,
    required String calendarName,
    List<int> alarmOffsets = defaultOffsets,
  }) {
    final now = DateTime.now().toUtc();
    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:$_prodId',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'X-WR-CALNAME:${_text(calendarName)}',
      'X-PUBLISHED-TTL:PT1H',
      'REFRESH-INTERVAL;VALUE=DURATION:PT1H',
    ];

    for (final match in matches) {
      lines.addAll(_event(
        match,
        teams: teams,
        stadiums: stadiums,
        now: now,
        alarmOffsets: alarmOffsets,
      ));
    }

    lines.add('END:VCALENDAR');
    return '${lines.map(_fold).join('\r\n')}\r\n';
  }

  static List<String> _event(
    AfconMatch match, {
    required Map<String, AfconTeam> teams,
    required Map<String, AfconStadium> stadiums,
    required DateTime now,
    required List<int> alarmOffsets,
  }) {
    final home = teams[match.homeTeamId];
    final away = teams[match.awayTeamId];
    final stadium = stadiums[match.stadiumId];
    final homeLabel = home?.shortName ?? 'À définir';
    final awayLabel = away?.shortName ?? 'À définir';
    final flags =
        '${home?.country.flagEmoji ?? '🏳️'} ${away?.country.flagEmoji ?? '🏳️'}';

    // Durée : 2 h en groupes, 3 h en knockout (prolongations + TAB possibles).
    final duration = match.stage == CompetitionStage.groupStage
        ? const Duration(hours: 2)
        : const Duration(hours: 3);
    final start = match.scheduledAt.toUtc();
    final end = start.add(duration);

    final stageLabel = _stageLabel(match.stage);
    final groupSuffix = match.groupLetter != null
        ? ' (Groupe ${match.groupLetter!.name.toUpperCase()})'
        : '';
    final summary = '$flags $homeLabel vs $awayLabel — CAN 2027$groupSuffix';

    final link = '$webBaseUrl/afcon/match/${match.id}';

    // ✅ FIX CI : les `if` sont des instructions, pas des arguments d'appel.
    final description = StringBuffer()
      ..writeln('🏆 $stageLabel$groupSuffix')
      ..writeln('🕐 ${AfconTimezoneService.hourLabel(
        match.scheduledAt,
        const AfconTimezonePrefs(),
      )}');
    if (stadium != null) {
      description.writeln('🏟️ ${stadium.name}, ${stadium.city}');
    }
    if (match.broadcastChannel != null) {
      description.writeln('📺 ${match.broadcastChannel}');
    }
    if (match.refereeName != null) {
      description.writeln('🧑‍⚖️ ${match.refereeName}');
    }
    description
      ..writeln('🔗 $link')
      ..write('Généré par THIX Central — CAN 2027');

    final status = switch (match.status) {
      MatchStatus.cancelled => 'CANCELLED',
      MatchStatus.postponed => 'TENTATIVE',
      _ => 'CONFIRMED',
    };

    final lines = <String>[
      'BEGIN:VEVENT',
      'UID:${match.id}@can2027.thixcentral',
      'DTSTAMP:${_date(now)}',
      'DTSTART:${_date(start)}',
      'DTEND:${_date(end)}',
      if (match.lastUpdated != null)
        'LAST-MODIFIED:${_date(match.lastUpdated!.toUtc())}',
      'SEQUENCE:0',
      'SUMMARY:${_text(summary)}',
      'DESCRIPTION:${_text(description.toString())}',
      if (stadium != null)
        'LOCATION:${_text('${stadium.name}, ${stadium.city}')}',
      'URL:$link',
      'STATUS:$status',
      'TRANSP:TRANSPARENT',
      'CATEGORIES:${_text('CAN 2027,Football,$stageLabel')}',
    ];

    // Rappels intégrés au calendrier (fonctionnent même sans l'app).
    if (match.status != MatchStatus.cancelled) {
      for (final minutes in alarmOffsets) {
        lines.addAll([
          'BEGIN:VALARM',
          'ACTION:DISPLAY',
          'DESCRIPTION:${_text('Rappel : $homeLabel vs $awayLabel')}',
          'TRIGGER:-PT${minutes}M',
          'END:VALARM',
        ]);
      }
    }

    lines.add('END:VEVENT');
    return lines;
  }

  static String _stageLabel(CompetitionStage stage) {
    switch (stage) {
      case CompetitionStage.groupStage:
        return 'Phase de groupes';
      case CompetitionStage.roundOf16:
        return '8èmes de finale';
      case CompetitionStage.quarterFinal:
        return 'Quarts de finale';
      case CompetitionStage.semiFinal:
        return 'Demi-finales';
      case CompetitionStage.thirdPlace:
        return 'Match pour la 3ᵉ place';
      case CompetitionStage.finalMatch:
        return 'Finale';
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📤 PARTAGE (mobile + web) & GOOGLE CALENDAR
  // ═══════════════════════════════════════════════════════════════════════

  static Future<void> shareIcs(
    String ics, {
    required String filename,
    String? subject,
    Rect? sharePositionOrigin, // iPad : ancre de la popover
  }) async {
    final file = XFile.fromData(
      Uint8List.fromList(utf8.encode(ics)),
      mimeType: 'text/calendar',
      name: filename.endsWith('.ics') ? filename : '$filename.ics',
    );
    await Share.shareXFiles(
      [file],
      subject: subject ?? 'CAN 2027 — Calendrier',
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  static Future<void> shareMatch(
    AfconMatch match, {
    AfconTeam? home,
    AfconTeam? away,
    AfconStadium? stadium,
    List<int> alarmOffsets = defaultOffsets,
    Rect? sharePositionOrigin,
  }) {
    final ics = buildMatchIcs(
      match,
      home: home,
      away: away,
      stadium: stadium,
      alarmOffsets: alarmOffsets,
    );
    final rawName =
        'CAN2027_${home?.shortName ?? 'HOME'}_${away?.shortName ?? 'AWAY'}';
    final name = rawName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    return shareIcs(
      ics,
      filename: name,
      subject:
          'CAN 2027 — ${home?.shortName ?? '?'} vs ${away?.shortName ?? '?'}',
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  /// Lien « Ajouter à Google Calendar » (ouverture laissée à l'appelant).
  static Uri googleCalendarUri(
    AfconMatch match, {
    AfconTeam? home,
    AfconTeam? away,
    AfconStadium? stadium,
  }) {
    final start = match.scheduledAt.toUtc();
    final end = start.add(match.stage == CompetitionStage.groupStage
        ? const Duration(hours: 2)
        : const Duration(hours: 3));
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text':
          '${home?.shortName ?? '?'} vs ${away?.shortName ?? '?'} — CAN 2027',
      'dates': '${_date(start)}/${_date(end)}',
      'details': 'Suivi live : $webBaseUrl/afcon/match/${match.id}',
      if (stadium != null) 'location': '${stadium.name}, ${stadium.city}',
    });
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🔧 RFC 5545 : dates UTC, échappement TEXT, pliage 75 octets
  // ═══════════════════════════════════════════════════════════════════════

  static String _date(DateTime utc) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${utc.year}${two(utc.month)}${two(utc.day)}'
        'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
  }

  static String _text(String raw) => raw
      .replaceAll('\\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll('\r\n', r'\n')
      .replaceAll('\n', r'\n');

  /// Pliage RFC : ≤ 75 octets/ligne (CRLF exclu), continuation = espace.
  static String _fold(String line) {
    if (utf8.encode(line).length <= 75) return line;
    final buffer = StringBuffer();
    var octets = 0;
    var first = true;
    for (final rune in line.runes) {
      final char = String.fromCharCode(rune);
      final width = utf8.encode(char).length;
      final limit = first ? 75 : 74; // +1 pour l'espace de continuation
      if (octets + width > limit) {
        buffer.write('\r\n ');
        octets = 1;
        first = false;
      }
      buffer.write(char);
      octets += width;
    }
    return buffer.toString();
  }
}
