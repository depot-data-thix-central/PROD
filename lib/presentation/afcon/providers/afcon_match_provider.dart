// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/providers/afcon_match_provider.dart
// ═══════════════════════════════════════════════════════════════════════════
// ⚽ STATE GLOBAL CAN 2027 — matches, équipes, stades, groupes, joueurs
// ─ Riverpod 2.x SANS codegen : ni freezed, ni riverpod_annotation
// ─ AfconState immuable manuel (copyWith sentinel → nullable remis à null)
// ─ Hive tolérant : box absente / corrompue → dégradation mémoire, zéro crash
// ─ Parsing défensif : aucun cast non protégé sur les payloads API
// ─ Bootstrap résilient : un endpoint HS n'annule pas les autres
// ─ Loop live avec backoff réarmable (pas d'arrêt définitif)
// ─ Logging sécurisé : query params retirés, zéro token, zéro PII
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

class AfconConfig {
  AfconConfig._();

  static const String baseUrl = 'https://api.afcon2027.thixhub.com/v1';
  static const String cacheBoxName = 'afcon_cache';

  static const Duration cacheDuration = Duration(minutes: 2);
  static const Duration liveRefreshInterval = Duration(seconds: 15);
  static const Duration upcomingRefreshInterval = Duration(minutes: 5);
  static const Duration detailsCacheTtl = Duration(seconds: 10);

  static const int pageSize = 20;
  static const int maxRetries = 3;
  static const Duration retryBaseDelay = Duration(milliseconds: 500);
  static const int maxConcurrentRequests = 10;
  static const int maxLiveBatch = 5;
  static const int maxLiveFailures = 4;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🪵 LOGGER SÉCURISÉ
// ═══════════════════════════════════════════════════════════════════════════

class ErrorLogger {
  void log(String message) {
    assert(() {
      debugPrint('[AfconLog] $message');
      return true;
    }());
  }

