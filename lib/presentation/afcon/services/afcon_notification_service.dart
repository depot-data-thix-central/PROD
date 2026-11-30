// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_notification_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔔 NOTIFICATIONS CAN 2027 — hybride FCM + locales
// ─ Rappels pré-match planifiés (zonedSchedule, exact → inexact en fallback)
// ─ Topics FCM synchronisés avec les favoris (match_{id} / team_{id})
// ─ Alertes live : buts, cartons rouges, VAR, MT / FT / prolongations / TAB
// ─ Filtres : AfconNotifPrefs + heures silencieuses + déduplication (600 ids)
// ─ Deep links : payload 'match:{id}' → /afcon/match/{id} (router injectable)
// ─ IDs stables FNV-1a (survivent aux redémarrages / mises à jour OTA)
// ─ Web : no-op propre (l'export .ics prend le relais côté calendrier)
// ─ Prérequis pubspec : timezone (déjà présent dans pubspec.lock via FLN)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:developer' as dev;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/afcon_models.dart';
import '../providers/afcon_favorites_provider.dart';
import '../providers/afcon_match_provider.dart';
import 'afcon_timezone_service.dart';

class AfconNotificationService {
  AfconNotificationService(this._ref);

  final Ref _ref;

  // ─── Canaux Android ───
  static const String _channelReminders = 'afcon_reminders';
  static const String _channelLive = 'afcon_live';

  static const AndroidNotificationDetails _androidReminders =
      AndroidNotificationDetails(
    _channelReminders,
    'Rappels de match',
    channelDescription: 'Rappels avant le coup d\'envoi des matchs suivis',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    color: Color(0xFFFFB800),
  );

  static const AndroidNotificationDetails _androidLive =
      AndroidNotificationDetails(
    _channelLive,
    'Événements en direct',
    channelDescription: 'Buts, cartons rouges et décisions VAR',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.event,
    color: Color(0xFFE30613),
  );

  static const DarwinNotificationDetails _iosDetails =
      DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
    subtitle: 'CAN 2027',
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _exactAlarms = true;
  String? fcmToken;

  /// IDs planifiés → date de tir (pour diffing annulation / replanification).
  final Map<int, DateTime> _scheduled = {};

  /// Topics FCM actuellement souscrits.
  final Set<String> _topics = {};

  /// Déduplication des événements live (cap 600, FIFO).
  final Set<String> _seenEvents = {};
  final List<String> _seenQueue = [];

  ProviderSubscription<AfconFavoritesState>? _favSub;
  StreamSubscription<RemoteMessage>? _fcmSub;
  StreamSubscription<RemoteMessage>? _fcmOpenSub;

  // ─── Navigation (router injecté par afcon_routes / app_router) ───

  /// Branchée par l'app hôte : `AfconNotificationService.navigate = (loc) => router.go(loc);`
  static void Function(String location)? navigate;

  /// Route en attente (cold start) — consommée par le hub au 1ᵉʳ frame.
  static String? _pendingRoute;
  static String? consumePendingRoute() {
    final r = _pendingRoute;
    _pendingRoute = null;
    return r;
  }

  static String routeForMatch(String matchId) => '/afcon/match/$matchId';

