// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_api_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔌 CLIENT HTTP CAN 2027 — Production-grade, multi-utilisateurs
// ─ Dio + intercepteurs : auth Bearer + refresh token transparent
// ─ Retry exponentiel avec backoff + jitter, respect strict de Retry-After
// ─ Circuit breaker (fermé / ouvert / demi-ouvert)
// ─ ETag / If-None-Match + revalidation 304 avec repli stale
// ─ Limiteur de concurrence équitable (slot transféré, pas de doublement)
// ─ Uploads multipart + téléchargement avec progression
// ─ Logging sécurisé : query params retirés, zéro token, zéro PII
// ─ Métriques observables via ValueNotifier
// ─ Aucun codegen : ni freezed, ni json_serializable, ni hive_generator
// ─ Dépendances : dio ^5.4.3 · flutter_riverpod ^2.6.1
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/afcon_models.dart';
import 'afcon_cache_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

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
  final int maxEtagEntries;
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
    this.maxEtagEntries = 300,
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
    int? maxEtagEntries,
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
        circuitBreakerReset: circuitBreakerReset ?? this.circuitBreakerReset,
        maxEtagEntries: maxEtagEntries ?? this.maxEtagEntries,
        clientVersion: clientVersion ?? this.clientVersion,
        platform: platform ?? this.platform,
        enableLogs: enableLogs ?? this.enableLogs,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🪪 TOKENS
// ═══════════════════════════════════════════════════════════════════════════