  void logError(String context, Object error, StackTrace stack) {
    assert(() {
      debugPrint('[AfconError] $context: $error');
      return true;
    }());
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 PROVIDERS ANNEXES (à brancher sur l'auth globale de l'app)
// ═══════════════════════════════════════════════════════════════════════════

final Provider<String?> userTokenProvider =
    Provider<String?>((ref) => null);

final Provider<String> userIdProvider =
    Provider<String>((ref) => 'anonymous');

final Provider<ErrorLogger> errorLoggerProvider =
    Provider<ErrorLogger>((ref) => ErrorLogger());

// ═══════════════════════════════════════════════════════════════════════════
// 🛠️ PARSING DÉFENSIF
// ═══════════════════════════════════════════════════════════════════════════

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
  return <String, dynamic>{};
}

/// Accepte `data`, `items`, `results` ou une liste brute.
List<Map<String, dynamic>> _asList(Map<String, dynamic> response) {
  final raw = response['data'] ??
      response['items'] ??
      response['results'] ??
      response['matches'];
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw.whereType<Map>().map(_asMap).toList();
}

/// Parse item par item : une entrée invalide n'invalide pas le lot.
List<T> _parseEach<T>(
  List<Map<String, dynamic>> items,
  T Function(Map<String, dynamic>) build,
) {
  final out = <T>[];
  for (final item in items) {
    try {
      out.add(build(item));
    } catch (_) {
      // entrée ignorée volontairement
    }
  }
  return out;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔌 INTERCEPTEUR AUTH + LOG
// ═══════════════════════════════════════════════════════════════════════════

class AfconApiInterceptor extends Interceptor {
  final String? Function() getToken;
  final void Function(String error) onErrorLogger;

  AfconApiInterceptor({
    required this.getToken,
    required this.onErrorLogger,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['X-Client-Version'] = '1.0.0';
    options.headers['X-Platform'] = 'flutter';
    options.headers['Accept-Language'] = 'fr,en,sw,ln';
    handler.next(options);
  }

  // ✅ FIX 4 : plus de fausse réponse 200 sur 429.
  // Le retry est géré exclusivement par RetryInterceptor.
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final uri = err.requestOptions.uri;
    onErrorLogger(jsonEncode(<String, dynamic>{
      'path': uri.path, // ✅ query params retirés
      'method': err.requestOptions.method,
      'status': err.response?.statusCode,
      'type': err.type.name,
    }));
    handler.next(err);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔁 RETRY INTERCEPTOR
// ═══════════════════════════════════════════════════════════════════════════

class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int retries;
  final List<Duration> delays;
  final Set<int> retryableExtraStatuses;

  RetryInterceptor({
    required this.dio,
    this.retries = 3,
    required this.delays,
    this.retryableExtraStatuses = const <int>{502, 503, 504},
  });

  bool _shouldRetry(DioException err) {
    if (err.type == DioExceptionType.cancel) return false;
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }
    final status = err.response?.statusCode;
    if (status == null) return false;
    return status >= 500 ||
        status == 429 ||
        retryableExtraStatuses.contains(status);
  }

  Duration _delayFor(int attempt, DioException err) {
    final retryAfter = err.response?.headers.value('retry-after');
    if (retryAfter != null) {
      final seconds = int.tryParse(retryAfter.trim());
      if (seconds != null && seconds > 0) {
        return Duration(seconds: seconds > 60 ? 60 : seconds);
      }
    }
    if (delays.isEmpty) return AfconConfig.retryBaseDelay;
    // ✅ FIX 11 : index borné.
    return delays[attempt.clamp(0, delays.length - 1)];
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra['retryAttempt'] as int?) ?? 0;
    if (attempt < retries && _shouldRetry(err)) {
      err.requestOptions.extra['retryAttempt'] = attempt + 1;
      await Future<void>.delayed(_delayFor(attempt, err));
      try {
        final response = await dio.fetch<dynamic>(err.requestOptions);
        handler.resolve(response);
        return;
      } on DioException catch (e) {
        handler.next(e);
        return;
      } catch (_) {
        handler.next(err);
        return;
      }
    }
    handler.next(err);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌐 CLIENT HTTP + CACHE
// ═══════════════════════════════════════════════════════════════════════════

class AfconApiClient {
  late final Dio _dio;

  // ✅ FIX 3 : box nullable — plus de crash si Hive n'est pas ouvert.
  final Box<String>? _cacheBox;
  final Map<String, String> _memoryCache = <String, String>{};

  AfconApiClient({
    required String? Function() getToken,
    required void Function(String) onErrorLogger,
    Box<String>? cacheBox,
    String baseUrl = AfconConfig.baseUrl,
  }) : _cacheBox = cacheBox {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
      headers: <String, dynamic>{'Accept': 'application/json'},
      // Seuls 2xx sont des succès → onError reçoit bien les 4xx/5xx.
      validateStatus: (int? s) => s != null && s >= 200 && s < 300,
    ));

    _dio.interceptors.addAll(<Interceptor>[
      AfconApiInterceptor(getToken: getToken, onErrorLogger: onErrorLogger),
      RetryInterceptor(
        dio: _dio,
        retries: AfconConfig.maxRetries,
        delays: List<Duration>.generate(
          AfconConfig.maxRetries,
          (i) => AfconConfig.retryBaseDelay * (i + 1),
        ),
      ),
    ]);
  }

  String _cacheKey(String path, Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return path;
    final keys = query.keys.toList()..sort();
    final q = keys
        .map((k) =>
            '${Uri.encodeQueryComponent(k)}='
            '${Uri.encodeQueryComponent('${query[k] ?? ''}')}')
        .join('&');
    return '$path?$q';
  }

  // ✅ FIX 10 : lecture cache totalement protégée.
  Map<String, dynamic>? _readCache(String key) {
    String? raw;
    try {
      raw = _cacheBox?.get(key);
    } catch (_) {
      raw = null;
    }
    raw ??= _memoryCache[key];
    if (raw == null || raw.isEmpty) return null;
    try {
      return _asMap(jsonDecode(raw));
    } catch (_) {
      _memoryCache.remove(key);
      return null;
    }
  }

  void _writeCache(String key, Map<String, dynamic> data) {
    if (data.isEmpty) return;
    try {
      final encoded = jsonEncode(<String, dynamic>{
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': data,
      });
      _memoryCache[key] = encoded;
      _cacheBox?.put(key, encoded);
    } catch (_) {}
  }

  Map<String, dynamic>? _freshCache(String key, Duration ttl) {
    final entry = _readCache(key);
    if (entry == null) return null;
    final ts = int.tryParse(entry['timestamp']?.toString() ?? '');
    if (ts == null) return null;
    final age = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(ts));
    if (age >= ttl) return null;
    final data = _asMap(entry['data']);
    return data.isEmpty ? null : data;
  }

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Map<String, dynamic>)? parser,
    Duration cacheTtl = AfconConfig.cacheDuration,
    bool forceRefresh = false,
  }) async {
    final key = _cacheKey(path, queryParameters);

    if (!forceRefresh && cacheTtl > Duration.zero) {
      final cached = _freshCache(key, cacheTtl);
      if (cached != null) {
        return parser != null ? parser(cached) : cached as T;
      }
    }

    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final data = _asMap(response.data);
      _writeCache(key, data);
      return parser != null ? parser(data) : data as T;
    } on DioException catch (e) {
      // Repli hors ligne : cache même expiré.
      if (e.type != DioExceptionType.badCertificate &&
          e.type != DioExceptionType.cancel) {
        final stale = _readCache(key);
        if (stale != null) {
          final data = _asMap(stale['data']);
          if (data.isNotEmpty) {
            return parser != null ? parser(data) : data as T;
          }
        }
      }
      rethrow;
    }
  }

  Future<T> post<T>(
    String path,
    Object? data, {
    T Function(Map<String, dynamic>)? parser,
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.post<dynamic>(
      path,
      data: _sanitizePayload(data),
      queryParameters: queryParameters,
    );
    final map = _asMap(response.data);
    return parser != null ? parser(map) : map as T;
  }

  // ✅ FIX 5 : gère Map, List, scalaires et null sans crash.
  Object? _sanitizePayload(Object? value) {
    if (value is Map) {
      return value.map<String, dynamic>((k, v) {
        if (v is String) {
          return MapEntry(k.toString(), AfconSanitizer.sanitizeText(v));
        }
        if (v is Map || v is List) {
          return MapEntry(k.toString(), _sanitizePayload(v));
        }
        return MapEntry(k.toString(), v);
      });
    }
    if (value is List) return value.map(_sanitizePayload).toList();
    if (value is String) return AfconSanitizer.sanitizeText(value);
    return value;
  }

  void dispose() => _dio.close(force: true);
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 STATE IMMUBLE — aucune annotation, aucun part file
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconState {
  final List<AfconMatch> matches;
  final Map<String, AfconTeam> teamsById;
  final Map<String, AfconStadium> stadiumsById;
  final Map<String, AfconPlayer> playersById;
  final Map<String, AfconGroup> groupsByLetter;
  final Map<String, List<MatchEvent>> eventsByMatchId;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final DateTime? lastUpdated;
  final int currentPage;
  final bool hasMoreMatches;
  final List<String> liveMatchIds;

  const AfconState({
    this.matches = const <AfconMatch>[],
    this.teamsById = const <String, AfconTeam>{},
    this.stadiumsById = const <String, AfconStadium>{},
    this.playersById = const <String, AfconPlayer>{},
    this.groupsByLetter = const <String, AfconGroup>{},
    this.eventsByMatchId = const <String, List<MatchEvent>>{},
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.lastUpdated,
    this.currentPage = 0,
    this.hasMoreMatches = false,
    this.liveMatchIds = const <String>[],
  });

  static const Object _unset = Object();

  AfconState copyWith({
    List<AfconMatch>? matches,
    Map<String, AfconTeam>? teamsById,
    Map<String, AfconStadium>? stadiumsById,
    Map<String, AfconPlayer>? playersById,
    Map<String, AfconGroup>? groupsByLetter,
    Map<String, List<MatchEvent>>? eventsByMatchId,
    bool? isLoading,
    bool? isLoadingMore,
    Object? errorMessage = _unset,
    Object? lastUpdated = _unset,
    int? currentPage,
    bool? hasMoreMatches,
    List<String>? liveMatchIds,
  }) =>
      AfconState(
        matches: matches ?? this.matches,
        teamsById: teamsById ?? this.teamsById,
        stadiumsById: stadiumsById ?? this.stadiumsById,
        playersById: playersById ?? this.playersById,
        groupsByLetter: groupsByLetter ?? this.groupsByLetter,
        eventsByMatchId: eventsByMatchId ?? this.eventsByMatchId,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        errorMessage: identical(errorMessage, _unset)
            ? this.errorMessage
            : errorMessage as String?,
        lastUpdated: identical(lastUpdated, _unset)
            ? this.lastUpdated
            : lastUpdated as DateTime?,
        currentPage: currentPage ?? this.currentPage,
        hasMoreMatches: hasMoreMatches ?? this.hasMoreMatches,
        liveMatchIds: liveMatchIds ?? this.liveMatchIds,
      );

  // ─── Sélecteurs ───

  List<AfconMatch> get liveMatches =>
      matches.where((m) => m.status.isLive).toList();

  List<AfconMatch> get upcomingMatches =>
      matches.where((m) => m.status == MatchStatus.upcoming).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<AfconMatch> get finishedMatches =>
      matches.where((m) => m.status.isCompleted).toList()
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  List<AfconMatch> get featuredMatches {
    final f = matches.where((m) => m.isFeatured).toList();
    if (f.isNotEmpty) return f;
    final live = liveMatches;
    return live.isNotEmpty ? live : upcomingMatches.take(5).toList();
  }

  AfconTeam? teamById(String id) => teamsById[id];
  AfconStadium? stadiumById(String id) => stadiumsById[id];
  AfconPlayer? playerById(String id) => playersById[id];
  AfconMatch? matchById(String id) {
    for (final m in matches) {
      if (m.id == id) return m;
    }
    return null;
  }

  List<AfconPlayer> playersByTeamId(String teamId) =>
      playersById.values.where((p) => p.teamId == teamId).toList()
        ..sort((a, b) => a.jerseyNumber.compareTo(b.jerseyNumber));

  List<MatchEvent> eventsFor(String matchId) =>
      eventsByMatchId[matchId] ?? const <MatchEvent>[];

  // ✅ FIX 7 : appelée par team_detail_page sur le STATE.
  List<AfconMatch> getMatchesForFavoriteTeam(String teamId) =>
      matches
          .where((m) => m.homeTeamId == teamId || m.awayTeamId == teamId)
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<AfconMatch> matchesForTeam(String teamId) =>
      getMatchesForFavoriteTeam(teamId);

  AfconGroup? groupOfTeam(String teamId) {
    for (final g in groupsByLetter.values) {
      if (g.teamIds.contains(teamId)) return g;
    }
    return null;
  }

  AfconGroup? groupByLetter(GroupLetter letter) =>
      groupsByLetter[letter.name] ?? groupsByLetter[letter.code];

  List<AfconTeam> groupStandings(GroupLetter letter) {
    final group = groupByLetter(letter);
    if (group == null) return const <AfconTeam>[];
    final teams = group.teamIds
        .map((id) => teamsById[id])
        .whereType<AfconTeam>()
        .toList();
    teams.sort((a, b) {
      if (b.points != a.points) return b.points.compareTo(a.points);
      if (b.goalDifference != a.goalDifference) {
        return b.goalDifference.compareTo(a.goalDifference);
      }
      if (b.goalsFor != a.goalsFor) return b.goalsFor.compareTo(a.goalsFor);
      return a.goalsAgainst.compareTo(b.goalsAgainst);
    });
    return teams;
  }

  bool get isEmpty =>
      matches.isEmpty && teamsById.isEmpty && playersById.isEmpty;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 NOTIFIER — Riverpod sans codegen
// ═══════════════════════════════════════════════════════════════════════════

class AfconNotifier extends Notifier<AfconState> {
  AfconApiClient? _api;
  Timer? _liveRefreshTimer;
  int _liveFailures = 0;
  bool _bootstrapped = false;
  bool _loading = false;

  @override
  AfconState build() {
    ref.onDispose(() {
      _liveRefreshTimer?.cancel();
      _liveRefreshTimer = null;
      _api?.dispose();
      _api = null;
    });
    return const AfconState();
  }

  // ─── Client (création paresseuse, Hive tolérant) ───

  void _ensureApi() {
    if (_api != null) return;
    Box<String>? box;
    try {
      if (Hive.isBoxOpen(AfconConfig.cacheBoxName)) {
        box = Hive.box<String>(AfconConfig.cacheBoxName);
      }
    } catch (_) {
      box = null;
    }
    _api = AfconApiClient(
      getToken: () => ref.read(userTokenProvider),
      onErrorLogger: (e) => ref.read(errorLoggerProvider).log(e),
      cacheBox: box,
    );
  }

  void _log(String message) => ref.read(errorLoggerProvider).log(message);

  // ─── Bootstrap ───

  Future<void> ensureLoaded() async {
    if (_bootstrapped || _loading) return;
    await initialize();
  }

  // ✅ FIX 13 : chaque endpoint est isolé ; un échec n'annule pas les autres.
  Future<void> initialize() async {
    if (_loading) return;
    _loading = true;
    _bootstrapped = true;
    _ensureApi();

    state = state.copyWith(isLoading: true, errorMessage: null);

    final failures = <String>[];

    Future<void> run(String label, Future<void> Function() task) async {
      try {
        await task();
      } catch (e, st) {
        failures.add(label);
        ref.read(errorLoggerProvider).logError(label, e, st);
      }
    }

    await Future.wait<void>(<Future<void>>[
      run('loadTeams', _loadTeams),
      run('loadStadiums', _loadStadiums),
      run('loadGroups', _loadGroups),
      run('loadTopPlayers', _loadTopPlayers),
      run('loadMatches', () => _loadMatches(page: 0, reset: true)),
    ]);

    final matchesFailed = failures.contains('loadMatches');
    state = state.copyWith(
      isLoading: false,
      lastUpdated: DateTime.now(),
      errorMessage: matchesFailed
          ? 'Impossible de charger les matchs. Vérifiez votre connexion.'
          : null,
    );

    _liveFailures = 0;
    _startLiveRefreshLoop();
    _loading = false;
  }

  // ─── Matchs ───

  Future<void> _loadMatches({required int page, bool reset = false}) async {
    final response = await _api!.get<Map<String, dynamic>>(
      '/matches',
      queryParameters: <String, dynamic>{
        'page': page,
        'limit': AfconConfig.pageSize,
        'season': '2027',
      },
      cacheTtl: page == 0
          ? AfconConfig.cacheDuration
          : const Duration(hours: 1),
    );

    // ✅ FIX 6 : parsing défensif.
    final incoming = _parseEach(_asList(response), AfconMatch.fromJson);

    final merged = <String, AfconMatch>{
      for (final m in (reset ? const <AfconMatch>[] : state.matches)) m.id: m,
    };
    for (final m in incoming) {
      merged[m.id] = m;
    }
    final all = merged.values.toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    state = state.copyWith(
      matches: all,
      currentPage: page,
      hasMoreMatches: incoming.length == AfconConfig.pageSize,
      // ✅ FIX 8 : liveMatchIds calculé sur TOUT le state.
      liveMatchIds:
          all.where((m) => m.status.isLive).map((m) => m.id).toList(),
    );

    for (final m in incoming.where((m) => m.status.isLive)) {
      unawaited(_loadMatchDetails(m.id));
    }
  }

  Future<void> loadMoreMatches() async {
    if (state.isLoadingMore || !state.hasMoreMatches) return;
    _ensureApi();
    state = state.copyWith(isLoadingMore: true);
    try {
      await _loadMatches(page: state.currentPage + 1);
    } catch (e) {
      _log('loadMoreMatches: $e');
    } finally {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refreshMatches() async {
    _ensureApi();
    try {
      await _loadMatches(page: 0, reset: true);
      state = state.copyWith(lastUpdated: DateTime.now(), errorMessage: null);
      _liveFailures = 0;
      _startLiveRefreshLoop();
    } catch (e) {
      _log('refreshMatches: $e');
      state = state.copyWith(
        errorMessage: 'Synchronisation impossible. Données en cache.',
      );
    }
  }

  // ─── Détails d'un match ───

  Future<void> _loadMatchDetails(String matchId) async {
    try {
      final response = await _api!.get<Map<String, dynamic>>(
        '/matches/$matchId/details',
        cacheTtl: AfconConfig.detailsCacheTtl,
      );

      // ✅ FIX 12 : un événement invalide n'invalide pas tout le lot.
      final rawEvents = response['events'];
      final events = <MatchEvent>[];
      if (rawEvents is List) {
        for (final e in rawEvents.whereType<Map>()) {
          try {
            events.add(MatchEvent.fromJson(_asMap(e)));
          } catch (_) {}
        }
      }
      events.sort((a, b) => a.minute.compareTo(b.minute));

      MatchStatistics? statistics;
      if (response['statistics'] != null) {
        try {
          statistics = MatchStatistics.fromJson(_asMap(response['statistics']));
        } catch (_) {}
      }

      AfconMatch? updated;
      if (response['match'] != null) {
        try {
          updated = AfconMatch.fromJson(_asMap(response['match']));
        } catch (_) {}
      }

      state = state.copyWith(
        eventsByMatchId: <String, List<MatchEvent>>{
          ...state.eventsByMatchId,
          matchId: events,
        },
        matches: state.matches.map((m) {
          if (m.id != matchId) return m;
          final base = updated ?? m;
          return base.copyWith(statistics: statistics ?? m.statistics);
        }).toList(),
        liveMatchIds: state.matches
            .map((m) => m.id == matchId ? (updated ?? m) : m)
            .where((m) => m.status.isLive)
            .map((m) => m.id)
            .toList(),
      );
    } catch (e) {
      _log('loadMatchDetails($matchId): $e');
      rethrow;
    }
  }

  Future<void> reloadMatchDetails(String matchId) async {
    _ensureApi();
    try {
      await _loadMatchDetails(matchId);
    } catch (_) {}
  }

  // ─── Entités ───

  Future<void> _loadTeams() async {
    final response = await _api!.get<Map<String, dynamic>>(
      '/teams',
      cacheTtl: const Duration(hours: 1),
    );
    final teams = _parseEach(_asList(response), AfconTeam.fromJson);
    if (teams.isEmpty) return;
    state = state.copyWith(
      teamsById: <String, AfconTeam>{for (final t in teams) t.id: t},
    );
  }

  Future<void> _loadStadiums() async {
    final response = await _api!.get<Map<String, dynamic>>(
      '/stadiums',
      cacheTtl: const Duration(hours: 6),
    );
    final items = _parseEach(_asList(response), AfconStadium.fromJson);
    if (items.isEmpty) return;
    state = state.copyWith(
      stadiumsById: <String, AfconStadium>{for (final s in items) s.id: s},
    );
  }

  Future<void> _loadGroups() async {
    final response = await _api!.get<Map<String, dynamic>>(
      '/groups',
      cacheTtl: const Duration(minutes: 10),
    );
    final items = _parseEach(_asList(response), AfconGroup.fromJson);
    if (items.isEmpty) return;
    state = state.copyWith(
      groupsByLetter: <String, AfconGroup>{
        for (final g in items) g.letter.name: g,
      },
    );
  }

  Future<void> _loadTopPlayers() async {
    final response = await _api!.get<Map<String, dynamic>>(
      '/players/top',
      queryParameters: <String, dynamic>{'limit': 100},
      cacheTtl: const Duration(minutes: 5),
    );
    final items = _parseEach(_asList(response), AfconPlayer.fromJson);
    if (items.isEmpty) return;
    state = state.copyWith(
      playersById: <String, AfconPlayer>{for (final p in items) p.id: p},
    );
  }

  Future<void> reloadPlayers() async {
    _ensureApi();
    try {
      await _loadTopPlayers();
    } catch (e) {
      _log('reloadPlayers: $e');
    }
  }

  // ─── Loop live ───

  // ✅ FIX 9 : backoff réarmable, compteur remis à zéro au 1ᵉʳ succès.
  void _startLiveRefreshLoop() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(
      AfconConfig.liveRefreshInterval,
      (_) async {
        final ids = state.liveMatchIds;
        if (ids.isEmpty) return;
        var anySuccess = false;
        for (final id in ids.take(AfconConfig.maxLiveBatch)) {
          try {
            await _loadMatchDetails(id);
            anySuccess = true;
          } catch (_) {}
        }
        if (anySuccess) {
          _liveFailures = 0;
          return;
        }
        _liveFailures++;
        if (_liveFailures >= AfconConfig.maxLiveFailures) {
          _liveRefreshTimer?.cancel();
          _liveRefreshTimer = null;
          _log('Live refresh en pause après $_liveFailures échecs consécutifs');
        }
      },
    );
  }

  void stopLiveRefresh() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = null;
  }

  void resumeLiveRefresh() {
    _liveFailures = 0;
    _startLiveRefreshLoop();
  }

  // ─── Actions utilisateur ───

  Future<void> followMatch(String matchId) async {
    _ensureApi();
    final previous = state.matches;
    state = state.copyWith(
      matches: state.matches
          .map((m) => m.id == matchId
              ? m.copyWith(viewersCount: m.viewersCount + 1)
              : m)
          .toList(),
    );
    try {
      await _api!.post<dynamic>('/matches/$matchId/follow', <String, dynamic>{});
    } catch (e) {
      state = state.copyWith(matches: previous);
      _log('followMatch: $e');
      rethrow;
    }
  }

  Future<void> submitPrediction({
    required String matchId,
    required int homeScore,
    required int awayScore,
  }) async {
    if (homeScore < 0 || homeScore > 20 || awayScore < 0 || awayScore > 20) {
      throw ArgumentError('Score invalide (0–20).');
    }
    _ensureApi();

    final prediction = AfconUserPrediction(
      id: 'pred_${DateTime.now().microsecondsSinceEpoch}',
      userId: ref.read(userIdProvider),
      matchId: matchId,
      predictedHomeScore: homeScore,
      predictedAwayScore: awayScore,
      createdAt: DateTime.now(),
    );

    await _api!.post<dynamic>('/predictions', prediction.toJson());

    state = state.copyWith(
      matches: state.matches
          .map((m) => m.id == matchId
              ? m.copyWith(predictionCount: m.predictionCount + 1)
              : m)
          .toList(),
    );
  }

  List<AfconMatch> getMatchesForFavoriteTeam(String teamId) =>
      state.getMatchesForFavoriteTeam(teamId);

  // ─── Recherche ───

  Future<List<Object>> search(String query) async {
    final q = AfconSanitizer.sanitizeText(query).toLowerCase().trim();
    if (q.length < 2) return const <Object>[];

    final results = <Object>[];

    final matchingTeams = state.teamsById.values.where((t) =>
        t.name.toLowerCase().contains(q) ||
        t.shortName.toLowerCase().contains(q));
    results.addAll(matchingTeams);

    results.addAll(state.playersById.values
        .where((p) => p.fullName.toLowerCase().contains(q)));

    final teamIds = matchingTeams.map((t) => t.id).toSet();
    results.addAll(state.matches.where((m) =>
        teamIds.contains(m.homeTeamId) || teamIds.contains(m.awayTeamId)));

    results.addAll(state.stadiumsById.values.where((s) =>
        s.name.toLowerCase().contains(q) || s.city.toLowerCase().contains(q)));

    return results;
  }

  void clearError() => state = state.copyWith(errorMessage: null);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDER PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

final NotifierProvider<AfconNotifier, AfconState> afconNotifierProvider =
    NotifierProvider<AfconNotifier, AfconState>(AfconNotifier.new);

/// Sélecteurs ciblés : évite les rebuilds inutiles sur les gros widgets.
final Provider<List<AfconMatch>> afconLiveMatchesProvider =
    Provider<List<AfconMatch>>(
        (ref) => ref.watch(afconNotifierProvider).liveMatches);

final Provider<List<AfconMatch>> afconUpcomingMatchesProvider =
    Provider<List<AfconMatch>>(
        (ref) => ref.watch(afconNotifierProvider).upcomingMatches);

final Provider<bool> afconLoadingProvider =
    Provider<bool>((ref) => ref.watch(afconNotifierProvider).isLoading);

final Provider<String?> afconErrorProvider =
    Provider<String?>((ref) => ref.watch(afconNotifierProvider).errorMessage);
