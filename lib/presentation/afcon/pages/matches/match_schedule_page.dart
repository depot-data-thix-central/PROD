// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/matches/match_schedule_page.dart
// 📅 CALENDRIER CAN 2027 — CHARTE CLAIRE PRO (maquette « Calendrier »)
// ─ Segments Tous / Phase de groupes / Phase finale + vues Jour·Semaine·Mois·
//   Équipe·Compétition
// ─ Strip de dates blanc/roi, cartes blanches header navy, lignes match pro
// ─ Filtres persistés (Hive) en sheet clair, export .ics, double fuseau
// ─ Ouverture auto sur le 1er jour de match si « aujourd'hui » hors tournoi
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/afcon_light_theme.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_favorites_provider.dart';
import '../../providers/afcon_match_provider.dart';
import '../../services/afcon_ics_service.dart';
import '../../services/afcon_timezone_service.dart';
import '../../widgets/month_calendar_widget.dart';

enum _StageFilter { all, group, knockout }

enum _StatusFilter { all, upcoming, live, finished }

class _ScheduleFilters {
  const _ScheduleFilters({
    this.stage = _StageFilter.all,
    this.group,
    this.host,
    this.teamId,
    this.status = _StatusFilter.all,
    this.favoritesOnly = false,
    this.query = '',
  });

  final _StageFilter stage;
  final GroupLetter? group;
  final AfconCountry? host;
  final String? teamId;
  final _StatusFilter status;
  final bool favoritesOnly;
  final String query;

  int get activeCount =>
      (stage != _StageFilter.all ? 1 : 0) +
      (group != null ? 1 : 0) +
      (host != null ? 1 : 0) +
      (teamId != null ? 1 : 0) +
      (status != _StatusFilter.all ? 1 : 0) +
      (favoritesOnly ? 1 : 0) +
      (query.trim().isNotEmpty ? 1 : 0);

  _ScheduleFilters copyWith({
    _StageFilter? stage,
    GroupLetter? group,
    bool clearGroup = false,
    AfconCountry? host,
    bool clearHost = false,
    String? teamId,
    bool clearTeam = false,
    _StatusFilter? status,
    bool? favoritesOnly,
    String? query,
  }) =>
      _ScheduleFilters(
        stage: stage ?? this.stage,
        group: clearGroup ? null : (group ?? this.group),
        host: clearHost ? null : (host ?? this.host),
        teamId: clearTeam ? null : (teamId ?? this.teamId),
        status: status ?? this.status,
        favoritesOnly: favoritesOnly ?? this.favoritesOnly,
        query: query ?? this.query,
      );

  Map<String, dynamic> toJson() => {
        'stage': stage.name,
        'group': group?.name,
        'host': host?.name,
        'teamId': teamId,
        'status': status.name,
        'favoritesOnly': favoritesOnly,
        'query': query,
      };

  static _ScheduleFilters fromJson(Object? json) {
    if (json is! Map) return const _ScheduleFilters();
    T enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) =>
        values.firstWhere((e) => e.name == raw, orElse: () => fallback);
    return _ScheduleFilters(
      stage: enumOf(_StageFilter.values, json['stage'], _StageFilter.all),
      group: json['group'] is String
          ? GroupLetter.parse(json['group'] as String)
          : null,
      host: json['host'] is String
          ? AfconCountry.values.firstWhere((c) => c.name == json['host'],
              orElse: () => AfconCountry.unknown)
          : null,
      teamId: json['teamId'] is String ? json['teamId'] as String : null,
      status: enumOf(_StatusFilter.values, json['status'], _StatusFilter.all),
      favoritesOnly:
          json['favoritesOnly'] is bool ? json['favoritesOnly'] as bool : false,
      query: json['query'] is String ? json['query'] as String : '',
    );
  }
}

class MatchSchedulePage extends ConsumerStatefulWidget {
  const MatchSchedulePage({super.key, this.initialTeamId});
  final String? initialTeamId;

  @override
  ConsumerState<MatchSchedulePage> createState() => _MatchSchedulePageState();
}

class _MatchSchedulePageState extends ConsumerState<MatchSchedulePage> {
  static const _boxName = 'afcon_prefs';
  static const _filtersKey = 'afcon_schedule_filters_v1';
  static final _fallbackStart = DateTime.utc(2027, 6, 9);
  static final _fallbackEnd = DateTime.utc(2027, 7, 7);

  final ScrollController _scrollController = ScrollController();

