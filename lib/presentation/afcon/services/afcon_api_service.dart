// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_api_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔌 CLIENT HTTP CAN 2027 — Production-grade, multi-utilisateurs
// ─ Dio + intercepteurs : auth Bearer + refresh token transparent
// ─ Retry exponentiel avec backoff + jitter
// ─ Rate limiter adaptatif (429 → respect Retry-After)
// ─ Circuit breaker (3 seuils : fermé / ouvert / demi-ouvert)
// ─ Compression gzip automatique
// ─ ETag / If-None-Match pour économiser la bande passante
// ─ Uploads multipart avec progression
// ─ Logging sécurisé : zéro token / zéro PII dans les logs
// ─ Métriques exposées pour monitoring
// ─ Dépendances : dio ^5.4.3 · flutter_riverpod ^2.6.1
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/afcon_models.dart';
import 'afcon_cache_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

/// Configuration centralisée : un seul endroit à modifier par environnement.
@immutable
class AfconApiConfig {
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final int maxRetries;
  final Duration retryBaseDelay;
  final Duration cacheTtlDefault;
  final int maxConcurrentRequests;
  final int circuitBreakerThreshold;
  final Duration circuitBreakerReset;
  final String clientVersion;
  final String platform;
  final bool enableLogs;

  const AfconApiConfig({
    required this.baseUrl,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 15),
    this.sendTimeout = const Duration(seconds: 20),
    this.maxRetries = 3,
    this.retryBaseDelay = const Duration(milliseconds: 500),
    this.cacheTtlDefault = const Duration(minutes: 2),
    this.maxConcurrentRequests = 12,
    this.circuitBreakerThreshold = 5,
    this.circuitBreakerReset = const Duration(seconds: 30),
    this.clientVersion = '1.0.0',
    this.platform = 'flutter',
    this.enableLogs = kDebugMode,
  });

  static const AfconApiConfig production = AfconApiConfig(
    baseUrl: 'https://api.afcon2027.thixhub.com/v1',
    enableLogs: false,
  );

  static const AfconApiConfig staging = AfconApiConfig(
    baseUrl: 'https://staging.api.afcon2027.thixhub.com/v1',
    enableLogs: true,
  );

  AfconApiConfig copyWith({
    String? baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    int? maxRetries,
    Duration? retryBaseDelay,
    Duration? cacheTtlDefault,
    int? maxConcurrentRequests,
    int? circuitBreakerThreshold,
    Duration? circuitBreakerReset,
    String? clientVersion,
    String? platform,
    bool? enableLogs,
  }) =>
      AfconApiConfig(
        baseUrl: baseUrl ?? this.baseUrl,
        connectTimeout: connectTimeout ?? this.connectTimeout,
        receiveTimeout: receiveTimeout ?? this.receiveTimeout,
        sendTimeout: sendTimeout ?? this.sendTimeout,
        maxRetries: maxRetries ?? this.maxRetries,
        retryBaseDelay: retryBaseDelay ?? this.retryBaseDelay,
        cacheTtlDefault: cacheTtlDefault ?? this.cacheTtlDefault,
        maxConcurrentRequests:
            maxConcurrentRequests ?? this.maxConcurrentRequests,
        circuitBreakerThreshold:
            circuitBreakerThreshold ?? this.circuitBreakerThreshold,
        circuitBreakerReset:
            circuitBreakerReset ?? this.circuitBreakerReset,
        clientVersion: clientVersion ?? this.clientVersion,
        platform: platform ?? this.platform,
        enableLogs: enableLogs ?? this.enableLogs,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🪪 GESTIONNAIRE DE TOKENS (auth + refresh transparent)
// ═══════════════════════════════════════════════════════════════════════════

/// Contrat d'authentification : les providers auth de l'app
/// doivent implémenter cette interface.
abstract class AfconTokenStore {
  /// Token d'accès courant (peut être null si utilisateur non connecté).
  String? get accessToken;

  /// Token de rafraîchissement.
  String? get refreshToken;

  /// Tente de rafraîchir l'access token.
  /// Retourne le nouveau token ou `null` si le refresh a échoué.
  Future<String?> refresh();

  /// Déconnecte l'utilisateur après échec définitif du refresh.
  Future<void> onRefreshFailed();
}

/// Implémentation no-op : utilisée quand l'app est en mode anonyme.
class AfconAnonymousTokenStore implements AfconTokenStore {
  const AfconAnonymousTokenStore();

  @override
  String? get accessToken => null;
  @override
  String? get refreshToken => null;
  @override
  Future<String?> refresh() async => null;
  @override
  Future<void> onRefreshFailed() async {}
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛡️ CIRCUIT BREAKER
// ═══════════════════════════════════════════════════════════════════════════

enum CircuitState { closed, open, halfOpen }

/// Évite d'envoyer des requêtes à une API manifestement défaillante.
class AfconCircuitBreaker {
  final int failureThreshold;
  final Duration resetTimeout;

  CircuitState _state = CircuitState.closed;
  int _failureCount = 0;
  DateTime? _lastFailure;
  DateTime? _openedAt;

  AfconCircuitBreaker({
    required this.failureThreshold,
    required this.resetTimeout,
  });

  CircuitState get state {
    if (_state == CircuitState.open) {
      final opened = _openedAt;
      if (opened != null && DateTime.now().difference(opened) > resetTimeout) {
        _state = CircuitState.halfOpen;
      }
    }
    return _state;
  }

  bool get allowsRequest {
    final s = state;
    return s == CircuitState.closed || s == CircuitState.halfOpen;
  }

  void recordSuccess() {
    _failureCount = 0;
    _state = CircuitState.closed;
    _openedAt = null;
  }

  void recordFailure() {
    _failureCount++;
    _lastFailure = DateTime.now();
    if (_failureCount >= failureThreshold) {
      _state = CircuitState.open;
      _openedAt = DateTime.now();
    }
  }

  void reset() {
    _state = CircuitState.closed;
    _failureCount = 0;
    _lastFailure = null;
    _openedAt = null;
  }

  Map<String, dynamic> snapshot() => {
        'state': _state.name,
        'failureCount': _failureCount,
        'lastFailure': _lastFailure?.toIso8601String(),
        'openedAt': _openedAt?.toIso8601String(),
      };
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 MÉTRIQUES
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconApiMetrics {
  final int totalRequests;
  final int successfulRequests;
  final int failedRequests;
  final int cachedResponses;
  final int retriedRequests;
  final int circuitBreakerTrips;
  final int rateLimitedResponses;
  final Duration averageLatency;

  const AfconApiMetrics({
    this.totalRequests = 0,
    this.successfulRequests = 0,
    this.failedRequests = 0,
    this.cachedResponses = 0,
    this.retriedRequests = 0,
    this.circuitBreakerTrips = 0,
    this.rateLimitedResponses = 0,
    this.averageLatency = Duration.zero,
  });

  AfconApiMetrics copyWith({
    int? totalRequests,
    int? successfulRequests,
    int? failedRequests,
    int? cachedResponses,
    int? retriedRequests,
    int? circuitBreakerTrips,
    int? rateLimitedResponses,
    Duration? averageLatency,
  }) =>
      AfconApiMetrics(
        totalRequests: totalRequests ?? this.totalRequests,
        successfulRequests: successfulRequests ?? this.successfulRequests,
        failedRequests: failedRequests ?? this.failedRequests,
        cachedResponses: cachedResponses ?? this.cachedResponses,
        retriedRequests: retriedRequests ?? this.retriedRequests,
        circuitBreakerTrips:
            circuitBreakerTrips ?? this.circuitBreakerTrips,
        rateLimitedResponses:
            rateLimitedResponses ?? this.rateLimitedResponses,
        averageLatency: averageLatency ?? this.averageLatency,
      );

  double get successRate =>
      totalRequests == 0 ? 1 : successfulRequests / totalRequests;

  Map<String, dynamic> toJson() => {
        'totalRequests': totalRequests,
        'successfulRequests': successfulRequests,
        'failedRequests': failedRequests,
        'cachedResponses': cachedResponses,
        'retriedRequests': retriedRequests,
        'circuitBreakerTrips': circuitBreakerTrips,
        'rateLimitedResponses': rateLimitedResponses,
        'averageLatencyMs': averageLatency.inMilliseconds,
        'successRate': successRate,
      };
}

// ═══════════════════════════════════════════════════════════════════════════
// 🚦 RATE LIMITER
// ═══════════════════════════════════════════════════════════════════════════

class _RequestLimiter {
  final int maxConcurrent;
  int _inFlight = 0;
  final List<Completer<void>> _waiters = [];

  _RequestLimiter(this.maxConcurrent);

  Future<T> run<T>(Future<T> Function() task) async {
    if (_inFlight >= maxConcurrent) {
      final completer = Completer<void>();
      _waiters.add(completer);
      await completer.future;
    }
    _inFlight++;
    try {
      return await task();
    } finally {
      _inFlight--;
      if (_waiters.isNotEmpty) {
        final next = _waiters.removeAt(0);
        next.complete();
      }
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔌 SERVICE PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

class AfconApiService {
  final AfconApiConfig config;
  final AfconTokenStore tokenStore;
  final AfconCacheService? cache;
  final Dio _dio;
  final AfconCircuitBreaker _circuitBreaker;
  final _RequestLimiter _limiter;
  final Map<String, String> _etagCache = {};

  AfconApiMetrics _metrics = const AfconApiMetrics();
  int _latencySampleSumMs = 0;
  int _latencySampleCount = 0;

  /// File d'attente du refresh token : si N requêtes échouent en même temps
  /// sur un 401, une seule tentative de refresh est lancée, les autres
  /// attendent le résultat.
  Completer<String?>? _refreshCompleter;

  AfconApiService({
    required this.config,
    AfconTokenStore? tokenStore,
    this.cache,
    Dio? dio,
  })  : tokenStore = tokenStore ?? const AfconAnonymousTokenStore(),
        _dio = dio ?? Dio(),
        _circuitBreaker = AfconCircuitBreaker(
          failureThreshold: config.circuitBreakerThreshold,
          resetTimeout: config.circuitBreakerReset,
        ),
        _limiter = _RequestLimiter(config.maxConcurrentRequests) {
    _configureDio();
  }

  void _configureDio() {
    _dio.options
      ..baseUrl = config.baseUrl
      ..connectTimeout = config.connectTimeout
      ..receiveTimeout = config.receiveTimeout
      ..sendTimeout = config.sendTimeout
      ..responseType = ResponseType.json
      ..headers = {
        'Accept': 'application/json',
        'Accept-Encoding': 'gzip, deflate',
        'Accept-Language': 'fr,en,sw,ln',
        'X-Client-Version': config.clientVersion,
        'X-Platform': config.platform,
      }
      ..validateStatus = (status) => status != null && status < 500;

    _dio.interceptors.addAll([
      _AuthInterceptor(this),
      _RetryInterceptor(this),
      _EtagInterceptor(this),
      if (config.enableLogs) _SafeLogInterceptor(),
    ]);
  }

  AfconApiMetrics get metrics => _metrics;
  CircuitState get circuitState => _circuitBreaker.state;

  // ─────────────────────────────────────────────────────────────────────
  // 🔥 MÉTHODES HTTP
  // ─────────────────────────────────────────────────────────────────────

  /// GET avec cache optionnel, ETag et retry intégrés.
  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Map<String, dynamic>)? parser,
    Duration? cacheTtl,
    bool forceRefresh = false,
    List<String>? cacheTags,
  }) async {
    return _limiter.run(() async {
      await _ensureCircuitAllows();
      final cacheKey = _buildCacheKey('GET', path, queryParameters);

      // ── Lecture cache ──
      if (!forceRefresh && cache != null && cacheTtl != Duration.zero) {
        final cached = await cache!.readJson(cacheKey, ttl: cacheTtl);
        if (cached != null) {
          _recordMetrics(cached: true);
          return parser != null
              ? parser(castedMap(cached))
              : cached as T;
        }
      }

      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.get<dynamic>(
          path,
          queryParameters: queryParameters,
          options: Options(
            extra: {'_cacheKey': cacheKey, '_cacheTags': cacheTags ?? const []},
          ),
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);

        if (response.statusCode == 304) {
          final stale = await cache?.readJson(cacheKey, ttl: null);
          if (stale != null) {
            await cache?.touch(cacheKey);
            _recordMetrics(cached: true, success: true);
            return parser != null ? parser(castedMap(stale)) : stale as T;
          }
        }

        final data = response.data;
        final map = castedMap(data);
        await _storeCache(cacheKey, map, cacheTtl, cacheTags);
        _recordMetrics(success: true);
        return parser != null ? parser(map) : map as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false, error: e);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  /// POST avec sanitization du payload.
  Future<T> post<T>(
    String path,
    Object? body, {
    T Function(Map<String, dynamic>)? parser,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _limiter.run(() async {
      await _ensureCircuitAllows();
      final sanitized = _sanitizePayload(body);
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.post<dynamic>(
          path,
          data: sanitized,
          queryParameters: queryParameters,
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final data = castedMap(response.data);
        _recordMetrics(success: true);
        return parser != null ? parser(data) : data as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false, error: e);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  /// PATCH.
  Future<T> patch<T>(
    String path,
    Object? body, {
    T Function(Map<String, dynamic>)? parser,
  }) async {
    return _limiter.run(() async {
      await _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.patch<dynamic>(
          path,
          data: _sanitizePayload(body),
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final data = castedMap(response.data);
        _recordMetrics(success: true);
        return parser != null ? parser(data) : data as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false, error: e);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  /// DELETE.
  Future<void> delete(String path, {Map<String, dynamic>? queryParameters}) async {
    return _limiter.run(() async {
      await _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        await _dio.delete<dynamic>(path, queryParameters: queryParameters);
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: true);
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false, error: e);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  /// Upload multipart avec callback de progression.
  Future<T> upload<T>(
    String path, {
    required Map<String, MultipartFile> files,
    Map<String, String> fields = const {},
    void Function(int sent, int total)? onProgress,
    T Function(Map<String, dynamic>)? parser,
  }) async {
    return _limiter.run(() async {
      await _ensureCircuitAllows();
      final form = FormData.fromMap({
        ...fields,
        ...files,
      });
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.post<dynamic>(
          path,
          data: form,
          onSendProgress: onProgress,
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final data = castedMap(response.data);
        _recordMetrics(success: true);
        return parser != null ? parser(data) : data as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false, error: e);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  /// Téléchargement binaire vers un chemin local.
  Future<void> download(
    String path,
    String savePath, {
    void Function(int received, int total)? onProgress,
  }) async {
    await _ensureCircuitAllows();
    final stopwatch = Stopwatch()..start();
    try {
      await _dio.download(path, savePath, onReceiveProgress: onProgress);
      stopwatch.stop();
      _recordLatency(stopwatch.elapsed);
      _recordMetrics(success: true);
    } on DioException catch (e) {
      stopwatch.stop();
      _recordLatency(stopwatch.elapsed);
      _recordMetrics(success: false, error: e);
      throw AfconApiException.fromDio(e, path: path);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🧹 CACHE
  // ─────────────────────────────────────────────────────────────────────

  Future<void> invalidateCache({List<String>? tags}) async {
    if (cache == null) return;
    if (tags == null || tags.isEmpty) {
      await cache!.clearAll();
      _etagCache.clear();
      return;
    }
    await cache!.invalidateByTags(tags);
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔒 INTERNE
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _ensureCircuitAllows() async {
    if (!_circuitBreaker.allowsRequest) {
      throw AfconApiException(
        message: 'Service temporairement indisponible, réessayez dans quelques secondes.',
        kind: AfconApiErrorKind.serviceUnavailable,
        statusCode: 503,
      );
    }
  }

  Future<void> _storeCache(
    String key,
    Map<String, dynamic> data,
    Duration? ttl,
    List<String>? tags,
  ) async {
    if (cache == null) return;
    await cache!.writeJson(
      key,
      data,
      ttl: ttl ?? config.cacheTtlDefault,
      tags: tags ?? const [],
    );
  }

  String _buildCacheKey(
    String method,
    String path,
    Map<String, dynamic>? query,
  ) {
    final queryPart = query == null || query.isEmpty
        ? ''
        : '?${_canonicalQuery(query)}';
    return '$method:$path$queryPart';
  }

  String _canonicalQuery(Map<String, dynamic> query) {
    final entries = query.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent('${e.value ?? ''}')}')
        .join('&');
  }

  Object? _sanitizePayload(Object? value) {
    if (value is FormData || value is MultipartFile) return value;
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
    if (value is List) {
      return value.map(_sanitizePayload).toList();
    }
    return value;
  }

  void _recordLatency(Duration d) {
    _latencySampleSumMs += d.inMilliseconds;
    _latencySampleCount++;
    if (_latencySampleCount >= 50) {
      final avg = _latencySampleSumMs ~/ _latencySampleCount;
      _metrics = _metrics.copyWith(
        averageLatency: Duration(milliseconds: avg),
      );
      _latencySampleSumMs = 0;
      _latencySampleCount = 0;
    }
  }

  void _recordMetrics({
    bool success = true,
    bool cached = false,
    bool retried = false,
    bool rateLimited = false,
    DioException? error,
  }) {
    final total = _metrics.totalRequests + 1;
    _metrics = _metrics.copyWith(
      totalRequests: total,
      successfulRequests:
          success ? _metrics.successfulRequests + 1 : _metrics.successfulRequests,
      failedRequests:
          success ? _metrics.failedRequests : _metrics.failedRequests + 1,
      cachedResponses:
          cached ? _metrics.cachedResponses + 1 : _metrics.cachedResponses,
      retriedRequests:
          retried ? _metrics.retriedRequests + 1 : _metrics.retriedRequests,
      rateLimitedResponses: rateLimited
          ? _metrics.rateLimitedResponses + 1
          : _metrics.rateLimitedResponses,
    );
  }

  void _recordCircuitTrip() {
    _metrics = _metrics.copyWith(
      circuitBreakerTrips: _metrics.circuitBreakerTrips + 1,
    );
  }

  Future<String?> _performTokenRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<String?>();
    try {
      final newToken = await tokenStore.refresh();
      if (newToken == null) {
        await tokenStore.onRefreshFailed();
      }
      _refreshCompleter!.complete(newToken);
      return newToken;
    } catch (e) {
      await tokenStore.onRefreshFailed();
      _refreshCompleter!.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  void dispose() {
    _dio.close(force: true);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 INTERCEPTEURS
// ═══════════════════════════════════════════════════════════════════════════

class _AuthInterceptor extends Interceptor {
  final AfconApiService _service;
  _AuthInterceptor(this._service);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _service.tokenStore.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    if (status != 401) {
      handler.next(err);
      return;
    }

    // Ne pas rafraîchir si la requête elle-même est le refresh.
    final path = err.requestOptions.path;
    if (path.contains('/auth/refresh')) {
      handler.next(err);
      return;
    }

    final newToken = await _service._performTokenRefresh();
    if (newToken == null) {
      handler.next(err);
      return;

    }

    // Rejoue la requête avec le nouveau token.
    final original = err.requestOptions;
    original.headers['Authorization'] = 'Bearer $newToken';
    try {
      final retry = await _service._dio.fetch<dynamic>(original);
      handler.resolve(retry);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

class _RetryInterceptor extends Interceptor {
  final AfconApiService _service;
  static const Set<int> _retryableStatuses = {408, 425, 429, 502, 503, 504};

  _RetryInterceptor(this._service);

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra['retryAttempt'] as int?) ?? 0;
    final maxRetries = _service.config.maxRetries;

    if (!_shouldRetry(err) || attempt >= maxRetries) {
      if (_isServerError(err)) {
        _service._circuitBreaker.recordFailure();
        _service._recordCircuitTrip();
      }
      handler.next(err);
      return;
    }

    if (err.response?.statusCode == 429) {
      _service._recordMetrics(rateLimited: true);
    }

    final delay = _computeDelay(attempt, err);
    await Future<void>.delayed(delay);

    err.requestOptions.extra['retryAttempt'] = attempt + 1;
    try {
      final response = await _service._dio.fetch<dynamic>(err.requestOptions);
      _service._metrics = _service._metrics.copyWith(
        retriedRequests: _service._metrics.retriedRequests + 1,
      );
      _service._circuitBreaker.recordSuccess();
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final status = response.statusCode ?? 200;
    if (status < 500) {
      _service._circuitBreaker.recordSuccess();
    }
    handler.next(response);
  }

  bool _shouldRetry(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }
    final status = err.response?.statusCode;
    if (status == null) return false;
    return _retryableStatuses.contains(status) || status >= 500;
  }

  bool _isServerError(DioException err) {
    final status = err.response?.statusCode;
    return status != null && status >= 500;
  }

  Duration _computeDelay(int attempt, DioException err) {
    // 429 : respect strict du Retry-After.
    final retryAfter =
        err.response?.headers.value('retry-after');
    if (retryAfter != null) {
      final seconds = int.tryParse(retryAfter);
      if (seconds != null && seconds > 0) {
        return Duration(seconds: seconds);
      }
      final date = DateTime.tryParse(retryAfter);
      if (date != null) {
        final diff = date.difference(DateTime.now());
        if (diff > Duration.zero) return diff;
      }
    }

    // Backoff exponentiel + jitter pour éviter les orages synchronisés.
    final base = _service.config.retryBaseDelay;
    final exp = base * math.pow(2, attempt).toInt();
    final jitter = Duration(
      milliseconds: math.Random().nextInt(base.inMilliseconds),
    );
    return exp + jitter;
  }
}

class _EtagInterceptor extends Interceptor {
  final AfconApiService _service;
  _EtagInterceptor(this._service);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() != 'GET') {
      handler.next(options);
      return;
    }
    final cacheKey = options.extra['_cacheKey'] as String?;
    if (cacheKey != null) {
      final etag = _service._etagCache[cacheKey];
      if (etag != null) {
        options.headers['If-None-Match'] = etag;
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final cacheKey = response.requestOptions.extra['_cacheKey'] as String?;
    final etag = response.headers.value('etag');
    if (cacheKey != null && etag != null && etag.isNotEmpty) {
      _service._etagCache[cacheKey] = etag;
    }
    handler.next(response);
  }
}

/// Logger sécurisé : aucun token, aucune donnée utilisateur, aucun PII.
class _SafeLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[AFCON→] ${options.method} ${_safeUrl(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
      '[AFCON←] ${response.statusCode} ${_safeUrl(response.requestOptions.uri)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final sanitized = {
      'url': _safeUrl(err.requestOptions.uri),
      'method': err.requestOptions.method,
      'status': err.response?.statusCode,
      'type': err.type.name,
    };
    debugPrint('[AFCON✗] $sanitized');
    handler.next(err);
  }

  String _safeUrl(Uri uri) {
    // Supprime les query params potentiellement sensibles.
    return uri.replace(queryParameters: null).toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚠️ EXCEPTIONS
// ═══════════════════════════════════════════════════════════════════════════

enum AfconApiErrorKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  rateLimited,
  serverError,
  serviceUnavailable,
  validation,
  unknown,
}

class AfconApiException implements Exception {
  final String message;
  final AfconApiErrorKind kind;
  final int? statusCode;
  final Map<String, dynamic>? details;
  final Object? originalError;

  const AfconApiException({
    required this.message,
    required this.kind,
    this.statusCode,
    this.details,
    this.originalError,
  });

  factory AfconApiException.fromDio(DioException err, {String? path}) {
    final status = err.response?.statusCode;
    final body = err.response?.data;
    final message = _extractMessage(body) ??
        err.message ??
        'Erreur réseau';
    final details = body is Map<String, dynamic> ? body : null;

    AfconApiErrorKind kind;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        kind = AfconApiErrorKind.timeout;
        break;
      case DioExceptionType.connectionError:
        kind = AfconApiErrorKind.network;
        break;
      default:
        kind = _kindFromStatus(status);
    }

    return AfconApiException(
      message: message,
      kind: kind,
      statusCode: status,
      details: details,
      originalError: err,
    );
  }

  static AfconApiErrorKind _kindFromStatus(int? status) {
    if (status == null) return AfconApiErrorKind.unknown;
    if (status == 401) return AfconApiErrorKind.unauthorized;
    if (status == 403) return AfconApiErrorKind.forbidden;
    if (status == 404) return AfconApiErrorKind.notFound;
    if (status == 422 || status == 400) return AfconApiErrorKind.validation;
    if (status == 429) return AfconApiErrorKind.rateLimited;
    if (status == 503) return AfconApiErrorKind.serviceUnavailable;
    if (status >= 500) return AfconApiErrorKind.serverError;
    return AfconApiErrorKind.unknown;
  }

  static String? _extractMessage(Object? body) {
    if (body is Map) {
      final direct = body['message'] ?? body['error'] ?? body['detail'];
      if (direct is String && direct.isNotEmpty) return direct;
      final errors = body['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is String) return first;
        if (first is Map) {
          return (first['message'] ?? first['detail'])?.toString();
        }
      }
    }
    return null;
  }

  bool get isRetryable {
    switch (kind) {
      case AfconApiErrorKind.network:
      case AfconApiErrorKind.timeout:
      case AfconApiErrorKind.serverError:
      case AfconApiErrorKind.serviceUnavailable:
      case AfconApiErrorKind.rateLimited:
        return true;
      default:
        return false;
    }
  }

  String get userMessage {
    switch (kind) {
      case AfconApiErrorKind.network:
        return 'Vérifiez votre connexion internet et réessayez.';
      case AfconApiErrorKind.timeout:
        return 'Le serveur met trop de temps à répondre.';
      case AfconApiErrorKind.unauthorized:
        return 'Votre session a expiré, veuillez vous reconnecter.';
      case AfconApiErrorKind.forbidden:
        return 'Vous n\'avez pas accès à cette ressource.';
      case AfconApiErrorKind.notFound:
        return 'Cette ressource est introuvable.';
      case AfconApiErrorKind.rateLimited:
        return 'Trop de requêtes, réessayez dans quelques instants.';
      case AfconApiErrorKind.serverError:
      case AfconApiErrorKind.serviceUnavailable:
        return 'Service temporairement indisponible.';
      case AfconApiErrorKind.validation:
        return message;
      case AfconApiErrorKind.unknown:
        return 'Une erreur inattendue est survenue.';
    }
  }

  @override
  String toString() =>
      'AfconApiException(${kind.name}, $statusCode, "$message")';
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛠️ HELPERS
// ═══════════════════════════════════════════════════════════════════════════

Map<String, dynamic> castedMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return <String, dynamic>{};
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDERS RIVERPOD
// ═══════════════════════════════════════════════════════════════════════════

final afconApiConfigProvider = Provider<AfconApiConfig>((ref) {
  return const AfconApiConfig.production;
});

final afconTokenStoreProvider = Provider<AfconTokenStore>((ref) {
  // À brancher sur le provider auth global de l'application.
  return const AfconAnonymousTokenStore();
});

final afconApiServiceProvider = Provider<AfconApiService>((ref) {
  final config = ref.watch(afconApiConfigProvider);
  final tokenStore = ref.watch(afconTokenStoreProvider);
  final cache = ref.read(afconCacheServiceProvider);

  final service = AfconApiService(
    config: config,
    tokenStore: tokenStore,
    cache: cache,
  );
  ref.onDispose(service.dispose);
  return service;
});

final afconApiMetricsProvider = Provider<AfconApiMetrics>((ref) {
  return ref.watch(afconApiServiceProvider).metrics;
});
