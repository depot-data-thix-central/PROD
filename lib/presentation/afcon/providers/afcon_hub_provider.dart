// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/providers/afcon_hub_provider.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🧠 HUB MATCHS — couche dérivée au-dessus du provider existant (aucune
//   rupture : afcon_match_provider / afcon_home_page restent intacts)
// ─ AfconHubSnapshot : phase du tournoi, countdown, à la une, aujourd'hui /
//   demain, mes matchs, buteurs du tournoi (dérivés des événements)
// ─ Pont notifications : nouveaux événements / changements de statut →
//   AfconNotificationService (paire 3), resync kickoff si match reporté
// ─ Store lineups Hive + loader familial (branché via overrides en paire 10)
// ─ Mémoïsation Riverpod : recalcul uniquement quand les données changent
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/afcon_bracket_model.dart';
import '../models/afcon_h2h_model.dart';
import '../models/afcon_lineup_model.dart';
import '../models/afcon_models.dart';
import '../services/afcon_notification_service.dart';
import '../services/afcon_timezone_service.dart';
import 'afcon_favorites_provider.dart';
import 'afcon_match_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎬 PHASE DU TOURNOI
// ═══════════════════════════════════════════════════════════════════════════

enum AfconHubPhase {
  before('AVANT LE TOURNOI', 'Le coup d\'envoi approche'),
  groupStage('PHASE DE GROUPES', 'Les poules battent leur plein'),
  knockout('PHASE FINALE', 'Ça ne pardonne plus'),
  finished('TOURNOI TERMINÉ', 'L\'Afrique a son champion');

  const AfconHubPhase(this.label, this.tagline);
  final String label;
  final String tagline;
}

// ═══════════════════════════════════════════════════════════════════════════
// 📸 SNAPSHOT DU HUB (immuable, dérivé, testable)
// ═══════════════════════════════════════════════════════════════════════════

class AfconHubSnapshot {
  const AfconHubSnapshot({
    required this.phase,
    required this.liveMatches,
    required this.todayMatches,
    required this.tomorrowMatches,
    required this.upcomingMatches,
    required this.myMatches,
    required this.scorers,
    this.featuredMatch,
    this.nextMatch,
    this.openingMatch,
  });

  final AfconHubPhase phase;
  final List<AfconMatch> liveMatches;
  final List<AfconMatch> todayMatches;
  final List<AfconMatch> tomorrowMatches;
  final List<AfconMatch> upcomingMatches;
  final List<AfconMatch> myMatches;
  final List<AfconScorerRow> scorers;
  final AfconMatch? featuredMatch;
  final AfconMatch? nextMatch;
  final AfconMatch? openingMatch;

  bool get hasLive => liveMatches.isNotEmpty;
  int get liveCount => liveMatches.length;
}

class AfconScorerRow {
  const AfconScorerRow({
    required this.playerId,
    required this.teamId,
    required this.name,
    required this.goals,
    required this.assists,
  });

