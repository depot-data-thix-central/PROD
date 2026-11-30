// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/providers/afcon_favorites_provider.dart
// ═══════════════════════════════════════════════════════════════════════════
// ⭐ FAVORIS & SUIVI CAN 2027
// ─ Équipes favorites + matchs suivis + rappels par match (offsets H−24…H−5)
// ─ Préférences de notification globales + heures silencieuses (persistées)
// ─ Persistance Hive (box afcon_prefs), écriture débouncée 400 ms, fallback RAM
// ─ Parsing défensif versionné (v1) : jamais de crash sur données corrompues
// ─ Providers dérivés : isFavorite / isFollowed / mes équipes / mes matchs
// ─ Le service de notifications (paire 3) écoutera ce provider via ref.listen
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/afcon_models.dart';
import 'afcon_match_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🔔 RAPPEL D'UN MATCH (kickoff stocké → schedulable sans la liste des matchs)
// ═══════════════════════════════════════════════════════════════════════════

class AfconMatchReminder {
  const AfconMatchReminder({
    required this.kickoffUtc,
    this.offsetsMinutes = const [1440, 60, 15],
    this.enabled = true,
  });

  final DateTime kickoffUtc;
  final List<int> offsetsMinutes;
  final bool enabled;

  AfconMatchReminder copyWith({
    DateTime? kickoffUtc,
    List<int>? offsetsMinutes,
    bool? enabled,
  }) =>
      AfconMatchReminder(
        kickoffUtc: kickoffUtc ?? this.kickoffUtc,
        offsetsMinutes: offsetsMinutes ?? this.offsetsMinutes,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'kickoff': kickoffUtc.toIso8601String(),
        'offsets': offsetsMinutes,
        'enabled': enabled,
      };

  static AfconMatchReminder? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final kickoff = DateTime.tryParse('${json['kickoff']}')?.toUtc();
    if (kickoff == null) return null;
    return AfconMatchReminder(
      kickoffUtc: kickoff,
      offsetsMinutes: sanitizeOffsets(json['offsets']),
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
    );
  }

  /// Offsets valides : 1 min → 7 jours, dédupliqués, triés décroissant.
  static List<int> sanitizeOffsets(Object? raw) {
    const fallback = [1440, 60, 15];
    if (raw is! List) return fallback;
    final clean = raw
        .whereType<int>()
        .where((m) => m > 0 && m <= 10080)
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return clean.isEmpty ? fallback : clean;
  }

  @override
  bool operator ==(Object other) =>
      other is AfconMatchReminder &&
      other.kickoffUtc == kickoffUtc &&
      other.enabled == enabled &&
      listEquals(other.offsetsMinutes, offsetsMinutes);

  @override
  int get hashCode =>
      Object.hash(kickoffUtc, enabled, Object.hashAll(offsetsMinutes));
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ PRÉFÉRENCES DE NOTIFICATION GLOBALES
// ═══════════════════════════════════════════════════════════════════════════

class AfconNotifPrefs {
  const AfconNotifPrefs({
    this.goals = true,
    this.kickoff = true,
    this.halftime = false,
    this.fulltime = true,
    this.redCards = true,
    this.varDecisions = false,
    this.lineups = true,
    this.defaultOffsets = const [1440, 60, 15],
  });

  final bool goals;
  final bool kickoff;
  final bool halftime;
  final bool fulltime;
  final bool redCards;
  final bool varDecisions;
  final bool lineups;
  final List<int> defaultOffsets;

  AfconNotifPrefs copyWith({
    bool? goals,
    bool? kickoff,
    bool? halftime,
    bool? fulltime,
    bool? redCards,
    bool? varDecisions,
    bool? lineups,
    List<int>? defaultOffsets,
  }) =>
      AfconNotifPrefs(
        goals: goals ?? this.goals,
        kickoff: kickoff ?? this.kickoff,
        halftime: halftime ?? this.halftime,
        fulltime: fulltime ?? this.fulltime,
        redCards: redCards ?? this.redCards,
        varDecisions: varDecisions ?? this.varDecisions,
        lineups: lineups ?? this.lineups,
        defaultOffsets: defaultOffsets ?? this.defaultOffsets,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'goals': goals,
        'kickoff': kickoff,
        'halftime': halftime,
        'fulltime': fulltime,
        'redCards': redCards,
        'var': varDecisions,
        'lineups': lineups,
        'defaultOffsets': defaultOffsets,
      };

