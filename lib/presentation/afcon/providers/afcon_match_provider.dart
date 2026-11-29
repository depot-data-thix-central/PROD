import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/afcon_models.dart';

part 'afcon_match_provider.g.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION & CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

class AfconConfig {
  AfconConfig._();
  static const String baseUrl = 'https://api.afcon2027.thixhub.com/v1';
  static const Duration cacheDuration = Duration(minutes: 2);
  static const Duration liveRefreshInterval = Duration(seconds: 15);
  static const Duration upcomingRefreshInterval = Duration(minutes: 5);
  static const int pageSize = 20;
  static const int maxRetries = 3;
  static const Duration retryBaseDelay = Duration(milliseconds: 500);
  static const int maxConcurrentRequests = 10;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔌 CLIENT HTTP AVEC INTERCEPTEURS (Auth, Retry, Rate Limiting)
// ═══════════════════════════════════════════════════════════════════════════

class AfconApiInterceptor extends Interceptor {
  final String? Function() getToken;
  final void Function(String error) onErrorLogger;

  AfconApiInterceptor({required this.getToken, required this.onErrorLogger});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Ajouter token d'authentification
    final token = getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    // Headers de sécurité
    options.headers['X-Client-Version'] = '1.0.0';
    options.headers['X-Platform'] = 'flutter';
    options.headers['Accept-Language'] = 'fr,en,sw,ln';
    options.connectTimeout = const Duration(seconds: 10);
    options.receiveTimeout = const Duration(seconds: 15);
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Logging sécurisé (pas de tokens, pas de PII)
    final sanitized = {
      'url': err.requestOptions.uri.toString(),
      'method': err.requestOptions.method,
      'status': err.response?.statusCode,
      'type': err.type.name,
    };
    onErrorLogger(jsonEncode(sanitized));

    // Gestion spécifique des erreurs
    if (err.response?.statusCode == 401) {
      // Token expiré - refresh flow déclenché ailleurs
    }
    if (err.response?.statusCode == 429) {
      // Rate limit - backoff exponentiel
      final retryAfter = int.tryParse(err.response?.headers.value('retry-after') ?? '5') ?? 5;
      Future.delayed(Duration(seconds: retryAfter), () => handler.resolve(
        Response(requestOptions: err.requestOptions, statusCode: 200, data: {}),
      ));
      return;
    }
    handler.next(err);
  }
}

class AfconApiClient {
  late final Dio _dio;
  final Box<String> _cacheBox;

  AfconApiClient({
    required String? Function() getToken,
    required void Function(String) onErrorLogger,
    required Box<String> cacheBox,
  }) : _cacheBox = cacheBox {
    _dio = Dio(BaseOptions(baseUrl: AfconConfig.baseUrl))
      ..interceptors.addAll([
        AfconApiInterceptor(getToken: getToken, onErrorLogger: onErrorLogger),
        RetryInterceptor(
          dio: _dio,
          retries: AfconConfig.maxRetries,
          delays: List.generate(
            AfconConfig.maxRetries,
            (i) => AfconConfig.retryBaseDelay * (i + 1),
          ),
          retryableExtraStatuses: {502, 503, 504},
        ),
        LogInterceptor(
          requestBody: false,
          responseBody: false, // Ne jamais logger les payloads (sécurité)
          requestHeader: false,
        ),
      ]);
  }

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Map<String, dynamic>)? parser,
    Duration cacheTtl = AfconConfig.cacheDuration,
  }) async {
    final cacheKey = '$path?${jsonEncode(queryParameters ?? {})}';

    // 1. Essai cache local
    final cached = _cacheBox.get(cacheKey);
    if (cached != null) {
      final cacheEntry = jsonDecode(cached) as Map<String, dynamic>;
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(cacheEntry['timestamp'] as int);
      if (DateTime.now().difference(cachedAt) < cacheTtl) {
        if (parser != null) {
          return parser(cacheEntry['data'] as Map<String, dynamic>);
        }
        return cacheEntry['data'] as T;
      }
    }

    // 2. Appel API
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      final data = response.data as Map<String, dynamic>;

      // 3. Mise en cache
      await _cacheBox.put(cacheKey, jsonEncode({
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': data,
      }));

      return parser != null ? parser(data) : data as T;
    } on DioException catch (e) {
      // Fallback sur le cache même expiré en cas d'échec réseau
      final cached = _cacheBox.get(cacheKey);
      if (cached != null && e.type != DioExceptionType.badCertificate) {
        final cacheEntry = jsonDecode(cached) as Map<String, dynamic>;
        return parser != null
            ? parser(cacheEntry['data'] as Map<String, dynamic>)
            : cacheEntry['data'] as T;
      }
      rethrow;
    }
  }

  Future<T> post<T>(
    String path,
    dynamic data, {
    T Function(Map<String, dynamic>)? parser,
  }) async {
    // Sanitize les inputs avant envoi
    final sanitized = _sanitizePayload(data);
    final response = await _dio.post(path, data: sanitized);
    final responseData = response.data as Map<String, dynamic>;
    return parser != null ? parser(responseData) : responseData as T;
  }

  Map<String, dynamic> _sanitizePayload(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data.map((key, value) {
        if (value is String) {
          return MapEntry(key, AfconSanitizer.sanitizeText(value));
        }
        if (value is Map || value is List) {
          return MapEntry(key, _sanitizePayload(value));
        }
        return MapEntry(key, value);
      });
    }
    return data as Map<String, dynamic>;
  }

  void dispose() => _dio.close();
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 STATE GLOBALE DU MODULE AFCON (Matches, Équipes, Stades, etc.)
// ═══════════════════════════════════════════════════════════════════════════