abstract class AfconTokenStore {
  String? get accessToken;
  String? get refreshToken;
  Future<String?> refresh();
  Future<void> onRefreshFailed();
}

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
      if (opened != null &&
          DateTime.now().difference(opened) > resetTimeout) {
        _state = CircuitState.halfOpen;
      }
    }
    return _state;
  }

  bool get allowsRequest => state != CircuitState.open;

  void recordSuccess() {
    _failureCount = 0;
    _state = CircuitState.closed;
    _openedAt = null;
  }

  /// ✅ FIX 9 : retourne `true` uniquement à l'ouverture effective du circuit.
  bool recordFailure() {
    _failureCount++;
    _lastFailure = DateTime.now();
    if (_failureCount >= failureThreshold && _state != CircuitState.open) {
      _state = CircuitState.open;
      _openedAt = DateTime.now();
      return true;
    }
    return false;
  }

  void reset() {
    _state = CircuitState.closed;
    _failureCount = 0;
    _lastFailure = null;
    _openedAt = null;
  }

  Map<String, dynamic> snapshot() => <String, dynamic>{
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
        circuitBreakerTrips: circuitBreakerTrips ?? this.circuitBreakerTrips,
        rateLimitedResponses:
            rateLimitedResponses ?? this.rateLimitedResponses,
        averageLatency: averageLatency ?? this.averageLatency,
      );

  double get successRate =>
      totalRequests == 0 ? 1 : successfulRequests / totalRequests;

  Map<String, dynamic> toJson() => <String, dynamic>{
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
// 🚦 LIMITEUR DE CONCURRENCE
// ✅ FIX 6 : le créneau est transféré au waiter, jamais libéré puis repris.
// ═══════════════════════════════════════════════════════════════════════════

class _RequestLimiter {
  final int maxConcurrent;
  int _inFlight = 0;
  final List<Completer<void>> _waiters = <Completer<void>>[];

  _RequestLimiter(int maxConcurrent)
      : maxConcurrent = maxConcurrent < 1 ? 1 : maxConcurrent;

  Future<T> run<T>(Future<T> Function() task) async {
    if (_inFlight >= maxConcurrent) {
      final completer = Completer<void>();
      _waiters.add(completer);
      await completer.future; // le créneau a déjà été réservé par le sortant
    } else {
      _inFlight++;
    }
    try {
      return await task();
    } finally {
      if (_waiters.isNotEmpty) {
        _waiters.removeAt(0).complete(); // transfert direct du créneau
      } else {
        _inFlight--;
      }
    }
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
  cancelled,
  unknown,
}

class AfconApiException implements Exception {
  final String message;
  final AfconApiErrorKind kind;
  final int? statusCode;
  final String? requestPath;
  final Map<String, dynamic>? details;
  final Object? originalError;

  const AfconApiException({
    required this.message,
    required this.kind,
    this.statusCode,
    this.requestPath,
    this.details,
    this.originalError,
  });

  // ✅ FIX 11 : `path` conservé, `details` normalisés quel que soit le Map.
  factory AfconApiException.fromDio(DioException err, {String? path}) {
    final status = err.response?.statusCode;
    final body = err.response?.data;
    final message = _extractMessage(body) ?? err.message ?? 'Erreur réseau';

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
      case DioExceptionType.cancel:
        kind = AfconApiErrorKind.cancelled;
        break;
      default:
        kind = _kindFromStatus(status);
    }

    return AfconApiException(
      message: message,
      kind: kind,
      statusCode: status,
      requestPath: path ?? err.requestOptions.path,
      details: body is Map ? castedMap(body) : null,
      originalError: err,
    );
  }

  static AfconApiErrorKind _kindFromStatus(int? status) {
    if (status == null) return AfconApiErrorKind.unknown;
    if (status == 401) return AfconApiErrorKind.unauthorized;
    if (status == 403) return AfconApiErrorKind.forbidden;
    if (status == 404) return AfconApiErrorKind.notFound;
    if (status == 400 || status == 422) return AfconApiErrorKind.validation;
    if (status == 429) return AfconApiErrorKind.rateLimited;
    if (status == 503) return AfconApiErrorKind.serviceUnavailable;
    if (status >= 500) return AfconApiErrorKind.serverError;
    return AfconApiErrorKind.unknown;
  }

  static String? _extractMessage(Object? body) {
    if (body is Map) {
      final direct = body['message'] ?? body['error'] ?? body['detail'];
      if (direct is String && direct.trim().isNotEmpty) return direct;
      final errors = body['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is String && first.isNotEmpty) return first;
        if (first is Map) {
          final m = first['message'] ?? first['detail'];
          if (m != null && m.toString().isNotEmpty) return m.toString();
        }
      }
    }
    if (body is String && body.trim().isNotEmpty && body.length < 300) {
      return body;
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
      case AfconApiErrorKind.cancelled:
        return 'Requête annulée.';
      case AfconApiErrorKind.unknown:
        return 'Une erreur inattendue est survenue.';
    }
  }

  @override
  String toString() =>
      'AfconApiException(${kind.name}, $statusCode, $requestPath, "$message")';
}

// ═══════════════════════════════════════════════════════════════════════════
// 🛠️ HELPERS
// ═══════════════════════════════════════════════════════════════════════════

Map<String, dynamic> castedMap(Object? value) {
  if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
  return <String, dynamic>{};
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
  final Map<String, String> _etagCache = <String, String>{};
  final math.Random _random = math.Random();

  // ✅ FIX 5 : métriques observables.
  final ValueNotifier<AfconApiMetrics> metricsNotifier =
      ValueNotifier<AfconApiMetrics>(const AfconApiMetrics());

  int _latencySampleSumMs = 0;
  int _latencySampleCount = 0;
  Completer<String?>? _refreshCompleter;
  bool _disposed = false;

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
      ..headers = <String, dynamic>{
        'Accept': 'application/json',
        'Accept-Language': 'fr,en,sw,ln',
        'X-Client-Version': config.clientVersion,
        'X-Platform': config.platform,
      }
      // ✅ FIX 2 : seuls 2xx et 304 sont des succès.
      // Les 4xx déclenchent onError → refresh token / retry / mapping d'erreur.
      ..validateStatus = (int? status) =>
          status != null &&
          ((status >= 200 && status < 300) || status == 304);

    _dio.interceptors.addAll(<Interceptor>[
      _AuthInterceptor(this),
      _RetryInterceptor(this),
      _EtagInterceptor(this),
      if (config.enableLogs) _SafeLogInterceptor(),
    ]);
  }

  AfconApiMetrics get metrics => metricsNotifier.value;
  CircuitState get circuitState => _circuitBreaker.state;
  Map<String, dynamic> get circuitSnapshot => _circuitBreaker.snapshot();

  // ─────────────────────────────────────────────────────────────────────
  // 🔥 GET
  // ─────────────────────────────────────────────────────────────────────

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Map<String, dynamic>)? parser,
    Duration? cacheTtl,
    bool forceRefresh = false,
    List<String>? cacheTags,
  }) async {
    return _limiter.run<T>(() async {
      _ensureCircuitAllows();
      final cacheKey = _buildCacheKey('GET', path, queryParameters);

      if (!forceRefresh && cache != null && cacheTtl != Duration.zero) {
        final cached = await cache!.readJson(cacheKey, ttl: cacheTtl);
        if (cached != null) {
          _recordMetrics(cached: true);
          return parser != null ? parser(cached) : cached as T;
        }
      }

      if (forceRefresh) _etagCache.remove(cacheKey);

      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.get<dynamic>(
          path,
          queryParameters: queryParameters,
          options: Options(extra: <String, dynamic>{
            '_cacheKey': cacheKey,
            '_cacheTags': cacheTags ?? const <String>[],
          }),
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);

        // ✅ FIX 4 : 304 → repli stale, puis re-fetch sans ETag si absent.
        if (response.statusCode == 304) {
          final stale = await cache?.readStaleJson(cacheKey);
          if (stale != null) {
            await cache?.touch(cacheKey);
            await _storeCache(cacheKey, stale, cacheTtl, cacheTags);
            _recordMetrics(cached: true);
            return parser != null ? parser(stale) : stale as T;
          }
          _etagCache.remove(cacheKey);
          final fresh = await _dio.get<dynamic>(
            path,
            queryParameters: queryParameters,
            options: Options(extra: <String, dynamic>{
              '_cacheKey': cacheKey,
              '_skipEtag': true,
            }),
          );
          final freshMap = castedMap(fresh.data);
          await _storeCache(cacheKey, freshMap, cacheTtl, cacheTags);
          _recordMetrics();
          return parser != null ? parser(freshMap) : freshMap as T;
        }

        final map = castedMap(response.data);
        await _storeCache(cacheKey, map, cacheTtl, cacheTags);
        _recordMetrics();
        return parser != null ? parser(map) : map as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);

        // Repli hors ligne sur une entrée expirée.
        if (e.type != DioExceptionType.badCertificate &&
            e.type != DioExceptionType.cancel) {
          final stale = await cache?.readStaleJson(cacheKey);
          if (stale != null) {
            _recordMetrics(cached: true);
            return parser != null ? parser(stale) : stale as T;
          }
        }
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔥 POST / PATCH / DELETE
  // ─────────────────────────────────────────────────────────────────────

  Future<T> post<T>(
    String path,
    Object? body, {
    T Function(Map<String, dynamic>)? parser,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _limiter.run<T>(() async {
      _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.post<dynamic>(
          path,
          data: _sanitizePayload(body),
          queryParameters: queryParameters,
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final map = castedMap(response.data);
        _recordMetrics();
        return parser != null ? parser(map) : map as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  Future<T> patch<T>(
    String path,
    Object? body, {
    T Function(Map<String, dynamic>)? parser,
  }) async {
    return _limiter.run<T>(() async {
      _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.patch<dynamic>(
          path,
          data: _sanitizePayload(body),
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final map = castedMap(response.data);
        _recordMetrics();
        return parser != null ? parser(map) : map as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  Future<void> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _limiter.run<void>(() async {
      _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        await _dio.delete<dynamic>(path, queryParameters: queryParameters);
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics();
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📤 UPLOAD / 📥 DOWNLOAD
  // ─────────────────────────────────────────────────────────────────────

  Future<T> upload<T>(
    String path, {
    required Map<String, MultipartFile> files,
    Map<String, String> fields = const <String, String>{},
    void Function(int sent, int total)? onProgress,
    T Function(Map<String, dynamic>)? parser,
  }) async {
    return _limiter.run<T>(() async {
      _ensureCircuitAllows();
      final form = FormData.fromMap(<String, dynamic>{...fields, ...files});
      final stopwatch = Stopwatch()..start();
      try {
        final response = await _dio.post<dynamic>(
          path,
          data: form,
          onSendProgress: onProgress,
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        final map = castedMap(response.data);
        _recordMetrics();
        return parser != null ? parser(map) : map as T;
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
  }

  Future<void> download(
    String path,
    String savePath, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    return _limiter.run<void>(() async {
      _ensureCircuitAllows();
      final stopwatch = Stopwatch()..start();
      try {
        await _dio.download(
          path,
          savePath,
          onReceiveProgress: onProgress,
          cancelToken: cancelToken,
        );
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics();
      } on DioException catch (e) {
        stopwatch.stop();
        _recordLatency(stopwatch.elapsed);
        _recordMetrics(success: false);
        throw AfconApiException.fromDio(e, path: path);
      }
    });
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
    _etagCache.clear();
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔒 INTERNE
  // ─────────────────────────────────────────────────────────────────────

  void _ensureCircuitAllows() {
    if (!_circuitBreaker.allowsRequest) {
      throw const AfconApiException(
        message:
            'Service temporairement indisponible, réessayez dans quelques secondes.',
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
    if (cache == null || data.isEmpty) return;
    await cache!.writeJson(
      key,
      data,
      ttl: ttl ?? config.cacheTtlDefault,
      tags: tags ?? const <String>[],
    );
  }

  String _buildCacheKey(
    String method,
    String path,
    Map<String, dynamic>? query,
  ) {
    if (query == null || query.isEmpty) return '$method:$path';
    return '$method:$path?${_canonicalQuery(query)}';
  }

  String _canonicalQuery(Map<String, dynamic> query) {
    final keys = query.keys.toList()..sort();
    return keys
        .map((k) =>
            '${Uri.encodeQueryComponent(k)}='
            '${Uri.encodeQueryComponent('${query[k] ?? ''}')}')
        .join('&');
  }

  Object? _sanitizePayload(Object? value) {
    if (value is FormData || value is MultipartFile) return value;
    if (value is Map) {
      return value.map<String, dynamic>((k, v) {
        if (v is String) {
          return MapEntry(k.toString(), AfconSanitizer.sanitizeText(v));
        }
        if (v is Map || v is List) return MapEntry(k.toString(), _sanitizePayload(v));
        return MapEntry(k.toString(), v);
      });
    }
    if (value is List) return value.map(_sanitizePayload).toList();
    return value;
  }

  // ✅ FIX 8 : cache ETag borné (FIFO sur la clé la plus ancienne).
  void _rememberEtag(String key, String etag) {
    if (_etagCache.length >= config.maxEtagEntries &&
        !_etagCache.containsKey(key)) {
      _etagCache.remove(_etagCache.keys.first);
    }
    _etagCache[key] = etag;
  }

  void _recordLatency(Duration d) {
    _latencySampleSumMs += d.inMilliseconds;
    _latencySampleCount++;
    if (_latencySampleCount >= 50) {
      final avg = _latencySampleSumMs ~/ _latencySampleCount;
      _updateMetrics(
        metrics.copyWith(averageLatency: Duration(milliseconds: avg)),
      );
      _latencySampleSumMs = 0;
      _latencySampleCount = 0;
    }
  }

  void _updateMetrics(AfconApiMetrics next) {
    if (_disposed) return;
    metricsNotifier.value = next;
  }

  void _recordMetrics({bool success = true, bool cached = false}) {
    final m = metrics;
    _updateMetrics(m.copyWith(
      totalRequests: m.totalRequests + 1,
      successfulRequests:
          success ? m.successfulRequests + 1 : m.successfulRequests,
      failedRequests: success ? m.failedRequests : m.failedRequests + 1,
      cachedResponses: cached ? m.cachedResponses + 1 : m.cachedResponses,
    ));
  }

  void _recordRetry() {
    final m = metrics;
    _updateMetrics(m.copyWith(retriedRequests: m.retriedRequests + 1));
  }

  void _recordRateLimit() {
    final m = metrics;
    _updateMetrics(
      m.copyWith(rateLimitedResponses: m.rateLimitedResponses + 1),
    );
  }

  void _recordCircuitTrip() {
    final m = metrics;
    _updateMetrics(m.copyWith(circuitBreakerTrips: m.circuitBreakerTrips + 1));
  }

  /// Une seule tentative de refresh, même si N requêtes tombent en 401.
  Future<String?> _performTokenRefresh() {
    final existing = _refreshCompleter;
    if (existing != null) return existing.future;

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    Future<void>(() async {
      try {
        final newToken = await tokenStore.refresh();
        if (newToken == null) await tokenStore.onRefreshFailed();
        if (!completer.isCompleted) completer.complete(newToken);
      } catch (_) {
        try {
          await tokenStore.onRefreshFailed();
        } catch (_) {}
        if (!completer.isCompleted) completer.complete(null);
      } finally {
        _refreshCompleter = null;
      }
    });

    return completer.future;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _dio.close(force: true);
    metricsNotifier.dispose();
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
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }
    if (err.requestOptions.path.contains('/auth/refresh') ||
        err.requestOptions.extra['_authRetried'] == true) {
      handler.next(err);
      return;
    }

    final newToken = await _service._performTokenRefresh();
    if (newToken == null || newToken.isEmpty) {
      handler.next(err);
      return;
    }

    final original = err.requestOptions;
    original.headers['Authorization'] = 'Bearer $newToken';
    original.extra['_authRetried'] = true;
    try {
      handler.resolve(await _service._dio.fetch<dynamic>(original));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

class _RetryInterceptor extends Interceptor {
  final AfconApiService _service;
  static const Set<int> _retryableStatuses = <int>{408, 425, 429, 502, 503, 504};

  _RetryInterceptor(this._service);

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
    return _retryableStatuses.contains(status) || status >= 500;
  }

  bool _isServerError(DioException err) {
    final status = err.response?.statusCode;
    return status != null && status >= 500;
  }

  // ✅ FIX 7 : jitter borné, jamais nextInt(0).
  Duration _computeDelay(int attempt, DioException err) {
    final retryAfter = err.response?.headers.value('retry-after');
    if (retryAfter != null && retryAfter.isNotEmpty) {
      final seconds = int.tryParse(retryAfter.trim());
      if (seconds != null && seconds > 0) {
        return Duration(seconds: seconds > 120 ? 120 : seconds);
      }
      final date = DateTime.tryParse(retryAfter.trim());
      if (date != null) {
        final diff = date.toLocal().difference(DateTime.now());
        if (diff > Duration.zero) {
          return diff > const Duration(seconds: 120)
              ? const Duration(seconds: 120)
              : diff;
        }
      }
    }

    final baseMs = _service.config.retryBaseDelay.inMilliseconds;
    final safeBase = baseMs < 1 ? 1 : baseMs;
    final cappedAttempt = attempt > 6 ? 6 : attempt;
    final expMs = safeBase * math.pow(2, cappedAttempt).toInt();
    final jitterMs = _service._random.nextInt(safeBase);
    final totalMs = expMs + jitterMs;
    return Duration(milliseconds: totalMs > 30000 ? 30000 : totalMs);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final status = response.statusCode ?? 200;
    if (status < 500) _service._circuitBreaker.recordSuccess();
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra['retryAttempt'] as int?) ?? 0;

    if (!_shouldRetry(err) || attempt >= _service.config.maxRetries) {
      if (_isServerError(err)) {
        // ✅ FIX 9 : compte uniquement l'ouverture effective.
        if (_service._circuitBreaker.recordFailure()) {
          _service._recordCircuitTrip();
        }
      }
      handler.next(err);
      return;
    }

    if (err.response?.statusCode == 429) _service._recordRateLimit();

    await Future<void>.delayed(_computeDelay(attempt, err));
    err.requestOptions.extra['retryAttempt'] = attempt + 1;

    try {
      final response = await _service._dio.fetch<dynamic>(err.requestOptions);
      _service._recordRetry();
      _service._circuitBreaker.recordSuccess();
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

class _EtagInterceptor extends Interceptor {
  final AfconApiService _service;
  _EtagInterceptor(this._service);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() == 'GET' &&
        options.extra['_skipEtag'] != true) {
      final cacheKey = options.extra['_cacheKey'] as String?;
      final etag = cacheKey == null ? null : _service._etagCache[cacheKey];
      if (etag != null) options.headers['If-None-Match'] = etag;
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final cacheKey = response.requestOptions.extra['_cacheKey'] as String?;
    final etag = response.headers.value('etag');
    if (cacheKey != null && etag != null && etag.isNotEmpty) {
      _service._rememberEtag(cacheKey, etag);
    }
    handler.next(response);
  }
}

/// ✅ FIX 3 : la query est réellement supprimée (null la conservait).
class _SafeLogInterceptor extends Interceptor {
  String _safeUrl(Uri uri) {
    final buffer = StringBuffer();
    if (uri.hasScheme) buffer.write('${uri.scheme}://');
    buffer.write(uri.host);
    if (uri.hasPort) buffer.write(':${uri.port}');
    buffer.write(uri.path);
    return buffer.toString();
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[AFCON→] ${options.method} ${_safeUrl(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('[AFCON←] ${response.statusCode} '
        '${_safeUrl(response.requestOptions.uri)}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('[AFCON✗] ${err.requestOptions.method} '
        '${_safeUrl(err.requestOptions.uri)} '
        'status=${err.response?.statusCode} type=${err.type.name}');
    handler.next(err);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDERS RIVERPOD
// ═══════════════════════════════════════════════════════════════════════════

final Provider<AfconApiConfig> afconApiConfigProvider =
    Provider<AfconApiConfig>((ref) {
  // ✅ FIX 1 : plus de `const` devant un membre statique.
  return AfconApiConfig.production;
});

final Provider<AfconTokenStore> afconTokenStoreProvider =
    Provider<AfconTokenStore>((ref) => const AfconAnonymousTokenStore());

final Provider<AfconApiService> afconApiServiceProvider =
    Provider<AfconApiService>((ref) {
  final service = AfconApiService(
    config: ref.watch(afconApiConfigProvider),
    tokenStore: ref.watch(afconTokenStoreProvider),
    cache: ref.watch(afconCacheServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// ✅ FIX 5 : se recalcule à chaque mise à jour des métriques.
final Provider<AfconApiMetrics> afconApiMetricsProvider =
    Provider<AfconApiMetrics>((ref) {
  final notifier = ref.watch(afconApiServiceProvider).metricsNotifier;
  void onChange() => ref.invalidateSelf();
  notifier.addListener(onChange);
  ref.onDispose(() => notifier.removeListener(onChange));
  return notifier.value;
});

final Provider<Map<String, dynamic>> afconCircuitSnapshotProvider =
    Provider<Map<String, dynamic>>((ref) {
  ref.watch(afconApiMetricsProvider); // resynchronise à chaque événement
  return ref.watch(afconApiServiceProvider).circuitSnapshot;
});
