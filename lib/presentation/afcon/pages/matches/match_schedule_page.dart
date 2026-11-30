// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/matches/match_schedule_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📅 CALENDRIER CAN 2027 — v2 (remplace l'existant, route inchangée)
// ─ 5 vues : Jour · Semaine · Mois · Équipe · Compétition
// ─ Filtres combinables PERSISTÉS (Hive) : phase, groupe, pays hôte, équipe,
//   statut, favoris uniquement, recherche texte
// ─ Double fuseau EAT ↔ local (bouton 🌍), export .ics de la vue filtrée
// ─ Bornes du tournoi DÉRIVÉES DES DONNÉES (fini le hardcode)
// ─ « Suivre toute l'équipe » + ⭐ favoris, pagination, pull-to-refresh
// ─ Cartes unifiées AfconMatchCard (charte afcon_home_page.dart)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/afcon_match_theme.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_favorites_provider.dart';
import '../../providers/afcon_match_provider.dart';
import '../../services/afcon_ics_service.dart';
import '../../services/afcon_timezone_service.dart';
import '../../widgets/match_card.dart';
import '../../widgets/month_calendar_widget.dart';

// ─── Filtres (enums locaux, JSON tolérant) ───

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
          ? AfconCountry.values.firstWhere(
              (c) => c.name == json['host'],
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

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE
// ═══════════════════════════════════════════════════════════════════════════

class MatchSchedulePage extends ConsumerStatefulWidget {
  const MatchSchedulePage({super.key, this.initialTeamId});
  final String? initialTeamId;

  @override
  ConsumerState<MatchSchedulePage> createState() => _MatchSchedulePageState();
}

class _MatchSchedulePageState extends ConsumerState<MatchSchedulePage>
    with TickerProviderStateMixin {
  static const _boxName = 'afcon_prefs';
  static const _filtersKey = 'afcon_schedule_filters_v1';

  // Fallback uniquement si aucune donnée (sera centralisé en paire 10).
  static final _fallbackStart = DateTime.utc(2027, 6, 9);
  static final _fallbackEnd = DateTime.utc(2027, 7, 7);

  late final TabController _tabController =
      TabController(length: 5, vsync: this);
  final ScrollController _scrollController = ScrollController();
  final ScrollController _stripController = ScrollController();

  _ScheduleFilters _filters = const _ScheduleFilters();
  DateTime _selectedDay = AfconTimezoneService.dayKey(
      DateTime.now(), AfconClockMode.eat);
  late DateTime _focusedDay = _selectedDay;
  late DateTime _weekAnchor = _mondayOf(_selectedDay);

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
    _tabController.dispose();
    _scrollController.dispose();
    _stripController.dispose();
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

  static DateTime _mondayOf(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  // ─── Bornes data-driven ───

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

  // ─── Filtrage ───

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

  void _selectDay(DateTime day, {bool jumpToDayView = false}) {
    setState(() {
      _selectedDay = DateTime.utc(day.year, day.month, day.day);
      _focusedDay = _selectedDay;
      _weekAnchor = _mondayOf(_selectedDay);
    });
    if (jumpToDayView) _tabController.animateTo(0);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🏗️ BUILD
  // ═══════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final fav = ref.watch(afconFavoritesProvider);
    final prefs = ref.watch(afconTimezoneProvider);
    final matches = _filtered(state, fav);
    final (firstDay, lastDay) = _bounds(state);

    return Scaffold(
      backgroundColor: AfconMatchTheme.midnightBlack,
      appBar: AppBar(
        backgroundColor: AfconMatchTheme.midnightBlack,
        title: const Text('Calendrier CAN 2027',
            style: AfconMatchTheme.heroTitle),
        actions: [
          // 🌍 Bascule fuseau
          TextButton.icon(
            onPressed: () {
              ref.read(afconTimezoneProvider.notifier).cycleMode();
              HapticFeedback.selectionClick();
            },
            icon: const Icon(Icons.public,
                size: 16, color: AfconMatchTheme.primaryGold),
            label: Text(prefs.mode.code,
                style: AfconMatchTheme.badge.copyWith(
                    color: AfconMatchTheme.primaryGold)),
          ),
          // 📤 Export ICS
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share,
                color: AfconMatchTheme.textSecondary),
            color: AfconMatchTheme.surface,
            tooltip: 'Exporter (.ics)',
            onSelected: (value) => _export(value, matches, state),
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: 'filtered',
                  child: Text('Exporter la vue filtrée (.ics)',
                      style: TextStyle(color: Colors.white))),
              if (_filters.teamId != null)
                const PopupMenuItem(
                    value: 'team',
                    child: Text('Exporter cette équipe (.ics)',
                        style: TextStyle(color: Colors.white))),
              const PopupMenuItem(
                  value: 'all',
                  child: Text('Tout le tournoi (.ics)',
                      style: TextStyle(color: Colors.white))),
            ],
          ),
          // 🔍 Filtres + badge compteur
          Badge(
            isLabelVisible: _filters.activeCount > 0,
            label: Text('${_filters.activeCount}'),
            backgroundColor: AfconMatchTheme.primaryGold,
            textColor: AfconMatchTheme.midnightBlack,
            child: IconButton(
              icon: const Icon(Icons.filter_list,
                  color: AfconMatchTheme.primaryGold),
              tooltip: 'Filtres',
              onPressed: () => _openFilterSheet(state),
            ),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AfconMatchTheme.primaryGold,
          unselectedLabelColor: AfconMatchTheme.textFaint,
          indicatorColor: AfconMatchTheme.primaryGold,
          labelStyle: AfconMatchTheme.badge.copyWith(fontSize: 12),
          tabs: const [
            Tab(text: 'Jour'),
            Tab(text: 'Semaine'),
            Tab(text: 'Mois'),
            Tab(text: 'Équipe'),
            Tab(text: 'Compétition'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_filters.activeCount > 0) _buildActiveChips(state),
          Expanded(
            child: state.isLoading && state.matches.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AfconMatchTheme.primaryGold))
                : RefreshIndicator(
                    color: AfconMatchTheme.primaryGold,
                    onRefresh: () =>
                        ref.read(afconNotifierProvider.notifier).refreshMatches(),
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _DayView(
                          matches: matches,
                          state: state,
                          selectedDay: _selectedDay,
                          firstDay: firstDay,
                          lastDay: lastDay,
                          stripController: _stripController,
                          onSelectDay: _selectDay,
                          onOpenMatch: _openMatch,
                        ),
                        _WeekView(
                          matches: matches,
                          state: state,
                          weekAnchor: _weekAnchor,
                          firstDay: firstDay,
                          lastDay: lastDay,
                          onShiftWeek: (delta) => setState(() =>
                              _weekAnchor =
                                  _weekAnchor.add(Duration(days: 7 * delta))),
                          onOpenMatch: _openMatch,
                        ),
                        _MonthView(
                          matches: matches,
                          state: state,
                          selectedDay: _selectedDay,
                          focusedDay: _focusedDay,
                          firstDay: firstDay,
                          lastDay: lastDay,
                          onSelectDay: _selectDay,
                          onPageChanged: (f) =>
                              setState(() => _focusedDay = f),
                          onOpenMatch: _openMatch,
                        ),
                        _TeamView(
                          matches: matches,
                          state: state,
                          onOpenMatch: _openMatch,
                        ),
                        _StageView(
                          matches: matches,
                          state: state,
                          onOpenMatch: _openMatch,
                        ),
                      ],
                    ),
                  ),
          ),
          if (state.isLoadingMore)
            const Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AfconMatchTheme.primaryGold),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Chips filtres actifs ───

  Widget _buildActiveChips(AfconState state) {
    final chips = <Widget>[];
    void add(String label, VoidCallback remove) => chips.add(
          InputChip(
            label: Text(label, style: AfconMatchTheme.badge),
            backgroundColor: AfconMatchTheme.primaryGold.withOpacity(0.15),
            deleteIconColor: AfconMatchTheme.primaryGold,
            onDeleted: () {
              remove();
              unawaited(_saveFilters());
            },
          ),
        );

    if (_filters.stage != _StageFilter.all) {
      add(
          _filters.stage == _StageFilter.group
              ? 'Groupes'
              : 'Élimination',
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
          style: TextStyle(color: AfconMatchTheme.passionateRed)),
    ));

    return SizedBox(
      height: 44,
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

  // ─── Export ICS ───

  Future<void> _export(
      String what, List<AfconMatch> filtered, AfconState state) async {
    try {
      String ics;
      String filename;
      switch (what) {
        case 'team':
          ics = AfconIcsService.buildTeamIcs(_filters.teamId!, state.matches,
              teams: state.teamsById, stadiums: state.stadiumsById);
          filename = 'CAN2027_equipe';
        case 'all':
          ics = AfconIcsService.buildTournamentIcs(state.matches,
              teams: state.teamsById, stadiums: state.stadiumsById);
          filename = 'CAN2027_tournoi';
        default:
          ics = AfconIcsService.buildIcs(filtered,
              teams: state.teamsById,
              stadiums: state.stadiumsById,
              calendarName: 'CAN 2027 — Vue filtrée');
          filename = 'CAN2027_selection';
      }
      await AfconIcsService.shareIcs(ics, filename: filename);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: AfconMatchTheme.surface,
        content: Text('Export impossible : $e',
            style: const TextStyle(color: Colors.white)),
      ));
    }
  }

  // ─── Bottom sheet filtres ───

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
                padding: const EdgeInsets.only(top: 18, bottom: 8),
                child: Text(title,
                    style: AfconMatchTheme.caption.copyWith(
                        color: AfconMatchTheme.textSecondary)),
              );
          Widget chip(String label, bool selected, VoidCallback onTap) =>
              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 6),
                child: ChoiceChip(
                  label: Text(label, style: AfconMatchTheme.badge),
                  selected: selected,
                  selectedColor: AfconMatchTheme.primaryGold.withOpacity(0.2),
                  backgroundColor: Colors.white.withOpacity(0.06),
                  labelStyle: TextStyle(
                      color: selected
                          ? AfconMatchTheme.primaryGold
                          : AfconMatchTheme.textSecondary),
                  onSelected: (_) => setSheetState(onTap),
                ),
              );

          return SafeArea(
            child: Container(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85),
              decoration: const BoxDecoration(
                color: AfconMatchTheme.midnightBlack,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AfconMatchTheme.rSheet)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text('Filtres du calendrier',
                          style: AfconMatchTheme.sectionTitle),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setSheetState(() {
                          temp = const _ScheduleFilters();
                          queryController.clear();
                        }),
                        child: const Text('Réinitialiser',
                            style:
                                TextStyle(color: AfconMatchTheme.passionateRed)),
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
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Équipe, stade, ville…',
                              hintStyle: AfconMatchTheme.caption,
                              prefixIcon: const Icon(Icons.search,
                                  color: AfconMatchTheme.primaryGold),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.06),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AfconMatchTheme.rButton),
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
                            chip('Élimination', temp.stage == _StageFilter.knockout,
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
                            dropdownColor: AfconMatchTheme.surface,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.06),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AfconMatchTheme.rButton),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: null, child: Text('Toutes les équipes')),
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
                            chip('À venir', temp.status == _StatusFilter.upcoming,
                                () => temp = temp.copyWith(status: _StatusFilter.upcoming)),
                            chip('🔴 Live', temp.status == _StatusFilter.live,
                                () => temp = temp.copyWith(status: _StatusFilter.live)),
                            chip('Terminés', temp.status == _StatusFilter.finished,
                                () => temp = temp.copyWith(status: _StatusFilter.finished)),
                          ]),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            activeColor: AfconMatchTheme.primaryGold,
                            title: const Text('⭐ Favoris uniquement',
                                style: AfconMatchTheme.cardTitle),
                            subtitle: const Text(
                                'Matchs suivis + équipes favorites',
                                style: AfconMatchTheme.caption),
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
                        backgroundColor: AfconMatchTheme.primaryGold,
                        foregroundColor: AfconMatchTheme.midnightBlack,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AfconMatchTheme.rButton)),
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
// 📅 VUE JOUR — strip de dates + cartes complètes + empty state intelligent
// ═══════════════════════════════════════════════════════════════════════════