  _ScheduleFilters _filters = const _ScheduleFilters();
  int _view = 0; // 0 jour · 1 semaine · 2 mois · 3 équipe · 4 compétition
  DateTime? _pickedDay;
  DateTime? _focusedDay;
  DateTime? _weekAnchor;

  @override
  void initState() {
    super.initState();
    if (widget.initialTeamId != null) {
      _filters = _filters.copyWith(teamId: widget.initialTeamId);
    }
    _scrollController.addListener(_onScroll);
    unawaited(AfconTimezoneService.ensureInitialized());
    Future.microtask(
        () => ref.read(afconNotifierProvider.notifier).ensureLoaded());
    _loadFilters();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFilters() async {
    try {
      final box = Hive.isBoxOpen(_boxName)
          ? Hive.box<String>(_boxName)
          : await Hive.openBox<String>(_boxName);
      final raw = box.get(_filtersKey);
      if (!mounted || raw == null) return;
      setState(() => _filters = _ScheduleFilters.fromJson(jsonDecode(raw)));
    } catch (_) {}
  }

  Future<void> _saveFilters() async {
    try {
      final box = Hive.isBoxOpen(_boxName)
          ? Hive.box<String>(_boxName)
          : await Hive.openBox<String>(_boxName);
      await box.put(_filtersKey, jsonEncode(_filters.toJson()));
    } catch (_) {}
  }

  void _onScroll() {
    final state = ref.read(afconNotifierProvider);
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 400 &&
        state.hasMoreMatches &&
        !state.isLoadingMore) {
      unawaited(ref.read(afconNotifierProvider.notifier).loadMoreMatches());
    }
  }

  (DateTime, DateTime) _bounds(AfconState state) {
    if (state.matches.isEmpty) return (_fallbackStart, _fallbackEnd);
    var min = state.matches.first.scheduledAt;
    var max = min;
    for (final m in state.matches) {
      if (m.scheduledAt.isBefore(min)) min = m.scheduledAt;
      if (m.scheduledAt.isAfter(max)) max = m.scheduledAt;
    }
    final mode = ref.read(afconTimezoneProvider).mode;
    return (
      AfconTimezoneService.dayKey(min, mode).subtract(const Duration(days: 1)),
      AfconTimezoneService.dayKey(max, mode).add(const Duration(days: 1)),
    );
  }

  /// Jour effectif : choix utilisateur, sinon aujourd'hui s'il est dans le
  /// tournoi, sinon PREMIER jour de match (fini l'écran vide à l'arrivée).
  DateTime _effectiveDay(AfconState state, AfconClockMode mode) {
    if (_pickedDay != null) return _pickedDay!;
    final (first, last) = _bounds(state);
    final today = AfconTimezoneService.dayKey(DateTime.now(), mode);
    if (!today.isBefore(first) && !today.isAfter(last)) return today;
    if (state.matches.isEmpty) return first;
    var min = state.matches.first.scheduledAt;
    for (final m in state.matches) {
      if (m.scheduledAt.isBefore(min)) min = m.scheduledAt;
    }
    return AfconTimezoneService.dayKey(min, mode);
  }