  static AfconNotifPrefs fromJson(Object? json) {
    if (json is! Map) return const AfconNotifPrefs();
    bool b(String k, bool d) => json[k] is bool ? json[k] as bool : d;
    return AfconNotifPrefs(
      goals: b('goals', true),
      kickoff: b('kickoff', true),
      halftime: b('halftime', false),
      fulltime: b('fulltime', true),
      redCards: b('redCards', true),
      varDecisions: b('var', false),
      lineups: b('lineups', true),
      defaultOffsets: AfconMatchReminder.sanitizeOffsets(json['defaultOffsets']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AfconNotifPrefs &&
      other.goals == goals &&
      other.kickoff == kickoff &&
      other.halftime == halftime &&
      other.fulltime == fulltime &&
      other.redCards == redCards &&
      other.varDecisions == varDecisions &&
      other.lineups == lineups &&
      listEquals(other.defaultOffsets, defaultOffsets);

  @override
  int get hashCode => Object.hash(goals, kickoff, halftime, fulltime, redCards,
      varDecisions, lineups, Object.hashAll(defaultOffsets));
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌙 HEURES SILENCIEUSES (ex. 22 h → 7 h, gère le passage minuit)
// ═══════════════════════════════════════════════════════════════════════════

class AfconQuietHours {
  const AfconQuietHours({
    this.enabled = false,
    this.startHour = 22,
    this.endHour = 7,
  });

  final bool enabled;
  final int startHour;
  final int endHour;

  bool covers(DateTime local) {
    if (!enabled) return false;
    final h = local.hour;
    if (startHour == endHour) return true;
    if (startHour < endHour) return h >= startHour && h < endHour;
    return h >= startHour || h < endHour; // chevauche minuit
  }

  AfconQuietHours copyWith({bool? enabled, int? startHour, int? endHour}) =>
      AfconQuietHours(
        enabled: enabled ?? this.enabled,
        startHour: (startHour ?? this.startHour).clamp(0, 23),
        endHour: (endHour ?? this.endHour).clamp(0, 23),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'enabled': enabled,
        'start': startHour,
        'end': endHour,
      };

  static AfconQuietHours fromJson(Object? json) {
    if (json is! Map) return const AfconQuietHours();
    int h(String k, int d) =>
        json[k] is int ? (json[k] as int).clamp(0, 23) : d;
    return AfconQuietHours(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : false,
      startHour: h('start', 22),
      endHour: h('end', 7),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AfconQuietHours &&
      other.enabled == enabled &&
      other.startHour == startHour &&
      other.endHour == endHour;

  @override
  int get hashCode => Object.hash(enabled, startHour, endHour);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧠 ÉTAT IMMUTABLE
// ═══════════════════════════════════════════════════════════════════════════

class AfconFavoritesState {
  const AfconFavoritesState({
    this.favoriteTeamIds = const [],
    this.followedMatchIds = const [],
    this.reminders = const {},
    this.notifPrefs = const AfconNotifPrefs(),
    this.quietHours = const AfconQuietHours(),
    this.onboardingDone = false,
  });

  final List<String> favoriteTeamIds;
  final List<String> followedMatchIds;
  final Map<String, AfconMatchReminder> reminders;
  final AfconNotifPrefs notifPrefs;
  final AfconQuietHours quietHours;
  final bool onboardingDone;

  bool isFavoriteTeam(String id) => favoriteTeamIds.contains(id);
  bool isFollowed(String matchId) => followedMatchIds.contains(matchId);
  AfconMatchReminder? reminderFor(String matchId) => reminders[matchId];

  bool involvesFavoriteTeam(AfconMatch m) =>
      isFavoriteTeam(m.homeTeamId) || isFavoriteTeam(m.awayTeamId);

  AfconFavoritesState copyWith({
    List<String>? favoriteTeamIds,
    List<String>? followedMatchIds,
    Map<String, AfconMatchReminder>? reminders,
    AfconNotifPrefs? notifPrefs,
    AfconQuietHours? quietHours,
    bool? onboardingDone,
  }) =>
      AfconFavoritesState(
        favoriteTeamIds: favoriteTeamIds ?? this.favoriteTeamIds,
        followedMatchIds: followedMatchIds ?? this.followedMatchIds,
        reminders: reminders ?? this.reminders,
        notifPrefs: notifPrefs ?? this.notifPrefs,
        quietHours: quietHours ?? this.quietHours,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': 1,
        'teams': favoriteTeamIds,
        'matches': followedMatchIds,
        'reminders': reminders.map((k, v) => MapEntry(k, v.toJson())),
        'notif': notifPrefs.toJson(),
        'quiet': quietHours.toJson(),
        'onboardingDone': onboardingDone,
      };

  static AfconFavoritesState fromJson(Object? json) {
    if (json is! Map) return const AfconFavoritesState();
    final reminders = <String, AfconMatchReminder>{};
    final rawReminders = json['reminders'];
    if (rawReminders is Map) {
      rawReminders.forEach((key, value) {
        final r = AfconMatchReminder.tryFromJson(value);
        if (key is String && r != null) reminders[key] = r;
      });
    }
    List<String> ids(Object? raw) =>
        raw is List ? raw.whereType<String>().toList() : const [];
    return AfconFavoritesState(
      favoriteTeamIds: ids(json['teams']),
      followedMatchIds: ids(json['matches']),
      reminders: reminders,
      notifPrefs: AfconNotifPrefs.fromJson(json['notif']),
      quietHours: AfconQuietHours.fromJson(json['quiet']),
      onboardingDone:
          json['onboardingDone'] is bool ? json['onboardingDone'] as bool : false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AfconFavoritesState &&
      other.onboardingDone == onboardingDone &&
      other.notifPrefs == notifPrefs &&
      other.quietHours == quietHours &&
      listEquals(other.favoriteTeamIds, favoriteTeamIds) &&
      listEquals(other.followedMatchIds, followedMatchIds) &&
      mapEquals(other.reminders, reminders);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(favoriteTeamIds),
        Object.hashAll(followedMatchIds),
        Object.hashAll(reminders.entries.map((e) => Object.hash(e.key, e.value))),
        notifPrefs,
        quietHours,
        onboardingDone,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎛️ NOTIFIER
// ═══════════════════════════════════════════════════════════════════════════

class AfconFavoritesNotifier extends StateNotifier<AfconFavoritesState> {
  AfconFavoritesNotifier() : super(const AfconFavoritesState()) {
    _load();
  }

  static const String _boxName = 'afcon_prefs';
  static const String _key = 'afcon_favorites_v1';
  static const int _maxTeams = 24;
  static const int _maxMatches = 300;

  Timer? _persistDebounce;
  bool _disposed = false;

  // ─── Persistance (write-behind 400 ms, jamais bloquante pour l'UI) ───

  Future<void> _load() async {
    try {
      final box = await _box();
      final raw = box.get(_key);
      if (!mounted || raw == null) return;
      state = AfconFavoritesState.fromJson(jsonDecode(raw));
    } catch (e) {
      dev.log('load favorites: $e', name: 'afcon.favorites');
    }
  }

  Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box<String>(_boxName);
    return Hive.openBox<String>(_boxName);
  }

  void _schedulePersist() {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(const Duration(milliseconds: 400), flush);
  }

  /// Écriture immédiate (appelée aussi au dispose / pause app).
  Future<void> flush() async {
    if (_disposed && !mounted) return;
    try {
      final box = await _box();
      await box.put(_key, jsonEncode(state.toJson()));
    } catch (e) {
      dev.log('persist favorites: $e', name: 'afcon.favorites');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _persistDebounce?.cancel();
    unawaited(flush());
    super.dispose();
  }

  // ─── Équipes favorites ───

  bool toggleFavoriteTeam(String teamId) {
    final ids = [...state.favoriteTeamIds];
    final added = !ids.remove(teamId);
    if (added && ids.length < _maxTeams) ids.add(teamId);
    state = state.copyWith(favoriteTeamIds: ids);
    _schedulePersist();
    return added && ids.contains(teamId);
  }

  void setFavoriteTeams(List<String> teamIds) {
    state = state.copyWith(
      favoriteTeamIds: teamIds.toSet().take(_maxTeams).toList(),
      onboardingDone: true,
    );
    _schedulePersist();
  }

  void markOnboardingDone() {
    if (state.onboardingDone) return;
    state = state.copyWith(onboardingDone: true);
    _schedulePersist();
  }

  // ─── Suivi de match (+ rappel automatique avec offsets par défaut) ───

  /// Retourne le NOUVEL état de suivi (true = suivi activé).
  bool toggleFollowMatch(AfconMatch match) {
    if (state.isFollowed(match.id)) {
      unfollowMatch(match.id);
      return false;
    }
    followMatch(match);
    return true;
  }

  void followMatch(AfconMatch match, {List<int>? offsetsMinutes}) {
    if (state.isFollowed(match.id)) return;
    final ids = [...state.followedMatchIds, match.id];
    if (ids.length > _maxMatches) ids.removeAt(0); // FIFO : on garde les + récents
    final reminders = {
      ...state.reminders,
      match.id: AfconMatchReminder(
        kickoffUtc: match.scheduledAt.toUtc(),
        offsetsMinutes: AfconMatchReminder.sanitizeOffsets(
          offsetsMinutes ?? state.notifPrefs.defaultOffsets,
        ),
      ),
    };
    state = state.copyWith(followedMatchIds: ids, reminders: reminders);
    _schedulePersist();
  }

  void unfollowMatch(String matchId) {
    if (!state.isFollowed(matchId)) return;
    final reminders = {...state.reminders}..remove(matchId);
    state = state.copyWith(
      followedMatchIds: [...state.followedMatchIds]..remove(matchId),
      reminders: reminders,
    );
    _schedulePersist();
  }

  /// « Suivre toute l'équipe » : tous ses matchs à venir / en cours.
  int followTeamMatches(String teamId, Iterable<AfconMatch> matches) {
    var count = 0;
    for (final m in matches) {
      final involved = m.homeTeamId == teamId || m.awayTeamId == teamId;
      if (!involved || m.status.isCompleted || state.isFollowed(m.id)) continue;
      followMatch(m);
      count++;
    }
    return count;
  }

  // ─── Rappels par match ───

  void setMatchReminderOffsets(String matchId, List<int> offsets) {
    final current = state.reminders[matchId];
    if (current == null) return;
    state = state.copyWith(reminders: {
      ...state.reminders,
      matchId: current.copyWith(
        offsetsMinutes: AfconMatchReminder.sanitizeOffsets(offsets),
      ),
    });
    _schedulePersist();
  }

  void setMatchReminderEnabled(String matchId, bool enabled) {
    final current = state.reminders[matchId];
    if (current == null || current.enabled == enabled) return;
    state = state.copyWith(reminders: {
      ...state.reminders,
      matchId: current.copyWith(enabled: enabled),
    });
    _schedulePersist();
  }

  /// Resynchronise le kickoff si le match est reporté (appelé par le provider
  /// matchs quand scheduledAt change).
  void syncKickoff(String matchId, DateTime newKickoff) {
    final current = state.reminders[matchId];
    final utc = newKickoff.toUtc();
    if (current == null || current.kickoffUtc == utc) return;
    state = state.copyWith(reminders: {
      ...state.reminders,
      matchId: current.copyWith(kickoffUtc: utc),
    });
    _schedulePersist();
  }

  // ─── Préférences globales ───

  void updateNotifPrefs(AfconNotifPrefs prefs) {
    if (state.notifPrefs == prefs) return;
    state = state.copyWith(notifPrefs: prefs);
    _schedulePersist();
  }

  void updateQuietHours(AfconQuietHours hours) {
    if (state.quietHours == hours) return;
    state = state.copyWith(quietHours: hours);
    _schedulePersist();
  }

  /// Reset complet (RGPD / paramètres).
  void clearAll() {
    state = const AfconFavoritesState(onboardingDone: true);
    _schedulePersist();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final afconFavoritesProvider =
    StateNotifierProvider<AfconFavoritesNotifier, AfconFavoritesState>(
  (ref) => AfconFavoritesNotifier(),
);

/// Sélecteurs fins : ne rebuildent que la carte concernée.
final isTeamFavoriteProvider = Provider.family.autoDispose<bool, String>(
  (ref, id) => ref.watch(afconFavoritesProvider).isFavoriteTeam(id),
);

final isMatchFollowedProvider = Provider.family.autoDispose<bool, String>(
  (ref, id) => ref.watch(afconFavoritesProvider).isFollowed(id),
);

/// Équipes favorites résolues (depuis le state du notifier matchs).
final afconFavoriteTeamsProvider = Provider.autoDispose<List<AfconTeam>>((ref) {
  final fav = ref.watch(afconFavoritesProvider);
  final teams = ref.watch(afconNotifierProvider).teamsById;
  return fav.favoriteTeamIds
      .map((id) => teams[id])
      .whereType<AfconTeam>()
      .toList();
});

/// « Mes matchs » : suivis OU impliquant une équipe favorite, à venir/live,
/// triés par coup d'envoi. Alimente le hub et my_matches_page.
final myMatchesProvider = Provider.autoDispose<List<AfconMatch>>((ref) {
  final fav = ref.watch(afconFavoritesProvider);
  final all = ref.watch(afconNotifierProvider).matches;
  final mine = all.where((m) {
    if (m.status.isCompleted) return false;
    if (m.status == MatchStatus.cancelled ||
        m.status == MatchStatus.abandoned) return false;
    return fav.isFollowed(m.id) || fav.involvesFavoriteTeam(m);
  }).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return mine;
});