class _DayView extends ConsumerWidget {
  const _DayView({
    required this.matches,
    required this.state,
    required this.selectedDay,
    required this.firstDay,
    required this.lastDay,
    required this.stripController,
    required this.onSelectDay,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final AfconState state;
  final DateTime selectedDay;
  final DateTime firstDay;
  final DateTime lastDay;
  final ScrollController stripController;
  final void Function(DateTime, {bool jumpToDayView}) onSelectDay;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(afconTimezoneProvider);
    final mode = prefs.mode;
    final dayMatches = matches
        .where((m) =>
            AfconTimezoneService.dayKey(m.scheduledAt, mode) == selectedDay)
        .toList();

    final days = <DateTime>[];
    var d = firstDay;
    while (!d.isAfter(lastDay) && days.length < 62) {
      days.add(d);
      d = d.add(const Duration(days: 1));
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // ─── Strip de dates ───
        SizedBox(
          height: 64,
          child: ListView.builder(
            controller: stripController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: days.length,
            itemBuilder: (context, i) {
              final day = days[i];
              final selected = day == selectedDay;
              final isToday =
                  AfconTimezoneService.isToday(day, mode);
              final count = matches
                  .where((m) =>
                      AfconTimezoneService.dayKey(m.scheduledAt, mode) == day)
                  .length;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AfconMatchTheme.rCard),
                  onTap: () => onSelectDay(day),
                  child: Container(
                    width: 62,
                    decoration: BoxDecoration(
                      color: selected
                          ? AfconMatchTheme.primaryGold
                          : Colors.white.withOpacity(0.06),
                      borderRadius:
                          BorderRadius.circular(AfconMatchTheme.rCard),
                      border: Border.all(
                          color: isToday && !selected
                              ? AfconMatchTheme.primaryGold.withOpacity(0.6)
                              : Colors.transparent),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AfconTimezoneService.shortDay(day, prefs),
                          style: AfconMatchTheme.badge.copyWith(
                            fontSize: 9,
                            color: selected
                                ? AfconMatchTheme.midnightBlack
                                : AfconMatchTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count > 0 ? '$count match${count > 1 ? 's' : ''}' : '—',
                          style: AfconMatchTheme.badge.copyWith(
                            fontSize: 8,
                            color: selected
                                ? AfconMatchTheme.midnightBlack
                                : AfconMatchTheme.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                    AfconTimezoneService.dayHeader(selectedDay, prefs),
                    style: AfconMatchTheme.sectionTitle),
              ),
              TextButton(
                onPressed: () => onSelectDay(AfconTimezoneService.dayKey(
                    DateTime.now(), mode)),
                child: const Text('Aujourd\'hui',
                    style: TextStyle(color: AfconMatchTheme.primaryGold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (dayMatches.isEmpty)
          _EmptyDay(
            matches: matches,
            selectedDay: selectedDay,
            mode: mode,
            onSelectDay: onSelectDay,
            onOpenMatch: onOpenMatch,
          )
        else
          for (final m in dayMatches)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: AfconMatchCard(
                match: m,
                homeTeam: state.teamById(m.homeTeamId),
                awayTeam: state.teamById(m.awayTeamId),
                stadium: state.stadiumById(m.stadiumId),
                onTap: () => onOpenMatch(m.id),
              ),
            ),
      ],
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({
    required this.matches,
    required this.selectedDay,
    required this.mode,
    required this.onSelectDay,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final DateTime selectedDay;
  final AfconClockMode mode;
  final void Function(DateTime, {bool jumpToDayView}) onSelectDay;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context) {
    final next = matches
        .where((m) =>
            AfconTimezoneService.dayKey(m.scheduledAt, mode)
                .isAfter(selectedDay))
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(Icons.event_busy,
              size: 56, color: AfconMatchTheme.textDisabled),
          const SizedBox(height: 12),
          const Text('Aucun match ce jour',
              style: AfconMatchTheme.sectionTitle),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'Sélectionnez une autre date'
                : 'Prochain match : '
                    '${AfconTimezoneService.dayHeader(next.scheduledAt, const AfconTimezonePrefs())}',
            style: AfconMatchTheme.body,
            textAlign: TextAlign.center,
          ),
          if (next != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AfconMatchTheme.primaryGold,
                side: const BorderSide(color: AfconMatchTheme.primaryGold),
              ),
              onPressed: () => onSelectDay(
                  AfconTimezoneService.dayKey(next.scheduledAt, mode),
                  jumpToDayView: true),
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Voir le prochain match'),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📆 VUE SEMAINE
// ═══════════════════════════════════════════════════════════════════════════

class _WeekView extends ConsumerWidget {
  const _WeekView({
    required this.matches,
    required this.state,
    required this.weekAnchor,
    required this.firstDay,
    required this.lastDay,
    required this.onShiftWeek,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final AfconState state;
  final DateTime weekAnchor;
  final DateTime firstDay;
  final DateTime lastDay;
  final ValueChanged<int> onShiftWeek;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;
    final weekEnd = weekAnchor.add(const Duration(days: 6));
    final weekMatches = matches.where((m) {
      final k = AfconTimezoneService.dayKey(m.scheduledAt, mode);
      return !k.isBefore(weekAnchor) && !k.isAfter(weekEnd);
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
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left,
                  color: AfconMatchTheme.primaryGold),
              onPressed: weekAnchor.isAfter(firstDay)
                  ? () => onShiftWeek(-1)
                  : null,
            ),
            Expanded(
              child: Text(
                AfconTimezoneService.weekRange(weekAnchor, weekEnd),
                textAlign: TextAlign.center,
                style: AfconMatchTheme.sectionTitle,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right,
                  color: AfconMatchTheme.primaryGold),
              onPressed: weekEnd.isBefore(lastDay)
                  ? () => onShiftWeek(1)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (days.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text('Aucun match cette semaine',
                  style: AfconMatchTheme.body),
            ),
          )
        else
          for (final day in days) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(
                AfconTimezoneService.dayHeader(day,
                    ref.watch(afconTimezoneProvider)),
                style: AfconMatchTheme.cardTitle.copyWith(
                    color: AfconMatchTheme.primaryGold),
              ),
            ),
            Container(
              decoration: AfconMatchTheme.card(),
              child: Column(
                children: [
                  for (final m in byDay[day]!)
                    AfconMatchCard(
                      match: m,
                      homeTeam: state.teamById(m.homeTeamId),
                      awayTeam: state.teamById(m.awayTeamId),
                      variant: MatchCardVariant.compact,
                      onTap: () => onOpenMatch(m.id),
                    ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗓️ VUE MOIS
// ═══════════════════════════════════════════════════════════════════════════

class _MonthView extends ConsumerWidget {
  const _MonthView({
    required this.matches,
    required this.state,
    required this.selectedDay,
    required this.focusedDay,
    required this.firstDay,
    required this.lastDay,
    required this.onSelectDay,
    required this.onPageChanged,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final AfconState state;
  final DateTime selectedDay;
  final DateTime focusedDay;
  final DateTime firstDay;
  final DateTime lastDay;
  final void Function(DateTime, {bool jumpToDayView}) onSelectDay;
  final ValueChanged<DateTime> onPageChanged;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(afconTimezoneProvider).mode;
    final dayMatches = matches
        .where((m) =>
            AfconTimezoneService.dayKey(m.scheduledAt, mode) == selectedDay)
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        AfconMonthCalendar(
          matches: matches,
          selectedDay: selectedDay,
          focusedDay: focusedDay,
          firstDay: firstDay,
          lastDay: lastDay,
          onDaySelected: (selected, focused) => onSelectDay(selected),
          onPageChanged: onPageChanged,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                '${dayMatches.length} match${dayMatches.length > 1 ? 's' : ''} ce jour',
                style: AfconMatchTheme.cardTitle,
              ),
            ),
            TextButton(
              onPressed: () => onSelectDay(selectedDay, jumpToDayView: true),
              child: const Text('Vue jour →',
                  style: TextStyle(color: AfconMatchTheme.primaryGold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (dayMatches.isEmpty)
          const Text('Aucun match — touchez une date du calendrier.',
              style: AfconMatchTheme.body)
        else
          Container(
            decoration: AfconMatchTheme.card(),
            child: Column(
              children: [
                for (final m in dayMatches)
                  AfconMatchCard(
                    match: m,
                    homeTeam: state.teamById(m.homeTeamId),
                    awayTeam: state.teamById(m.awayTeamId),
                    variant: MatchCardVariant.compact,
                    onTap: () => onOpenMatch(m.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 👥 VUE ÉQUIPE — ⭐ favori + 🔔 suivre toute l'équipe
// ═══════════════════════════════════════════════════════════════════════════

class _TeamView extends ConsumerWidget {
  const _TeamView({
    required this.matches,
    required this.state,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final AfconState state;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              style: AfconMatchTheme.body));
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final team = entries[i].team!;
        final teamMatches = entries[i].matches;
        final isFav = ref.watch(isTeamFavoriteProvider(team.id));

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: AfconMatchTheme.card(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: team.flagUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Center(
                              child: Text(team.country.flagEmoji,
                                  style: const TextStyle(fontSize: 18))),
                          errorWidget: (_, __, ___) => Center(
                              child: Text(team.country.flagEmoji,
                                  style: const TextStyle(fontSize: 18))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(team.name, style: AfconMatchTheme.cardTitle),
                          Text(
                              '${teamMatches.length} match${teamMatches.length > 1 ? 's' : ''}',
                              style: AfconMatchTheme.caption),
                        ],
                      ),
                    ),
                    if (team.country.isHost)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: AfconMatchTheme.pill(
                            AfconMatchTheme.primaryGold),
                        child: Text('HÔTE',
                            style: AfconMatchTheme.badge.copyWith(
                                color: AfconMatchTheme.primaryGold,
                                fontSize: 8)),
                      ),
                    IconButton(
                      tooltip: isFav ? 'Retirer des favoris' : 'Ajouter aux favoris',
                      icon: Icon(
                          isFav ? Icons.star_rounded : Icons.star_border_rounded,
                          color: isFav
                              ? AfconMatchTheme.primaryGold
                              : AfconMatchTheme.textFaint),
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
                          color: AfconMatchTheme.primaryGold),
                      onPressed: () {
                        final count = ref
                            .read(afconFavoritesProvider.notifier)
                            .followTeamMatches(team.id, state.matches);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          backgroundColor: AfconMatchTheme.surface,
                          content: Text(
                              count > 0
                                  ? '🔔 $count match${count > 1 ? 's' : ''} suivi${count > 1 ? 's' : ''} pour ${team.shortName}'
                                  : 'Tous les matchs à venir sont déjà suivis',
                              style: const TextStyle(color: Colors.white)),
                        ));
                      },
                    ),
                  ],
                ),
              ),
              for (final m in teamMatches)
                AfconMatchCard(
                  match: m,
                  homeTeam: state.teamById(m.homeTeamId),
                  awayTeam: state.teamById(m.awayTeamId),
                  variant: MatchCardVariant.compact,
                  onTap: () => onOpenMatch(m.id),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🏆 VUE COMPÉTITION — phases + sous-groupes
// ═══════════════════════════════════════════════════════════════════════════

class _StageView extends StatelessWidget {
  const _StageView({
    required this.matches,
    required this.state,
    required this.onOpenMatch,
  });

  final List<AfconMatch> matches;
  final AfconState state;
  final void Function(String) onOpenMatch;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return const Center(
          child: Text('Aucun match ne correspond aux filtres',
              style: AfconMatchTheme.body));
    }

    final children = <Widget>[];
    for (final stage in CompetitionStage.values) {
      final stageMatches =
          matches.where((m) => m.stage == stage).toList();
      if (stageMatches.isEmpty) continue;
      final color = AfconMatchTheme.forStage(stage);

      children.add(Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Row(
          children: [
            Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 10),
            Text(AfconMatchTheme.stageLabel(stage),
                style: AfconMatchTheme.sectionTitle),
            const Spacer(),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: AfconMatchTheme.pill(color),
              child: Text('${stageMatches.length}',
                  style: AfconMatchTheme.badge.copyWith(color: color)),
            ),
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
          final gColor = AfconMatchTheme.forGroup(letter);
          children.add(Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4, left: 14),
            child: Text('Groupe ${letter.name.toUpperCase()}',
                style: AfconMatchTheme.cardTitle.copyWith(color: gColor)),
          ));
          children.add(Container(
            decoration: AfconMatchTheme.card(),
            child: Column(
              children: [
                for (final m in byGroup[letter]!)
                  AfconMatchCard(
                    match: m,
                    homeTeam: state.teamById(m.homeTeamId),
                    awayTeam: state.teamById(m.awayTeamId),
                    variant: MatchCardVariant.compact,
                    onTap: () => onOpenMatch(m.id),
                  ),
              ],
            ),
          ));
        }
      } else {
        children.add(Container(
          decoration: AfconMatchTheme.card(),
          child: Column(
            children: [
              for (final m in stageMatches)
                AfconMatchCard(
                  match: m,
                  homeTeam: state.teamById(m.homeTeamId),
                  awayTeam: state.teamById(m.awayTeamId),
                  variant: MatchCardVariant.compact,
                  onTap: () => onOpenMatch(m.id),
                ),
            ],
          ),
        ));
      }
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: children,
    );
  }
}
