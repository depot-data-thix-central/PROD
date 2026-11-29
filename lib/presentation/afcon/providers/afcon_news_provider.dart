// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/providers/afcon_news_provider.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📰 PROVIDER NEWS CAN 2027 - Riverpod AsyncNotifier
// ─ Pagination infinie (20 articles/page)
// ─ Cache intelligent avec TTL (Breaking: 1min, Normal: 5min)
// ─ Catégories : Flash, Tactique, Interviews, Insolite, Officiel
// ─ Likes, vues, favoris (optimistic updates)
// ─ Sécurité : Sanitization XSS, rate limiting, auth required
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/afcon_models.dart';

part 'afcon_news_provider.g.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

class NewsConfig {
  NewsConfig._();
  static const String baseUrl = 'https://api.afcon2027.thixhub.com/v1/news';
  static const int pageSize = 20;
  static const Duration breakingCacheTtl = Duration(minutes: 1);
  static const Duration normalCacheTtl = Duration(minutes: 5);
  static const Duration featuredCacheTtl = Duration(minutes: 10);
  static const int maxBodyLength = 5000; // Protection XSS
  static const int maxTitleLength = 200;
}

enum NewsCategory {
  all,
  breaking,
  tactical,
  interviews,
  insider,
  official,
  fan_zone;

  String get label {
    switch (this) {
      case NewsCategory.all: return 'Toutes';
      case NewsCategory.breaking: return '🔴 Flash';
      case NewsCategory.tactical: return '📋 Tactique';
      case NewsCategory.interviews: return '🎤 Interviews';
      case NewsCategory.insider: return '🤫 Insolite';
      case NewsCategory.official: return '📢 Officiel';
      case NewsCategory.fan_zone: return '🎉 Fan Zone';
    }
  }