  // ═══════════════════════════════════════════════════════════════════════
  // 🚀 INIT (idempotente — appelée par AfconScope.bootstrap / le hub)
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    _ready = true;
    try {
      tz_data.initializeTimeZones();

      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) =>
            _handlePayload(response.payload),
      );

      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      _exactAlarms = await android?.canScheduleExactNotifications() ?? true;
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _channelReminders,
        'Rappels de match',
        description: 'Rappels avant le coup d\'envoi des matchs suivis',
        importance: Importance.high,
      ));
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _channelLive,
        'Événements en direct',
        description: 'Buts, cartons rouges et décisions VAR',
        importance: Importance.max,
      ));

      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);

      await _initFcm();

      // Source unique : toute mutation des favoris resynchronise tout.
      _favSub = _ref.listen<AfconFavoritesState>(
        afconFavoritesProvider,
        (_, next) => unawaited(_syncAll(next)),
      );
      await _syncAll(_ref.read(afconFavoritesProvider));
    } catch (e) {
      dev.log('init: $e', name: 'afcon.notif');
    }
  }

  Future<void> _initFcm() async {
    // Le host initialise Firebase ; on ne touche à rien s'il n'est pas prêt.
    if (Firebase.apps.isEmpty) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      fcmToken = await messaging.getToken();
      dev.log('token: ${fcmToken ?? 'indisponible'}', name: 'afcon.notif');

      // Foreground : on affiche nous-mêmes (filtres prefs + heures silencieuses).
      _fcmSub = FirebaseMessaging.onMessage.listen(_onFcmMessage);
      _fcmOpenSub =
          FirebaseMessaging.onMessageOpenedApp.listen(_onFcmOpened);

      final initial = await messaging.getInitialMessage();
      if (initial != null) _onFcmOpened(initial);
    } catch (e) {
      dev.log('fcm: $e', name: 'afcon.notif');
    }
  }

  void dispose() {
    _favSub?.close();
    unawaited(_fcmSub?.cancel());
    unawaited(_fcmOpenSub?.cancel());
  }

  /// Forçage (resume app, changement de fuseau, retour paramètres).
  Future<void> resync() async {
    if (!_ready || kIsWeb) return;
    await _syncAll(_ref.read(afconFavoritesProvider));
  }

  Future<void> _syncAll(AfconFavoritesState fav) async {
    await _syncTopics(fav);
    await _rescheduleReminders(fav);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📡 TOPICS FCM (diffing abonner / désabonner)
  // ═══════════════════════════════════════════════════════════════════════

  static String _topicSafe(String raw) =>
      raw.replaceAll(RegExp(r'[^a-zA-Z0-9\-_.~%]'), '_');

  Future<void> _syncTopics(AfconFavoritesState fav) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final desired = <String>{
        'afcon_all',
        for (final id in fav.favoriteTeamIds) 'afcon_team_${_topicSafe(id)}',
        for (final id in fav.followedMatchIds) 'afcon_match_${_topicSafe(id)}',
      };
      final messaging = FirebaseMessaging.instance;
      for (final t in _topics.difference(desired)) {
        await messaging.unsubscribeFromTopic(t);
      }
      for (final t in desired.difference(_topics)) {
        await messaging.subscribeToTopic(t);
      }
      _topics
        ..clear()
        ..addAll(desired);
    } catch (e) {
      dev.log('topics: $e', name: 'afcon.notif');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⏰ RAPPELS PRÉ-MATCH (planifiés en UTC → justes dans tous les fuseaux)
  // ═══════════════════════════════════════════════════════════════════════

  /// FNV-1a 32 bits : ID stable entre runs, unlike String.hashCode.
  static int _stableId(String key) {
    var hash = 0x811c9dc5;
    for (final byte in key.codeUnits) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }

  static String _offsetLabel(int minutes) {
    switch (minutes) {
      case 0:
        return 'Coup d\'envoi !';
      case 1440:
        return 'Demain — H−24';
      case 60:
        return 'Dans 1 heure';
      default:
        return minutes >= 60 && minutes % 60 == 0
            ? 'Dans ${minutes ~/ 60} heures'
            : 'Dans $minutes min';
    }
  }

  Future<void> _rescheduleReminders(AfconFavoritesState fav) async {
    try {
      final state = _ref.read(afconNotifierProvider);
      final prefs = _ref.read(afconTimezoneProvider);
      final now = DateTime.now().toUtc();
      final desired = <int, DateTime>{};

      for (final matchId in fav.followedMatchIds) {
        final reminder = fav.reminderFor(matchId);
        if (reminder == null || !reminder.enabled) continue;

        final match = state.matches.where((m) => m.id == matchId).firstOrNull;
        final home = match != null ? state.teamById(match.homeTeamId) : null;
        final away = match != null ? state.teamById(match.awayTeamId) : null;
        final label = home != null && away != null
            ? '${home.shortName} vs ${away.shortName}'
            : 'Votre match suivi';

        final offsets = <int>[
          ...reminder.offsetsMinutes,
          if (fav.notifPrefs.kickoff) 0,
        ];

        for (final offset in offsets) {
          final fireUtc =
              reminder.kickoffUtc.subtract(Duration(minutes: offset));
          if (fireUtc.isBefore(now.add(const Duration(seconds: 15)))) continue;
          if (fav.quietHours.covers(fireUtc.toLocal())) continue;

          final id = _stableId('$matchId:$offset');
          desired[id] = fireUtc;

          // Déjà planifié à la même date → on ne touche à rien.
          if (_scheduled[id] == fireUtc) continue;
          await _plugin.cancel(id);

          final body = match != null
              ? '$label · ${AfconTimezoneService.hourLabel(match.scheduledAt, prefs)}'
              : '$label commence bientôt.';

          await _plugin.zonedSchedule(
            id,
            '⏰ $label — ${_offsetLabel(offset)}',
            body,
            tz.TZDateTime.fromMillisecondsSinceEpoch(
                tz.UTC, fireUtc.millisecondsSinceEpoch),
            NotificationDetails(
              android: _androidReminders.copyWith(
                styleInformation: BigTextStyleInformation(body),
              ),
              iOS: _iosDetails,
            ),
            androidScheduleMode: _exactAlarms
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'match:$matchId',
          );
        }
      }

      // Annule tout ce qui n'est plus désiré (unfollow, offset retiré, passé).
      for (final id in _scheduled.keys.toList()) {
        if (!desired.containsKey(id)) {
          await _plugin.cancel(id);
          _scheduled.remove(id);
        }
      }
      _scheduled.addAll(desired);
    } catch (e) {
      dev.log('reschedule: $e', name: 'afcon.notif');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⚡ ALERTES LIVE (appelées par le provider matchs à chaque nouvel événement)
  // ═══════════════════════════════════════════════════════════════════════

  bool _concernsUser(AfconFavoritesState fav, AfconMatch match) =>
      fav.isFollowed(match.id) || fav.involvesFavoriteTeam(match);

  bool _dedupe(String eventId) {
    if (_seenEvents.contains(eventId)) return false;
    _seenEvents.add(eventId);
    _seenQueue.add(eventId);
    if (_seenQueue.length > 600) {
      _seenEvents.remove(_seenQueue.removeAt(0));
    }
    return true;
  }

  Future<void> notifyMatchEvent({
    required AfconMatch match,
    required MatchEvent event,
  }) async {
    if (!_ready || kIsWeb) return;
    final fav = _ref.read(afconFavoritesProvider);
    if (!_concernsUser(fav, match)) return;
    if (fav.quietHours.covers(DateTime.now())) return;
    if (!_dedupe(event.id)) return;

    final prefs = fav.notifPrefs;
    String? title;
    switch (event.type) {
      case MatchEventType.goal:
      case MatchEventType.penaltyGoal:
      case MatchEventType.ownGoal:
      case MatchEventType.penaltyMissed:
        if (!prefs.goals) return;
        final icon = event.type == MatchEventType.ownGoal
            ? '🥅'
            : event.type == MatchEventType.penaltyMissed
                ? '❌'
                : '⚽';
        final verb = event.type == MatchEventType.penaltyMissed
            ? 'Penalty manqué'
            : event.type == MatchEventType.ownGoal
                ? 'But contre son camp'
                : 'BUT';
        title = '$icon $verb ! ${event.playerName ?? ''} '
            "${event.minute}'${event.addedTime != null ? '+${event.addedTime}' : ''}";
        break;
      case MatchEventType.redCard:
      case MatchEventType.secondYellow:
        if (!prefs.redCards) return;
        title = '🟥 Carton rouge — ${event.playerName ?? ''} ${event.minute}\'';
        break;
      case MatchEventType.varDecision:
        if (!prefs.varDecisions) return;
        title = '📺 Décision VAR ${event.minute}\''
            '${event.varDecision != null ? ' : ${event.varDecision}' : ''}';
        break;
      default:
        return; // substitutions, blessures, VAR check : trop bruité
    }

    final state = _ref.read(afconNotifierProvider);
    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final body =
        '${home?.shortName ?? '?'} ${match.displayScore} ${away?.shortName ?? '?'}';

    await _showLive(_stableId('event:${event.id}'), title, body, match.id);
  }

  Future<void> notifyStatusChange({
    required AfconMatch match,
    required MatchStatus previous,
    required MatchStatus current,
  }) async {
    if (!_ready || kIsWeb || previous == current) return;
    final fav = _ref.read(afconFavoritesProvider);
    if (!_concernsUser(fav, match)) return;
    if (fav.quietHours.covers(DateTime.now())) return;
    if (!_dedupe('status:${match.id}:${current.name}')) return;

    final prefs = fav.notifPrefs;
    String? title;
    if (current == MatchStatus.live && previous == MatchStatus.upcoming) {
      if (!prefs.kickoff) return;
      title = '🟢 Coup d\'envoi !';
    } else if (current == MatchStatus.halftime) {
      if (!prefs.halftime) return;
      title = '⏸️ Mi-temps';
    } else if (current == MatchStatus.finished) {
      if (!prefs.fulltime) return;
      title = '🏁 Score final';
    } else if (current == MatchStatus.extraTime) {
      title = '⏱️ Prolongations !';
    } else if (current == MatchStatus.penalties) {
      title = '🎯 Tirs au but !';
    } else {
      return;
    }

    final state = _ref.read(afconNotifierProvider);
    final home = state.teamById(match.homeTeamId);
    final away = state.teamById(match.awayTeamId);
    final body =
        '${home?.shortName ?? '?'} ${match.displayScore} ${away?.shortName ?? '?'}';
    await _showLive(
        _stableId('status:${match.id}:${current.name}'), title, body, match.id);
  }

  Future<void> _showLive(int id, String title, String body, String matchId) {
    return _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: _androidLive.copyWith(
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: _iosDetails,
      ),
      payload: 'match:$matchId',
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📨 FCM FOREGROUND + DEEP LINKS
  // ═══════════════════════════════════════════════════════════════════════

  void _onFcmMessage(RemoteMessage message) {
    final data = message.data;
    final matchId = data['matchId'] as String?;

    // 1) Refresh immédiat du live (push → pull, quasi temps réel).
    if (data['type'] != null) {
      unawaited(_ref.read(afconNotifierProvider.notifier).refreshMatches());
    }

    // 2) Affichage local filtré (le foreground FCM n'affiche rien par défaut).
    final title = message.notification?.title ?? data['title'] as String?;
    final body = message.notification?.body ?? data['body'] as String?;
    if (title == null || matchId == null) return;

    final fav = _ref.read(afconFavoritesProvider);
    final match = _ref
        .read(afconNotifierProvider)
        .matches
        .where((m) => m.id == matchId)
        .firstOrNull;
    final concerned = match != null
        ? _concernsUser(fav, match)
        : fav.isFollowed(matchId);
    if (!concerned) return;
    if (fav.quietHours.covers(DateTime.now())) return;
    if (!_dedupe('fcm:${message.messageId}')) return;

    unawaited(_showLive(
        _stableId('fcm:${message.messageId}'), title, body ?? '', matchId));
  }

  void _onFcmOpened(RemoteMessage message) {
    final matchId = message.data['matchId'] as String?;
    if (matchId != null) _handlePayload('match:$matchId');
  }

  void _handlePayload(String? payload) {
    if (payload == null || !payload.startsWith('match:')) return;
    final location = routeForMatch(payload.substring(6));
    if (navigate != null) {
      navigate!(location);
    } else {
      _pendingRoute = location; // cold start : le hub consommera.
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDER
// ═══════════════════════════════════════════════════════════════════════════

final afconNotificationServiceProvider =
    Provider<AfconNotificationService>((ref) {
  final service = AfconNotificationService(ref);
  ref.onDispose(service.dispose);
  return service;
});