  final String playerId;
  final String teamId;
  final String name;
  final int goals;
  final int assists;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧮 PROVIDERS DÉRIVÉS
// ═══════════════════════════════════════════════════════════════════════════

final afconHubProvider = Provider<AfconHubSnapshot>((ref) {
  final state = ref.watch(afconNotifierProvider);
  final fav = ref.watch(afconFavoritesProvider);
  final mode = ref.watch(afconTimezoneProvider).mode;
  final now = ref.watch(afconNowProvider);

  final matches = state.matches;
  final live = matches.where((m) => m.status.isLive).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  final upcoming = matches.where((m) => m.status == MatchStatus.upcoming).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  final finished = matches.where((m) => m.status.isCompleted).toList();

  final todayKey = AfconTimezoneService.dayKey(now, mode);
  final tomorrowKey = todayKey.add(const Duration(days: 1));
  final today = matches
      .where((m) => AfconTimezoneService.dayKey(m.scheduledAt, mode) == todayKey)
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  final tomorrow = matches
      .where((m) =>
          AfconTimezoneService.dayKey(m.scheduledAt, mode) == tomorrowKey)
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  final mine = matches.where((m) {
    if (m.status.isCompleted ||
        m.status == MatchStatus.cancelled ||
        m.status == MatchStatus.abandoned) return false;
    return fav.isFollowed(m.id) || fav.involvesFavoriteTeam(m);
  }).toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  // Phase : groupes joués ? knockout entamé ? tout terminé ?
  final groupMatches =
      matches.where((m) => m.stage == CompetitionStage.groupStage);
  final koMatches =
      matches.where((m) => m.stage != CompetitionStage.groupStage);
  final AfconHubPhase phase;
  if (matches.isEmpty) {
    phase = AfconHubPhase.before;
  } else if (finished.length == matches.length) {
    phase = AfconHubPhase.finished;
  } else if (koMatches.any((m) =>
      m.status.isLive || m.status.isCompleted || m.status == MatchStatus.upcoming) &&
      groupMatches.every((m) => m.status.isCompleted)) {
    phase = AfconHubPhase.knockout;
  } else if (upcoming.isEmpty && live.isEmpty) {
    phase = AfconHubPhase.finished;
  } else if (groupMatches.any((m) => !m.status.isCompleted)) {
    phase = matches.any((m) => m.status.isLive || m.status.isCompleted)
        ? AfconHubPhase.groupStage
        : AfconHubPhase.before;
  } else {
    phase = AfconHubPhase.knockout;
  }

  final featured = matches.where((m) => m.isFeatured).firstOrNull ??
      live.firstOrNull ??
      upcoming.firstOrNull;

  return AfconHubSnapshot(
    phase: phase,
    liveMatches: live,
    todayMatches: today,
    tomorrowMatches: tomorrow,
    upcomingMatches: upcoming,
    myMatches: mine,
    scorers: _tournamentScorers(state),
    featuredMatch: featured,
    nextMatch: upcoming.firstOrNull,
    openingMatch: matches.isEmpty
        ? null
        : matches.reduce((a, b) => a.scheduledAt.isBefore(b.scheduledAt) ? a : b),
  );
});

/// Buteurs du tournoi : dérivés des événements (aucun endpoint supplémentaire).
List<AfconScorerRow> _tournamentScorers(AfconState state) {
  final goals = <String, int>{};
  final assists = <String, int>{};
  final names = <String, String>{};
  final teams = <String, String>{};

  for (final m in state.matches) {
    if (!m.status.isCompleted && !m.status.isLive) continue;
    for (final e in state.eventsByMatchId[m.id] ?? const <MatchEvent>[]) {
      final teamId =
          e.playerTeamId ?? (e.isHomeTeam ? m.homeTeamId : m.awayTeamId);
      if (e.type == MatchEventType.goal || e.type == MatchEventType.penaltyGoal) {
        if (e.playerId != null) {
          goals[e.playerId!] = (goals[e.playerId!] ?? 0) + 1;
          names[e.playerId!] = e.playerName ?? names[e.playerId!] ?? 'Joueur';
          teams[e.playerId!] = teamId;
        }
        if (e.assistedById != null) {
          assists[e.assistedById!] = (assists[e.assistedById!] ?? 0) + 1;
          names[e.assistedById!] =
              state.playersById[e.assistedById]?.fullName ??
                  names[e.assistedById!] ??
                  'Joueur';
          teams[e.assistedById!] = teamId;
        }
      }
    }
  }

  final rows = goals.entries
      .map((e) => AfconScorerRow(
            playerId: e.key,
            teamId: teams[e.key] ?? '',
            name: names[e.key] ?? 'Joueur',
            goals: e.value,
            assists: assists[e.key] ?? 0,
          ))
      .toList()
    ..sort((a, b) {
      final g = b.goals.compareTo(a.goals);
      return g != 0 ? g : b.assists.compareTo(a.assists);
    });
  return rows.take(20).toList();
}

/// Bracket + qualification mémoïsés (recalcul seulement si les matchs changent).
final afconBracketProvider = Provider<AfconBracket>((ref) {
  final state = ref.watch(afconNotifierProvider);
  return AfconBracket.build(
      allMatches: state.matches, teams: state.teamsById);
});

final afconQualificationProvider = Provider<AfconQualificationSnapshot>((ref) {
  final state = ref.watch(afconNotifierProvider);
  return AfconQualificationSnapshot.compute(state.matches, state.teamsById);
});

// ═══════════════════════════════════════════════════════════════════════════
// 🔔 PONT NOTIFICATIONS (écoute le provider existant, ne le modifie pas)
// ═══════════════════════════════════════════════════════════════════════════

final afconNotificationBridgeProvider = Provider<void>((ref) {
  final service = ref.watch(afconNotificationServiceProvider);
  final seenEvents = <String>{};
  final lastStatus = <String, MatchStatus>{};
  final lastKickoff = <String, DateTime>{};

  ref.listen<AfconState>(afconNotifierProvider, (previous, next) {
    for (final m in next.matches) {
      // Kickoff modifié (report) → resynchronise les rappels persistés.
      final prevKickoff = lastKickoff[m.id];
      if (prevKickoff != null && prevKickoff != m.scheduledAt) {
        ref
            .read(afconFavoritesProvider.notifier)
            .syncKickoff(m.id, m.scheduledAt);
      }
      lastKickoff[m.id] = m.scheduledAt;

      // Changement de statut → notif MT / FT / coup d'envoi / TAB…
      final prevStatus = lastStatus[m.id];
      if (prevStatus != null && prevStatus != m.status) {
        unawaited(service.notifyStatusChange(
            match: m, previous: prevStatus, current: m.status));
      }
      lastStatus[m.id] = m.status;

      // Nouveaux événements → notif but / carton / VAR (dédupliqué ici aussi).
      for (final e in next.eventsByMatchId[m.id] ?? const <MatchEvent>[]) {
        if (seenEvents.add(e.id)) {
          unawaited(service.notifyMatchEvent(match: m, event: e));
        }
      }
    }
    if (seenEvents.length > 4000) seenEvents.clear();
  });
});

// ═══════════════════════════════════════════════════════════════════════════
// 👕 STORE LINEUPS (Hive) + LOADER FAMILIAL
// ═══════════════════════════════════════════════════════════════════════════

/// Loader distant injectable (branché sur l'API en paire 10 / backend SQL).
/// Tant qu'il est null, le store Hive sert les compositions déjà synchronisées.
final afconLineupsRemoteLoaderProvider =
    Provider<Future<AfconMatchLineups?> Function(String matchId)?>((ref) => null);

final afconLineupsLoaderProvider =
    FutureProvider.family.autoDispose<AfconMatchLineups?, String>(
        (ref, matchId) async {
  final remote = ref.watch(afconLineupsRemoteLoaderProvider);
  if (remote != null) {
    try {
      final fresh = await remote(matchId);
      if (fresh != null) {
        await AfconLineupsStore.put(fresh);
        return fresh;
      }
    } catch (e) {
      dev.log('lineups remote($matchId): $e', name: 'afcon.hub');
    }
  }
  return AfconLineupsStore.get(matchId);
});

abstract final class AfconLineupsStore {
  static const String _boxName = 'afcon_lineups';

  static Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box<String>(_boxName);
    return Hive.openBox<String>(_boxName);
  }

  static Future<AfconMatchLineups?> get(String matchId) async {
    try {
      final box = await _box();
      final raw = box.get(matchId);
      if (raw == null) return null;
      return AfconMatchLineups.tryFromJson(jsonDecode(raw));
    } catch (e) {
      dev.log('lineups get($matchId): $e', name: 'afcon.hub');
      return null;
    }
  }

  static Future<void> put(AfconMatchLineups lineups) async {
    try {
      final box = await _box();
      await box.put(lineups.matchId, jsonEncode(lineups.toJson()));
    } catch (e) {
      dev.log('lineups put: $e', name: 'afcon.hub');
    }
  }
}