  List<AfconMatch> _filtered(AfconState state, AfconFavoritesState fav) {
    final q = _filters.query.trim().toLowerCase();
    final hostStadiumIds = _filters.host == null
        ? null
        : state.stadiumsById.values
            .where((s) => s.country == _filters.host)
            .map((s) => s.id)
            .toSet();

    final out = state.matches.where((m) {
      switch (_filters.stage) {
        case _StageFilter.group:
          if (m.stage != CompetitionStage.groupStage) return false;
        case _StageFilter.knockout:
          if (m.stage == CompetitionStage.groupStage) return false;
        case _StageFilter.all:
          break;
      }
      if (_filters.group != null && m.groupLetter != _filters.group) {
        return false;
      }
      if (hostStadiumIds != null && !hostStadiumIds.contains(m.stadiumId)) {
        return false;
      }
      if (_filters.teamId != null &&
          m.homeTeamId != _filters.teamId &&
          m.awayTeamId != _filters.teamId) return false;
      switch (_filters.status) {
        case _StatusFilter.upcoming:
          if (m.status != MatchStatus.upcoming) return false;
        case _StatusFilter.live:
          if (!m.status.isLive) return false;
        case _StatusFilter.finished:
          if (!m.status.isCompleted) return false;
        case _StatusFilter.all:
          break;
      }
      if (_filters.favoritesOnly &&
          !fav.isFollowed(m.id) &&
          !fav.involvesFavoriteTeam(m)) return false;
      if (q.isNotEmpty) {
        final home = state.teamById(m.homeTeamId);
        final away = state.teamById(m.awayTeamId);
        final stadium = state.stadiumById(m.stadiumId);
        final haystack = [
          home?.name, home?.shortName, away?.name, away?.shortName,
          stadium?.name, stadium?.city,
        ].whereType<String>().join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return out;
  }

  void _openMatch(String id) {
    HapticFeedback.lightImpact();
    context.pushNamed('afconMatch', pathParameters: {'matchId': id});
  }

  String _fmt(String pattern, DateTime d) {
    try {
      return DateFormat(pattern, 'fr_FR').format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: AfconLight.navy,
      content: Text(msg, style: const TextStyle(color: Colors.white)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final fav = ref.watch(afconFavoritesProvider);
    final prefs = ref.watch(afconTimezoneProvider);
    final matches = _filtered(state, fav);
    final (firstDay, lastDay) = _bounds(state);
    final day = _effectiveDay(state, prefs.mode);
    final focused = _focusedDay ?? day;
    final week = _weekAnchor ?? _mondayOf(day);

    return Scaffold(
      backgroundColor: AfconLight.background,
      appBar: AppBar(
        backgroundColor: AfconLight.background,
        elevation: 0,
        centerTitle: false,
        title: const Text('Calendrier', style: AfconLight.appBarTitle),
        actions: [
          TextButton.icon(
            onPressed: () {
              ref.read(afconTimezoneProvider.notifier).cycleMode();
              HapticFeedback.selectionClick();
            },
            icon: const Icon(Icons.public,
                size: 15, color: AfconLight.royal),
            label: Text(prefs.mode.code,
                style: AfconLight.badge.copyWith(color: AfconLight.royal)),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share, color: AfconLight.navy),
            color: AfconLight.card,
            tooltip: 'Exporter (.ics)',
            onSelected: (v) => _export(v, matches, state),
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'filtered',
                  child: Text('Exporter la vue filtrée (.ics)',
                      style: TextStyle(color: AfconLight.textDark))),
              PopupMenuItem(
                  value: 'all',
                  child: Text('Tout le tournoi (.ics)',
                      style: TextStyle(color: AfconLight.textDark))),
            ],
          ),
          Badge(
            isLabelVisible: _filters.activeCount > 0,
            label: Text('${_filters.activeCount}'),
            backgroundColor: AfconLight.royal,
            child: IconButton(
              icon: const Icon(Icons.filter_list, color: AfconLight.navy),
              tooltip: 'Filtres',
              onPressed: () => _openFilterSheet(state),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: state.isLoading && state.matches.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AfconLight.royal))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: AfconSegmented(
                    labels: const [
                      'Jour', 'Semaine', 'Mois', 'Équipe', 'Compétition'
                    ],
                    index: _view,
                    scrollable: true,
                    onChanged: (i) => setState(() => _view = i),
                  ),
                ),
                if (_filters.activeCount > 0) _activeChips(state),
                Expanded(
                  child: RefreshIndicator(
                    color: AfconLight.royal,
                    onRefresh: () =>
                        ref.read(afconNotifierProvider.notifier).refreshMatches(),
                    child: switch (_view) {
                      0 => _dayView(matches, state, day, firstDay, lastDay,
                          prefs.mode),
                      1 => _weekView(matches, state, week, firstDay, lastDay,
                          prefs.mode),
                      2 => _monthView(matches, state, day, focused, firstDay,
                          lastDay, prefs.mode),
                      3 => _teamView(matches, state),
                      _ => _stageView(matches, state),
                    },
                  ),
                ),
                if (state.isLoadingMore)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AfconLight.royal),
                    ),
                  ),
              ],
            ),
    );
  }

  static DateTime _mondayOf(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day)
          .subtract(Duration(days: d.weekday - 1));

  // ─── Chips filtres actifs (clair) ───

  Widget _activeChips(AfconState state) {
    final chips = <Widget>[];
    void add(String label, VoidCallback remove) => chips.add(InputChip(
          label: Text(label,
              style: AfconLight.badge.copyWith(color: AfconLight.textDark)),
          backgroundColor: AfconLight.card,
          side: const BorderSide(color: AfconLight.outline),
          deleteIconColor: AfconLight.royal,
          onDeleted: () {
            remove();
            unawaited(_saveFilters());
          },
        ));

    if (_filters.stage != _StageFilter.all) {
      add(
          _filters.stage == _StageFilter.group ? 'Groupes' : 'Élimination',
          () => setState(
              () => _filters = _filters.copyWith(stage: _StageFilter.all)));
    }
    if (_filters.group != null) {
      add('Groupe ${_filters.group!.name.toUpperCase()}',
          () => setState(() => _filters = _filters.copyWith(clearGroup: true)));
    }
    if (_filters.host != null) {
      add('${_filters.host!.flagEmoji} Hôte',
          () => setState(() => _filters = _filters.copyWith(clearHost: true)));
    }
    if (_filters.teamId != null) {
      add(state.teamById(_filters.teamId!)?.shortName ?? 'Équipe',
          () => setState(() => _filters = _filters.copyWith(clearTeam: true)));
    }
    if (_filters.status != _StatusFilter.all) {
      add(_filters.status.name,
          () => setState(
              () => _filters = _filters.copyWith(status: _StatusFilter.all)));
    }
    if (_filters.favoritesOnly) {
      add('⭐ Favoris',
          () => setState(
              () => _filters = _filters.copyWith(favoritesOnly: false)));
    }
    if (_filters.query.trim().isNotEmpty) {
      add('« ${_filters.query} »',
          () => setState(() => _filters = _filters.copyWith(query: '')));
    }
    chips.add(TextButton(
      onPressed: () {
        setState(() => _filters = const _ScheduleFilters());
        unawaited(_saveFilters());
      },
      child: const Text('Tout effacer',
          style: TextStyle(color: AfconLight.liveRed)),
    ));

    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final c in chips)
            Padding(padding: const EdgeInsets.only(right: 6), child: c),
        ],
      ),
    );
  }

  // ─── VUE JOUR ───

  Widget _dayView(List<AfconMatch> matches, AfconState state, DateTime day,
      DateTime first, DateTime last, AfconClockMode mode) {
    final dayMatches = matches
        .where((m) => AfconTimezoneService.dayKey(m.scheduledAt, mode) == day)
        .toList();
    final days = <DateTime>[];
    var d = first;
    while (!d.isAfter(last) && days.length < 62) {
      days.add(d);
      d = d.add(const Duration(days: 1));
    }

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        AfconSegmented(
          labels: const ['Tous', 'Phase de groupes', 'Phase finale'],
          index: _filters.stage.index,
          onChanged: (i) {
            setState(() => _filters =
                _filters.copyWith(stage: _StageFilter.values[i]));
            unawaited(_saveFilters());
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final dd = days[i];
              final selected = dd == day;
              final count = matches
                  .where((m) =>
                      AfconTimezoneService.dayKey(m.scheduledAt, mode) == dd)
                  .length;
              return InkWell(
                borderRadius: BorderRadius.circular(AfconLight.rChip),
                onTap: () => setState(() => _pickedDay = dd),
                child: Container(
                  width: 64,
                  decoration: BoxDecoration(
                    color: selected ? AfconLight.royal : AfconLight.card,
                    borderRadius: BorderRadius.circular(AfconLight.rChip),
                    border: Border.all(
                        color:
                            selected ? AfconLight.royal : AfconLight.outline),
                    boxShadow: selected ? null : AfconLight.softShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_fmt('EEE', dd),
                          style: AfconLight.badge.copyWith(
                              fontSize: 9,
                              color: selected
                                  ? Colors.white70
                                  : AfconLight.muted)),
                      Text(_fmt('dd', dd),
                          style: AfconLight.cardTitle.copyWith(
                              fontSize: 17,
                              color: selected
                                  ? Colors.white
                                  : AfconLight.textDark)),
                      Text(count > 0 ? '$count' : '—',
                          style: AfconLight.badge.copyWith(
                              fontSize: 8,
                              color: selected
                                  ? Colors.white70
                                  : AfconLight.faint)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        AfconLightCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AfconNavyHeader(
                title: 'Matchs du ${_fmt('dd MMMM yyyy', day)}',
                actionLabel: 'Aujourd\'hui',
                onAction: () => setState(() => _pickedDay =
                    AfconTimezoneService.dayKey(DateTime.now(), mode)),
              ),
              if (dayMatches.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.event_busy,
                          size: 44, color: AfconLight.faint),
                      const SizedBox(height: 10),
                      const Text('Aucun match ce jour',
                          style: AfconLight.sectionTitle),
                      const SizedBox(height: 6),
                      const Text('Sélectionnez une autre date du calendrier.',
                          style: AfconLight.body,
                          textAlign: TextAlign.center),
                    ],
                  ),
                )
              else
                for (final m in dayMatches)
                  _MatchLine(match: m, state: state, onOpen: _openMatch),
            ],
          ),
        ),
      ],
    );
  }

  // ─── VUE SEMAINE ───

  Widget _weekView(List<AfconMatch> matches, AfconState state, DateTime week,
      DateTime first, DateTime last, AfconClockMode mode) {
    final weekEnd = week.add(const Duration(days: 6));
    final weekMatches = matches.where((m) {
      final k = AfconTimezoneService.dayKey(m.scheduledAt, mode);
      return !k.isBefore(week) && !k.isAfter(weekEnd);
    }).toList();
    final byDay = <DateTime, List<AfconMatch>>{};
    for (final m in weekMatches) {
      byDay
          .putIfAbsent(
              AfconTimezoneService.dayKey(m.scheduledAt, mode), () => [])
          .add(m);
    }
    final days = byDay.keys.toList()..sort();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: AfconLight.royal),
              onPressed: week.isAfter(first)
                  ? () => setState(
                      () => _weekAnchor = week.subtract(const Duration(days: 7)))
                  : null,
            ),
            Expanded(
              child: Text(
                AfconTimezoneService.weekRange(week, weekEnd),
                textAlign: TextAlign.center,
                style: AfconLight.sectionTitle,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: AfconLight.royal),
              onPressed: weekEnd.isBefore(last)
                  ? () => setState(
                      () => _weekAnchor = week.add(const Duration(days: 7)))
                  : null,
            ),
          ],
        ),
        if (days.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
                child: Text('Aucun match cette semaine',
                    style: AfconLight.body)),
          )
        else
          for (final d in days) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(_fmt('EEEE dd MMMM', d),
                  style: AfconLight.cardTitle
                      .copyWith(color: AfconLight.royal)),
            ),
            AfconLightCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final m in byDay[d]!)
                    _MatchLine(
                        match: m, state: state, onOpen: _openMatch,
                        compact: true),
                ],
              ),
            ),
          ],
      ],
    );
  }

  // ─── VUE MOIS ───

  Widget _monthView(List<AfconMatch> matches, AfconState state, DateTime day,
      DateTime focused, DateTime first, DateTime last, AfconClockMode mode) {
    final dayMatches = matches
        .where((m) => AfconTimezoneService.dayKey(m.scheduledAt, mode) == day)
        .toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        AfconMonthCalendar(
          matches: matches,
          selectedDay: day,
          focusedDay: focused,
          firstDay: first,
          lastDay: last,
          onDaySelected: (selected, f) => setState(() {
            _pickedDay = DateTime.utc(selected.year, selected.month, selected.day);
            _focusedDay = f;
          }),
          onPageChanged: (f) => setState(() => _focusedDay = f),
        ),
        const SizedBox(height: 14),
        AfconLightCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AfconNavyHeader(
                title:
                    '${dayMatches.length} match${dayMatches.length > 1 ? 's' : ''} · '
                    '${_fmt('dd MMM', day)}',
                actionLabel: 'Vue jour',
                onAction: () => setState(() => _view = 0),
              ),
              if (dayMatches.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('Aucun match — touchez une date du calendrier.',
                      style: AfconLight.body),
                )
              else
                for (final m in dayMatches)
                  _MatchLine(
                      match: m, state: state, onOpen: _openMatch,
                      compact: true),
            ],
          ),
        ),
      ],
    );
  }

  // ─── VUE ÉQUIPE ───

  Widget _teamView(List<AfconMatch> matches, AfconState state) {
    final byTeam = <String, List<AfconMatch>>{};
    for (final m in matches) {
      byTeam.putIfAbsent(m.homeTeamId, () => []).add(m);
      byTeam.putIfAbsent(m.awayTeamId, () => []).add(m);
    }
    final entries = byTeam.entries
        .map((e) => (team: state.teamById(e.key), matches: e.value))
        .where((e) => e.team != null)
        .toList()
      ..sort((a, b) => a.team!.name.compareTo(b.team!.name));

    if (entries.isEmpty) {
      return const Center(
          child: Text('Aucune équipe ne correspond aux filtres',
              style: AfconLight.body));
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final team = entries[i].team!;
        final isFav = ref.watch(isTeamFavoriteProvider(team.id));
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AfconLightCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: team.flagUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Center(
                                child: Text(team.country.flagEmoji,
                                    style: const TextStyle(fontSize: 16))),
                            errorWidget: (_, __, ___) => Center(
                                child: Text(team.country.flagEmoji,
                                    style: const TextStyle(fontSize: 16))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(team.name, style: AfconLight.cardTitle),
                            Text(
                                '${entries[i].matches.length} match'
                                '${entries[i].matches.length > 1 ? 's' : ''}',
                                style: AfconLight.caption),
                          ],
                        ),
                      ),
                      if (team.country.isHost)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AfconLight.yellowTint,
                            borderRadius:
                                BorderRadius.circular(AfconLight.rPill),
                          ),
                          child: Text('HÔTE',
                              style: AfconLight.badge.copyWith(
                                  fontSize: 8, color: AfconLight.goldDeep)),
                        ),
                      IconButton(
                        tooltip:
                            isFav ? 'Retirer des favoris' : 'Ajouter aux favoris',
                        icon: Icon(
                            isFav
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: isFav
                                ? AfconLight.goldDeep
                                : AfconLight.faint),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(afconFavoritesProvider.notifier)
                              .toggleFavoriteTeam(team.id);
                        },
                      ),
                      IconButton(
                        tooltip: 'Suivre tous les matchs de l\'équipe',
                        icon: const Icon(Icons.notifications_active_outlined,
                            color: AfconLight.royal),
                        onPressed: () {
                          final count = ref
                              .read(afconFavoritesProvider.notifier)
                              .followTeamMatches(team.id, state.matches);
                          _snack(count > 0
                              ? '🔔 $count match${count > 1 ? 's' : ''} suivi'
                                  '${count > 1 ? 's' : ''} pour ${team.shortName}'
                              : 'Tous les matchs à venir sont déjà suivis');
                        },
                      ),
                    ],
                  ),
                ),
                for (final m in entries[i].matches)
                  _MatchLine(
                      match: m, state: state, onOpen: _openMatch,
                      compact: true),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── VUE COMPÉTITION ───

  Widget _stageView(List<AfconMatch> matches, AfconState state) {
    if (matches.isEmpty) {
      return const Center(
          child: Text('Aucun match ne correspond aux filtres',
              style: AfconLight.body));
    }
    Color stageColor(CompetitionStage s) {
      switch (s) {
        case CompetitionStage.groupStage:
          return AfconLight.royal;
        case CompetitionStage.roundOf16:
          return AfconLight.violet;
        case CompetitionStage.quarterFinal:
          return AfconLight.amber;
        case CompetitionStage.semiFinal:
          return AfconLight.goldDeep;
        case CompetitionStage.thirdPlace:
          return AfconLight.muted;
        case CompetitionStage.finalMatch:
          return AfconLight.goldDeep;
      }
    }

    final children = <Widget>[];
    for (final stage in CompetitionStage.values) {
      final stageMatches = matches.where((m) => m.stage == stage).toList();
      if (stageMatches.isEmpty) continue;
      final color = stageColor(stage);
      children.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Row(
          children: [
            Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 10),
            Text(_stageLabel(stage), style: AfconLight.sectionTitle),
            const Spacer(),
            Text('${stageMatches.length}',
                style: AfconLight.badge.copyWith(color: color)),
          ],
        ),
      ));

      if (stage == CompetitionStage.groupStage) {
        final byGroup = <GroupLetter, List<AfconMatch>>{};
        for (final m in stageMatches) {
          if (m.groupLetter != null) {
            byGroup.putIfAbsent(m.groupLetter!, () => []).add(m);
          }
        }
        final letters = byGroup.keys.toList()
          ..sort((a, b) => a.index.compareTo(b.index));
        for (final letter in letters) {
          children.add(Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4, left: 14),
            child: Text('Groupe ${letter.name.toUpperCase()}',
                style: AfconLight.cardTitle.copyWith(color: AfconLight.royal)),
          ));
          children.add(AfconLightCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final m in byGroup[letter]!)
                  _MatchLine(
                      match: m, state: state, onOpen: _openMatch,
                      compact: true),
              ],
            ),
          ));
        }
      } else {
        children.add(AfconLightCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final m in stageMatches)
                _MatchLine(
                    match: m, state: state, onOpen: _openMatch, compact: true),
            ],
          ),
        ));
      }
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: children,
    );
  }

  static String _stageLabel(CompetitionStage s) {
    switch (s) {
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

  // ─── Export ICS ───

  Future<void> _export(
      String what, List<AfconMatch> filtered, AfconState state) async {
    try {
      final ics = what == 'all'
          ? AfconIcsService.buildTournamentIcs(state.matches,
              teams: state.teamsById, stadiums: state.stadiumsById)
          : AfconIcsService.buildIcs(filtered,
              teams: state.teamsById,
              stadiums: state.stadiumsById,
              calendarName: 'CAN 2027 — Vue filtrée');
      await AfconIcsService.shareIcs(ics,
          filename: what == 'all' ? 'CAN2027_tournoi' : 'CAN2027_selection');
    } catch (e) {
      _snack('Export impossible : $e');
    }
  }

  // ─── Sheet filtres (clair) ───

  void _openFilterSheet(AfconState state) {
    var temp = _filters;
    final queryController = TextEditingController(text: _filters.query);
    final letters = state.matches
        .map((m) => m.groupLetter)
        .whereType<GroupLetter>()
        .toSet()
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final teams = state.teamsById.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Widget section(String title) => Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(title,
                    style: AfconLight.caption
                        .copyWith(color: AfconLight.muted)),
              );
          Widget chip(String label, bool selected, VoidCallback onTap) =>
              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 6),
                child: ChoiceChip(
                  label: Text(label,
                      style: AfconLight.badge.copyWith(
                          color: selected
                              ? AfconLight.royal
                              : AfconLight.muted)),
                  selected: selected,
                  selectedColor: AfconLight.sky,
                  backgroundColor: AfconLight.background,
                  side: BorderSide(
                      color: selected
                          ? AfconLight.royal
                          : AfconLight.outline),
                  onSelected: (_) => setSheetState(onTap),
                ),
              );

          return SafeArea(
            child: Container(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85),
              decoration: const BoxDecoration(
                color: AfconLight.card,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AfconLight.outline,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text('Filtres du calendrier',
                          style: AfconLight.sectionTitle),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setSheetState(() {
                          temp = const _ScheduleFilters();
                          queryController.clear();
                        }),
                        child: const Text('Réinitialiser',
                            style: TextStyle(color: AfconLight.liveRed)),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: queryController,
                            style:
                                const TextStyle(color: AfconLight.textDark),
                            decoration: InputDecoration(
                              hintText: 'Équipe, stade, ville…',
                              hintStyle: AfconLight.caption,
                              prefixIcon: const Icon(Icons.search,
                                  color: AfconLight.royal),
                              filled: true,
                              fillColor: AfconLight.background,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AfconLight.rChip),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (v) => temp = temp.copyWith(query: v),
                          ),
                          section('Phase'),
                          Wrap(children: [
                            chip('Toutes', temp.stage == _StageFilter.all,
                                () => temp = temp.copyWith(stage: _StageFilter.all)),
                            chip('Groupes', temp.stage == _StageFilter.group,
                                () => temp = temp.copyWith(stage: _StageFilter.group)),
                            chip('Élimination',
                                temp.stage == _StageFilter.knockout,
                                () => temp = temp.copyWith(stage: _StageFilter.knockout)),
                          ]),
                          if (letters.isNotEmpty) ...[
                            section('Groupe'),
                            Wrap(children: [
                              for (final l in letters)
                                chip(
                                    l.name.toUpperCase(),
                                    temp.group == l,
                                    () => temp = temp.group == l
                                        ? temp.copyWith(clearGroup: true)
                                        : temp.copyWith(group: l)),
                            ]),
                          ],
                          section('Pays hôte'),
                          Wrap(children: [
                            for (final c in const [
                              AfconCountry.kenya,
                              AfconCountry.uganda,
                              AfconCountry.tanzania,
                            ])
                              chip(
                                  '${c.flagEmoji} ${c.name}',
                                  temp.host == c,
                                  () => temp = temp.host == c
                                      ? temp.copyWith(clearHost: true)
                                      : temp.copyWith(host: c)),
                          ]),
                          section('Équipe'),
                          DropdownButtonFormField<String?>(
                            value: temp.teamId,
                            dropdownColor: AfconLight.card,
                            style:
                                const TextStyle(color: AfconLight.textDark),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AfconLight.background,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AfconLight.rChip),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: null,
                                  child: Text('Toutes les équipes')),
                              for (final t in teams)
                                DropdownMenuItem(
                                    value: t.id,
                                    child: Text(
                                        '${t.country.flagEmoji} ${t.name}')),
                            ],
                            onChanged: (v) => setSheetState(() => temp =
                                v == null
                                    ? temp.copyWith(clearTeam: true)
                                    : temp.copyWith(teamId: v)),
                          ),
                          section('Statut'),
                          Wrap(children: [
                            chip('Tous', temp.status == _StatusFilter.all,
                                () => temp = temp.copyWith(status: _StatusFilter.all)),
                            chip('À venir',
                                temp.status == _StatusFilter.upcoming,
                                () => temp = temp.copyWith(status: _StatusFilter.upcoming)),
                            chip('🔴 Live', temp.status == _StatusFilter.live,
                                () => temp = temp.copyWith(status: _StatusFilter.live)),
                            chip('Terminés',
                                temp.status == _StatusFilter.finished,
                                () => temp = temp.copyWith(status: _StatusFilter.finished)),
                          ]),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            activeColor: AfconLight.royal,
                            title: const Text('⭐ Favoris uniquement',
                                style: AfconLight.cardTitle),
                            subtitle: const Text(
                                'Matchs suivis + équipes favorites',
                                style: AfconLight.caption),
                            value: temp.favoritesOnly,
                            onChanged: (v) => setSheetState(
                                () => temp = temp.copyWith(favoritesOnly: v)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AfconLight.royal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AfconLight.rChip)),
                      ),
                      onPressed: () {
                        setState(() => _filters = temp);
                        unawaited(_saveFilters());
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Appliquer',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧾 LIGNE MATCH (claire, pro) — drapeaux · heure/score · stade · 🔔
// ═══════════════════════════════════════════════════════════════════════════

class _MatchLine extends ConsumerWidget {
  const _MatchLine({
    required this.match,
    required this.state,
    required this.onOpen,
    this.compact = false,
  });

  final AfconMatch match;
  final AfconState state;
  final void Function(String) onOpen;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final stadium = state.stadiumById(match.stadiumId);
    final live = match.status.isLive;
    final finished = match.status.isCompleted;
    final followed = ref.watch(isMatchFollowedProvider(match.id));
    final prefs = ref.watch(afconTimezoneProvider);

    return InkWell(
      onTap: () => onOpen(match.id),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: 14, vertical: compact ? 9 : 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AfconLight.outline)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: live
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: AfconLight.liveRed,
                        borderRadius:
                            BorderRadius.circular(AfconLight.rPill),
                      ),
                      child: Text('LIVE',
                          style: AfconLight.badge
                              .copyWith(fontSize: 8, color: Colors.white)),
                    )
                  : Text(
                      finished
                          ? match.displayScore
                          : AfconTimezoneService.hourLabel(
                                  match.scheduledAt, prefs)
                              .split(' · ')
                              .first,
                      style: AfconLight.badge.copyWith(
                          fontSize: compact ? 10 : 12,
                          color: finished
                              ? AfconLight.textDark
                              : AfconLight.royal),
                    ),
            ),
            const SizedBox(width: 8),
            Text(home?.country.flagEmoji ?? '🏳️',
                style: TextStyle(fontSize: compact ? 16 : 20)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(home?.shortName ?? 'À définir',
                  style: AfconLight.cardTitle
                      .copyWith(fontSize: compact ? 12 : 13),
                  overflow: TextOverflow.ellipsis),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                finished || live ? match.displayScore : 'vs',
                style: AfconLight.badge.copyWith(
                    fontSize: compact ? 10 : 12,
                    color: live
                        ? AfconLight.liveRed
                        : AfconLight.textDark),
              ),
            ),
            Expanded(
              child: Text(away?.shortName ?? 'À définir',
                  style: AfconLight.cardTitle
                      .copyWith(fontSize: compact ? 12 : 13),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 6),
            Text(away?.country.flagEmoji ?? '🏳️',
                style: TextStyle(fontSize: compact ? 16 : 20)),
            if (!compact) ...[
              const SizedBox(width: 8),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: EdgeInsets.zero,
                iconSize: 18,
                tooltip: followed ? 'Rappels activés' : 'Suivre ce match',
                icon: Icon(
                    followed
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: followed
                        ? AfconLight.goldDeep
                        : AfconLight.faint),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(afconFavoritesProvider.notifier)
                      .toggleFollowMatch(match);
                },
              ),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right,
                color: AfconLight.royal, size: 18),
          ],
        ),
      ),
    );
  }
}