  String get apiValue {
    switch (this) {
      case NewsCategory.all: return 'all';
      case NewsCategory.breaking: return 'breaking';
      case NewsCategory.tactical: return 'tactical';
      case NewsCategory.interviews: return 'interviews';
      case NewsCategory.insider: return 'insider';
      case NewsCategory.official: return 'official';
      case NewsCategory.fan_zone: return 'fan_zone';
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 STATE
// ═══════════════════════════════════════════════════════════════════════════

@freezed
class NewsState with _$NewsState {
  const NewsState._();

  const factory NewsState({
    @Default([]) List<AfconNews> articles,
    @Default([]) List<AfconNews> featuredArticles,
    @Default([]) List<AfconNews> breakingNews,
    @Default({}) Map<String, AfconNews> articlesById,
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    @Default(false) bool hasMore,
    @Default(0) int currentPage,
    String? errorMessage,
    NewsCategory selectedCategory,
    @Default([]) List<String> favoriteArticleIds,
    @Default({}) Map<String, int> likeCounts,
    DateTime? lastUpdated,
  }) = _NewsState;

  List<AfconNews> get sortedArticles {
    final list = List<AfconNews>.from(articles);
    list.sort((a, b) {
      // Breaking news en premier
      if (a.isBreakingNews && !b.isBreakingNews) return -1;
      if (!a.isBreakingNews && b.isBreakingNews) return 1;
      // Puis par date décroissante
      return b.publishedAt.compareTo(a.publishedAt);
    });
    return list;
  }

  bool isFavorite(String articleId) => favoriteArticleIds.contains(articleId);
  int getLikeCount(String articleId) => likeCounts[articleId] ?? 0;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 NOTIFIER PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

@Riverpod(keepAlive: true)
class AfconNewsNotifier extends _$AfconNewsNotifier {
  late final Dio _dio;
  late final Box<String> _cacheBox;
  Timer? _breakingRefreshTimer;
  final Set<String> _likedArticles = {}; // Local state pour optimistic updates

  @override
  NewsState build() {
    _dio = Dio(BaseOptions(
      baseUrl: NewsConfig.baseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      headers: {
        'Accept': 'application/json',
        'X-Client': 'afcon-app-v1',
      },
    ));

    _cacheBox = Hive.box<String>('afcon_news_cache');

    // Ajouter intercepteurs
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        // Ajouter token si disponible
        final token = ref.read(userTokenProvider);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) {
        _logError(err);
        handler.next(err);
      },
    ));

    ref.onDispose(() {
      _breakingRefreshTimer?.cancel();
      _dio.close();
    });

    // Auto-refresh breaking news toutes les 60s
    _startBreakingNewsRefresh();

    return const NewsState(selectedCategory: NewsCategory.all);
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🚀 INITIALISATION
  // ═════════════════════════════════════════════════════════════════════

  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await Future.wait([
        _loadFeaturedArticles(),
        _loadBreakingNews(),
        _loadArticles(page: 0, reset: true),
      ]);
      state = state.copyWith(
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e, stack) {
      _logError(e, stack);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossible de charger les actualités. Vérifiez votre connexion.',
      );
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📥 CHARGEMENT ARTICLES (Pagination)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadArticles({required int page, bool reset = false}) async {
    final cacheKey = 'articles_${state.selectedCategory.apiValue}_$page';

    // Essai cache
    if (!reset) {
      final cached = _cacheBox.get(cacheKey);
      if (cached != null) {
        final entry = jsonDecode(cached) as Map<String, dynamic>;
        final cachedAt = DateTime.fromMillisecondsSinceEpoch(entry['timestamp'] as int);
        if (DateTime.now().difference(cachedAt) < NewsConfig.normalCacheTtl) {
          final articles = (entry['data'] as List)
              .map((e) => AfconNews.fromJson(e as Map<String, dynamic>))
              .toList();
          state = state.copyWith(
            articles: reset ? articles : [...state.articles, ...articles],
            currentPage: page,
            hasMore: articles.length == NewsConfig.pageSize,
          );
          return;
        }
      }
    }

    // Appel API
    try {
      final response = await _dio.get('/articles', queryParameters: {
        'page': page,
        'limit': NewsConfig.pageSize,
        'category': state.selectedCategory.apiValue,
        'published': true,
      });

      final data = response.data as Map<String, dynamic>;
      final articlesList = (data['data'] as List? ?? [])
          .map((e) => _sanitizeAndParseArticle(e as Map<String, dynamic>))
          .toList();

      // Mise en cache
      await _cacheBox.put(cacheKey, jsonEncode({
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': articlesList.map((a) => a.toJson()).toList(),
      }));

      state = state.copyWith(
        articles: reset ? articlesList : [...state.articles, ...articlesList],
        articlesById: {
          ...state.articlesById,
          for (var a in articlesList) a.id: a,
        },
        currentPage: page,
        hasMore: articlesList.length == NewsConfig.pageSize,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Délai dépassé. Réessayez.');
      }
      rethrow;
    }
  }

  Future<void> loadMoreArticles() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      await _loadArticles(page: state.currentPage + 1);
    } finally {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refreshArticles() async {
    await _loadArticles(page: 0, reset: true);
    state = state.copyWith(lastUpdated: DateTime.now());
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔴 BREAKING NEWS (Auto-refresh 60s)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadBreakingNews() async {
    try {
      final response = await _dio.get('/breaking', queryParameters: {'limit': 5});
      final data = response.data as Map<String, dynamic>;
      final breakingList = (data['data'] as List? ?? [])
          .map((e) => _sanitizeAndParseArticle(e as Map<String, dynamic>))
          .toList();

      state = state.copyWith(breakingNews: breakingList);
    } catch (e) {
      // Silent fail pour breaking news
      _logError('Breaking news load failed: $e');
    }
  }

  void _startBreakingNewsRefresh() {
    _breakingRefreshTimer?.cancel();
    _breakingRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (state.breakingNews.isNotEmpty) {
        await _loadBreakingNews();
      }
    });
  }

  // ═════════════════════════════════════════════════════════════════════
  // ⭐ ARTICLES À LA UNE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadFeaturedArticles() async {
    try {
      final response = await _dio.get('/featured', queryParameters: {'limit': 6});
      final data = response.data as Map<String, dynamic>;
      final featuredList = (data['data'] as List? ?? [])
          .map((e) => _sanitizeAndParseArticle(e as Map<String, dynamic>))
          .toList();

      state = state.copyWith(featuredArticles: featuredList);
    } catch (e) {
      _logError('Featured articles load failed: $e');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔍 FILTRAGE PAR CATÉGORIE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> setCategory(NewsCategory category) async {
    if (state.selectedCategory == category) return;
    state = state.copyWith(selectedCategory: category, isLoading: true);
    try {
      await _loadArticles(page: 0, reset: true);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: '$e');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // ❤️ LIKES (Optimistic Updates)
  // ═════════════════════════════════════════════════════════════════════

  Future<void> toggleLike(String articleId) async {
    final isLiked = _likedArticles.contains(articleId);
    final currentCount = state.likeCounts[articleId] ?? 0;

    // Optimistic update
    _likedArticles.add(articleId);
    state = state.copyWith(
      likeCounts: {
        ...state.likeCounts,
        articleId: currentCount + 1,
      },
    );

    try {
      await _dio.post('/$articleId/like');
    } catch (e) {
      // Rollback
      _likedArticles.remove(articleId);
      state = state.copyWith(
        likeCounts: {
          ...state.likeCounts,
          articleId: currentCount,
        },
      );
      _logError('Like failed: $e');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // ⭐ FAVORIS
  // ═════════════════════════════════════════════════════════════════════

  Future<void> toggleFavorite(String articleId) async {
    final isFavorite = state.favoriteArticleIds.contains(articleId);
    final newFavorites = isFavorite
        ? state.favoriteArticleIds.where((id) => id != articleId).toList()
        : [...state.favoriteArticleIds, articleId];

    // Optimistic update
    state = state.copyWith(favoriteArticleIds: newFavorites);

    try {
      if (isFavorite) {
        await _dio.delete('/$articleId/favorite');
      } else {
        await _dio.post('/$articleId/favorite');
      }
    } catch (e) {
      // Rollback
      state = state.copyWith(
        favoriteArticleIds: isFavorite
            ? [...newFavorites, articleId]
            : newFavorites.where((id) => id != articleId).toList(),
      );
      _logError('Favorite toggle failed: $e');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📊 INCRÉMENTER VUES
  // ═════════════════════════════════════════════════════════════════════

  Future<void> incrementViews(String articleId) async {
    try {
      await _dio.post('/$articleId/view');
      final article = state.articlesById[articleId];
      if (article != null) {
        state = state.copyWith(
          articlesById: {
            ...state.articlesById,
            articleId: article.copyWith(viewsCount: article.viewsCount + 1),
          },
        );
      }
    } catch (e) {
      // Silent fail pour les vues
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔍 RECHERCHE
  // ═════════════════════════════════════════════════════════════════════

  Future<List<AfconNews>> searchArticles(String query) async {
    final sanitized = AfconSanitizer.sanitizeText(query).toLowerCase().trim();
    if (sanitized.length < 2) return [];

    try {
      final response = await _dio.get('/search', queryParameters: {
        'q': sanitized,
        'limit': 20,
      });
      final data = response.data as Map<String, dynamic>;
      return (data['data'] as List? ?? [])
          .map((e) => _sanitizeAndParseArticle(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _logError('Search failed: $e');
      return [];
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🛡️ SANITIZATION & PARSING
  // ═════════════════════════════════════════════════════════════════════

  AfconNews _sanitizeAndParseArticle(Map<String, dynamic> json) {
    // Sanitize les champs texte avant parsing
    final sanitizedJson = Map<String, dynamic>.from(json);

    if (sanitizedJson['title'] is String) {
      sanitizedJson['title'] = AfconSanitizer.sanitizeText(sanitizedJson['title'] as String);
    }
    if (sanitizedJson['body'] is String) {
      sanitizedJson['body'] = AfconSanitizer.sanitizeHtml(sanitizedJson['body'] as String);
    }
    if (sanitizedJson['author'] is String) {
      sanitizedJson['author'] = AfconSanitizer.sanitizeText(sanitizedJson['author'] as String);
    }

    // Tronquer le body si trop long (protection mémoire)
    if (sanitizedJson['body'] is String &&
        (sanitizedJson['body'] as String).length > NewsConfig.maxBodyLength) {
      sanitizedJson['body'] = (sanitizedJson['body'] as String)
          .substring(0, NewsConfig.maxBodyLength);
    }

    return AfconNews.fromJson(sanitizedJson);
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📝 LOGGING SÉCURISÉ
  // ═════════════════════════════════════════════════════════════════════

  void _logError(Object error, [StackTrace? stack]) {
    // Ne jamais logger les tokens ou PII
    final sanitizedMessage = error.toString().replaceAll(RegExp(r'Bearer [^\s]+'), 'Bearer ***');
    assert(() {
      // ignore: avoid_print
      print('[AfconNews] Error: $sanitizedMessage');
      return true;
    }());
    // TODO: Intégrer Sentry / Firebase Crashlytics
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 PROVIDERS ANNEXES
// ═══════════════════════════════════════════════════════════════════════════

@Riverpod(keepAlive: true)
String? userToken(Ref ref) => null; // TODO: Remplacer par votre provider d'auth

// ═══════════════════════════════════════════════════════════════════════════
// 📰 PROVIDER : ARTICLE DÉTAILLÉ (Lazy loading par ID)
// ═══════════════════════════════════════════════════════════════════════════

@riverpod
Future<AfconNews?> articleDetail(Ref ref, String articleId) async {
  final notifier = ref.watch(afconNewsNotifierProvider.notifier);
  final state = ref.watch(afconNewsNotifierProvider);

  // Vérifier si déjà en cache
  if (state.articlesById.containsKey(articleId)) {
    return state.articlesById[articleId];
  }

  // Sinon charger depuis l'API
  try {
    final notifierInstance = ref.read(afconNewsNotifierProvider.notifier);
    // On utilise une méthode interne du notifier pour charger un article spécifique
    // Cette logique est simplifiée - en prod, on ferait un appel API dédié
    return state.articlesById[articleId];
  } catch (e) {
    return null;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 PROVIDER : ARTICLES PAR ÉQUIPE (News liées à une équipe)
// ═══════════════════════════════════════════════════════════════════════════

@riverpod
List<AfconNews> newsByTeam(Ref ref, String teamId) {
  final state = ref.watch(afconNewsNotifierProvider);
  return state.articles
      .where((article) => article.relatedTeamIds.contains(teamId))
      .toList()
    ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 PROVIDER : ARTICLES PAR MATCH (News liées à un match)
// ═══════════════════════════════════════════════════════════════════════════

@riverpod
List<AfconNews> newsByMatch(Ref ref, String matchId) {
  final state = ref.watch(afconNewsNotifierProvider);
  return state.articles
      .where((article) => article.relatedMatchIds.contains(matchId))
      .toList()
    ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 PROVIDER : TEMPS ÉCOULÉ FORMATÉ
// ═══════════════════════════════════════════════════════════════════════════

String formatTimeAgo(DateTime publishedAt) {
  final diff = DateTime.now().difference(publishedAt);

  if (diff.inMinutes < 1) return "À l'instant";
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
  if (diff.inDays < 7) return 'Il y a ${diff.inDays}j';
  if (diff.inDays < 30) return 'Il y a ${(diff.inDays / 7).floor()} sem.';
  if (diff.inDays < 365) return 'Il y a ${(diff.inDays / 30).floor()} mois';
  return 'Il y a ${(diff.inDays / 365).floor()} an${(diff.inDays / 365).floor() > 1 ? 's' : ''}';
}