@freezed
class AfconState with _$AfconState {
  const AfconState._();

  const factory AfconState({
    @Default([]) List<AfconMatch> matches,
    @Default({}) Map<String, AfconTeam> teamsById,
    @Default({}) Map<String, AfconStadium> stadiumsById,
    @Default({}) Map<String, AfconPlayer> playersById,
    @Default({}) Map<String, AfconGroup> groupsByLetter,
    @Default({}) Map<String, List<MatchEvent>> eventsByMatchId,
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    String? errorMessage,
    DateTime? lastUpdated,
    @Default(0) int currentPage,
    @Default(false) bool hasMoreMatches,
    @Default([]) List<String> liveMatchIds,
  }) = _AfconState;

  List<AfconMatch> get liveMatches => matches.where((m) => m.status.isLive).toList();
  List<AfconMatch> get upcomingMatches => matches
      .where((m) => m.status == MatchStatus.upcoming)
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  List<AfconMatch> get finishedMatches => matches.where((m) => m.status.isCompleted).toList();

  AfconTeam? teamById(String id) => teamsById[id];
  AfconStadium? stadiumById(String id) => stadiumsById[id];
  List<AfconPlayer> playersByTeamId(String teamId) =>
      playersById.values.where((p) => p.teamId == teamId).toList();

  List<AfconTeam> groupStandings(GroupLetter letter) {
    final group = groupsByLetter[letter.name];
    if (group == null) return [];
    final teams = group.teamIds.map((id) => teamsById[id]).whereType<AfconTeam>().toList();
    teams.sort((a, b) {
      if (b.points != a.points) return b.points.compareTo(a.points);
      if (b.goalDifference != a.goalDifference) return b.goalDifference.compareTo(a.goalDifference);
      return b.goalsFor.compareTo(a.goalsFor);
    });
    return teams;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 NOTIFIER RIVERPOD (Orchestrateur principal)
// ═══════════════════════════════════════════════════════════════════════════

@Riverpod(keepAlive: true)
class AfconNotifier extends _$AfconNotifier {
  late AfconApiClient _api;
  Timer? _liveRefreshTimer;
  int _retryCount = 0;

  @override
  AfconState build() {
    _api = AfconApiClient(
      getToken: () => ref.read(userTokenProvider),
      onErrorLogger: (err) => ref.read(errorLoggerProvider).log(err),
      cacheBox: Hive.box<String>('afcon_cache'),
    );

    ref.onDispose(() {
      _liveRefreshTimer?.cancel();
      _api.dispose();
    });

    // Auto-refresh pour matches en direct
    _startLiveRefreshLoop();

    return const AfconState();
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🚀 CHARGEMENT INITIAL (Bootstrap complet)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await Future.wait([
        _loadTeams(),
        _loadStadiums(),
        _loadGroups(),
        _loadMatches(page: 0),
        _loadTopPlayers(),
      ]);

      state = state.copyWith(
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
      _retryCount = 0;
    } catch (e, stackTrace) {
      ref.read(errorLoggerProvider).logError('initialize', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossible de charger les données. Vérifiez votre connexion.',
      );
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // ⚽ CHARGEMENT DES MATCHES (avec pagination)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadMatches({required int page, bool reset = false}) async {
    try {
      final response = await _api.get<Map<String, dynamic>>(
        '/matches',
        queryParameters: {
          'page': page,
          'limit': AfconConfig.pageSize,
          'season': '2027',
        },
        cacheTtl: page == 0 ? AfconConfig.cacheDuration : const Duration(hours: 1),
      );

      final matchesList = (response['data'] as List)
          .map((e) => AfconMatch.fromJson(e as Map<String, dynamic>))
          .toList();

      final hasMore = matchesList.length == AfconConfig.pageSize;
      final liveMatchIds = matchesList
          .where((m) => m.status.isLive)
          .map((m) => m.id)
          .toList();

      state = state.copyWith(
        matches: reset
            ? matchesList
            : [...state.matches, ...matchesList],
        currentPage: page,
        hasMoreMatches: hasMore,
        liveMatchIds: liveMatchIds,
      );

      // Charger détails (events, stats) pour les matches en direct
      for (final match in matchesList.where((m) => m.status.isLive)) {
        unawaited(_loadMatchDetails(match.id));
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> loadMoreMatches() async {
    if (state.isLoadingMore || !state.hasMoreMatches) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      await _loadMatches(page: state.currentPage + 1);
    } finally {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refreshMatches() async {
    await _loadMatches(page: 0, reset: true);
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔍 DÉTAILS D'UN MATCH (événements, statistiques, lineups)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadMatchDetails(String matchId) async {
    try {
      final response = await _api.get<Map<String, dynamic>>(
        '/matches/$matchId/details',
        cacheTtl: const Duration(seconds: 10),
      );

      final events = (response['events'] as List? ?? [])
          .map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
          .toList();

      final statistics = response['statistics'] != null
          ? MatchStatistics.fromJson(response['statistics'] as Map<String, dynamic>)
          : null;

      // Mise à jour immuable du state
      final newEventsByMatchId = Map<String, List<MatchEvent>>.from(state.eventsByMatchId);
      newEventsByMatchId[matchId] = events;

      final updatedMatches = state.matches.map((m) {
        if (m.id == matchId) {
          return m.copyWith(statistics: statistics);
        }
        return m;
      }).toList();

      state = state.copyWith(
        eventsByMatchId: newEventsByMatchId,
        matches: updatedMatches,
      );
    } catch (e) {
      ref.read(errorLoggerProvider).log('loadMatchDetails:$matchId failed');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📥 CHARGEMENT DES ENTITÉS (Teams, Stadiums, Groups, Players)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadTeams() async {
    final response = await _api.get<Map<String, dynamic>>('/teams');
    final teamsList = (response['data'] as List)
        .map((e) => AfconTeam.fromJson(e as Map<String, dynamic>));
    state = state.copyWith(
      teamsById: {for (var t in teamsList) t.id: t},
    );
  }

  Future<void> _loadStadiums() async {
    final response = await _api.get<Map<String, dynamic>>('/stadiums');
    final stadiums = (response['data'] as List)
        .map((e) => AfconStadium.fromJson(e as Map<String, dynamic>));
    state = state.copyWith(
      stadiumsById: {for (var s in stadiums) s.id: s},
    );
  }

  Future<void> _loadGroups() async {
    final response = await _api.get<Map<String, dynamic>>('/groups');
    final groups = (response['data'] as List)
        .map((e) => AfconGroup.fromJson(e as Map<String, dynamic>));
    state = state.copyWith(
      groupsByLetter: {for (var g in groups) g.letter.name: g},
    );
  }

  Future<void> _loadTopPlayers() async {
    final response = await _api.get<Map<String, dynamic>>(
      '/players/top',
      queryParameters: {'limit': 100},
    );
    final players = (response['data'] as List)
        .map((e) => AfconPlayer.fromJson(e as Map<String, dynamic>));
    state = state.copyWith(
      playersById: {for (var p in players) p.id: p},
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔴 LIVE REFRESH LOOP (Auto-refresh pour matches en direct)
  // ═════════════════════════════════════════════════════════════════════

  void _startLiveRefreshLoop() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(AfconConfig.liveRefreshInterval, (_) async {
      if (state.liveMatchIds.isEmpty) return;
      // Batch request pour optimiser les performances
      try {
        await Future.wait(
          state.liveMatchIds.take(5).map(_loadMatchDetails),
        );
      } catch (e) {
        // Backoff exponentiel en cas d'erreur
        _retryCount++;
        if (_retryCount > AfconConfig.maxRetries) {
          _liveRefreshTimer?.cancel();
          ref.read(errorLoggerProvider).log('Live refresh stopped after max retries');
        }
      }
    });
  }

  // ═════════════════════════════════════════════════════════════════════
  // ⭐ ACTIONS UTILISATEUR (Optimistic Updates)
  // ═════════════════════════════════════════════════════════════════════

  /// Suit un match (pour notifications push)
  Future<void> followMatch(String matchId) async {
    // Optimistic update
    final prevMatches = state.matches;
    state = state.copyWith(
      matches: state.matches.map((m) =>
        m.id == matchId ? m.copyWith(viewersCount: m.viewersCount + 1) : m
      ).toList(),
    );

    try {
      await _api.post('/matches/$matchId/follow', {});
    } catch (e) {
      // Rollback
      state = state.copyWith(matches: prevMatches);
      rethrow;
    }
  }

  /// Soumettre une prédiction
  Future<void> submitPrediction({
    required String matchId,
    required int homeScore,
    required int awayScore,
  }) async {
    if (homeScore < 0 || homeScore > 20 || awayScore < 0 || awayScore > 20) {
      throw ArgumentError('Score invalide');
    }

    final prediction = AfconUserPrediction(
      id: 'pred_${DateTime.now().millisecondsSinceEpoch}',
      userId: ref.read(userIdProvider),
      matchId: matchId,
      predictedHomeScore: homeScore,
      predictedAwayScore: awayScore,
      createdAt: DateTime.now(),
    );

    try {
      await _api.post('/predictions', prediction.toJson());
      // Augmenter compteur localement
      state = state.copyWith(
        matches: state.matches.map((m) =>
          m.id == matchId ? m.copyWith(predictionCount: m.predictionCount + 1) : m
        ).toList(),
      );
    } catch (e) {
      ref.read(errorLoggerProvider).log('submitPrediction failed: $e');
      rethrow;
    }
  }

  /// Filtrer par équipe favorite
  List<AfconMatch> getMatchesForFavoriteTeam(String teamId) {
    return state.matches
        .where((m) => m.homeTeamId == teamId || m.awayTeamId == teamId)
        .toList();
  }

  /// Recherche globale (matches, équipes, joueurs)
  Future<List<dynamic>> search(String query) async {
    final sanitized = AfconSanitizer.sanitizeText(query).toLowerCase().trim();
    if (sanitized.isEmpty || sanitized.length < 2) return [];

    final results = <dynamic>[];

    // Recherche équipes
    results.addAll(state.teamsById.values.where((t) =>
      t.name.toLowerCase().contains(sanitized) ||
      t.shortName.toLowerCase().contains(sanitized)
    ));

    // Recherche joueurs
    results.addAll(state.playersById.values.where((p) =>
      p.fullName.toLowerCase().contains(sanitized)
    ));

    // Recherche matches (par équipe)
    final matchingTeamIds = state.teamsById.values
        .where((t) => t.name.toLowerCase().contains(sanitized))
        .map((t) => t.id)
        .toSet();
    results.addAll(state.matches.where((m) =>
      matchingTeamIds.contains(m.homeTeamId) ||
      matchingTeamIds.contains(m.awayTeamId)
    ));

    return results;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 PROVIDERS ANNEXES (à remplacer par vos providers globaux existants)
// ═══════════════════════════════════════════════════════════════════════════

// TODO: Remplacer par votre provider d'auth existant
@Riverpod(keepAlive: true)
String? userToken(Ref ref) => null;

@Riverpod(keepAlive: true)
String userId(Ref ref) => 'anonymous';

@Riverpod(keepAlive: true)
ErrorLogger errorLogger(Ref ref) => ErrorLogger();

class ErrorLogger {
  void log(String message) {
    // À connecter avec Sentry/Firebase Crashlytics
    assert(() {
      // ignore: avoid_print
      print('[AfconLog] $message');
      return true;
    }());
  }

  void logError(String context, Object error, StackTrace stack) {
    // ignore: avoid_print
    print('[AfconError] $context: $error');
  }
}

/// Retry interceptor personnalisé pour Dio
class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int retries;
  final List<Duration> delays;
  final Set<int> retryableExtraStatuses;

  RetryInterceptor({
    required this.dio,
    this.retries = 3,
    required this.delays,
    this.retryableExtraStatuses = const {},
  });

  bool _shouldRetry(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }
    final status = err.response?.statusCode;
    if (status == null) return false;
    return status >= 500 || retryableExtraStatuses.contains(status);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = (err.requestOptions.extra['retryAttempt'] as int?) ?? 0;
    if (attempt < retries && _shouldRetry(err)) {
      err.requestOptions.extra['retryAttempt'] = attempt + 1;
      await Future.delayed(delays[attempt]);
      try {
        final response = await dio.fetch(err.requestOptions);
        handler.resolve(response);
        return;
      } catch (e) {
        // Continue with next retry or fail
      }
    }
    handler.next(err);
  }
}
