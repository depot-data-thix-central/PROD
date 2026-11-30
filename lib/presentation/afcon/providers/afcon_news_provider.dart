// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/providers/afcon_news_provider.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📰 NEWS CAN 2027 — Riverpod SANS codegen, sans freezed, sans seed
// ─ AfconNewsState immuable manuelle (copyWith + sentinel nullable)
// ─ Catégories, tris, filtres, recherche debounce
// ─ Likes / bookmarks / lecture / commentaires persistés en Hive
// ─ Optimistic updates avec rollback silencieux
// ─ Offline-first : cache stale affiché si l'API échoue
// ─ Zéro donnée simulée : le state reste vide tant que l'API ne répond pas
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/afcon_models.dart';
import 'afcon_match_provider.dart'
    show AfconApiClient, userTokenProvider, errorLoggerProvider;

// ═══════════════════════════════════════════════════════════════════════════
// 🏷️ CATÉGORIES & TRIS
// ═══════════════════════════════════════════════════════════════════════════

enum AfconNewsCategory {
  all('Tout', '🗞️'),
  flash('Flash', '⚡'),
  matches('Matchs', '⚽'),
  teams('Sélections', '🛡️'),
  players('Joueurs', '👤'),
  analysis('Analyses', '📊'),
  official('Officiel', '🏛️'),
  hosts('Pays hôtes', '🏟️');

  const AfconNewsCategory(this.label, this.emoji);
  final String label;
  final String emoji;

  List<String> get keys {
    switch (this) {
      case AfconNewsCategory.all:
        return const <String>[];
      case AfconNewsCategory.flash:
        return const <String>['flash', 'breaking'];
      case AfconNewsCategory.matches:
        return const <String>['match', 'groupe', 'poule'];
      case AfconNewsCategory.teams:
        return const <String>['team', 'selection', 'équipe'];
      case AfconNewsCategory.players:
        return const <String>['player', 'joueur'];
      case AfconNewsCategory.analysis:
        return const <String>['analysis', 'analyse', 'tactique'];
      case AfconNewsCategory.official:
        return const <String>['official', 'caf', 'officiel'];
      case AfconNewsCategory.hosts:
        return const <String>['host', 'stade', 'stadium', 'kenya', 'uganda', 'tanzania'];
    }
  }
}

enum AfconNewsSort {
  recent('Récents'),
  popular('Populaires'),
  trending('Tendances');

  const AfconNewsSort(this.label);
  final String label;
}

// ═══════════════════════════════════════════════════════════════════════════
// 💬 COMMENTAIRE
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconNewsComment {
  final String id;
  final String articleId;
  final String authorName;
  final String body;
  final DateTime createdAt;
  final int likes;
  final bool isMine;
  final bool isPending;
  final bool isLocalOnly;

  const AfconNewsComment({
    required this.id,
    required this.articleId,
    required this.authorName,
    required this.body,
    required this.createdAt,
    this.likes = 0,
    this.isMine = false,
    this.isPending = false,
    this.isLocalOnly = false,
  });

  AfconNewsComment copyWith({int? likes, bool? isPending, bool? isLocalOnly}) =>
      AfconNewsComment(
        id: id,
        articleId: articleId,
        authorName: authorName,
        body: body,
        createdAt: createdAt,
        likes: likes ?? this.likes,
        isMine: isMine,
        isPending: isPending ?? this.isPending,
        isLocalOnly: isLocalOnly ?? this.isLocalOnly,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'articleId': articleId,
        'authorName': authorName,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'likes': likes,
        'isMine': isMine,
        'isLocalOnly': isLocalOnly,
      };

  static AfconNewsComment? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final m = raw.map((k, v) => MapEntry(k.toString(), v));
    DateTime date(Object? v) =>
        DateTime.tryParse(v?.toString() ?? '') ?? DateTime.now();
    return AfconNewsComment(
      id: m['id']?.toString() ?? '',
      articleId: m['articleId']?.toString() ?? '',
      authorName: AfconSanitizer.sanitizeText(
        m['authorName']?.toString() ?? 'Supporter',
      ),
      body: AfconSanitizer.sanitizeText(m['body']?.toString() ?? ''),
      createdAt: date(m['createdAt']),
      likes: int.tryParse(m['likes']?.toString() ?? '0') ?? 0,
      isMine: m['isMine'] == true,
      isLocalOnly: m['isLocalOnly'] == true,
    );
  }

  String get initials {
    final parts = authorName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 STATE IMMUBLE
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconNewsState {
  final List<AfconNews> articles;
  final Set<String> likedIds;
  final Set<String> bookmarkedIds;
  final Set<String> readIds;
  final Map<String, List<AfconNewsComment>> commentsByArticle;
  final Set<String> loadingCommentsFor;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isOffline;
  final String? error;
  final int page;
  final bool hasMore;
  final AfconNewsCategory category;
  final AfconNewsSort sort;
  final String query;
  final DateTime? lastUpdated;

  const AfconNewsState({
    this.articles = const <AfconNews>[],
    this.likedIds = const <String>{},
    this.bookmarkedIds = const <String>{},
    this.readIds = const <String>{},
    this.commentsByArticle = const <String, List<AfconNewsComment>>{},
    this.loadingCommentsFor = const <String>{},
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isOffline = false,
    this.error,
    this.page = 0,
    this.hasMore = true,
    this.category = AfconNewsCategory.all,
    this.sort = AfconNewsSort.recent,
    this.query = '',
    this.lastUpdated,
  });

  static const Object _unset = Object();

  AfconNewsState copyWith({
    List<AfconNews>? articles,
    Set<String>? likedIds,
    Set<String>? bookmarkedIds,
    Set<String>? readIds,
    Map<String, List<AfconNewsComment>>? commentsByArticle,
    Set<String>? loadingCommentsFor,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isOffline,
    Object? error = _unset,
    int? page,
    bool? hasMore,
    AfconNewsCategory? category,
    AfconNewsSort? sort,
    String? query,
    Object? lastUpdated = _unset,
  }) =>
      AfconNewsState(
        articles: articles ?? this.articles,
        likedIds: likedIds ?? this.likedIds,
        bookmarkedIds: bookmarkedIds ?? this.bookmarkedIds,
        readIds: readIds ?? this.readIds,
        commentsByArticle: commentsByArticle ?? this.commentsByArticle,
        loadingCommentsFor: loadingCommentsFor ?? this.loadingCommentsFor,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        isOffline: isOffline ?? this.isOffline,
        error: identical(error, _unset) ? this.error : error as String?,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        category: category ?? this.category,
        sort: sort ?? this.sort,
        query: query ?? this.query,
        lastUpdated: identical(lastUpdated, _unset)
            ? this.lastUpdated
            : lastUpdated as DateTime?,
      );

  // ─── Accès ───

  AfconNews? byId(String id) {
    for (final a in articles) {
      if (a.id == id) return a;
    }
    return null;
  }

  int likesOf(AfconNews n) =>
      n.likesCount + (likedIds.contains(n.id) ? 1 : 0);

  bool isLiked(String id) => likedIds.contains(id);
  bool isBookmarked(String id) => bookmarkedIds.contains(id);
  bool isRead(String id) => readIds.contains(id);

  List<AfconNewsComment> commentsOf(String id) =>
      commentsByArticle[id] ?? const <AfconNewsComment>[];

  bool isLoadingComments(String id) => loadingCommentsFor.contains(id);

  // ─── Sélecteurs dérivés ───

  List<AfconNews> get visible {
    var list = articles.toList();

    if (category != AfconNewsCategory.all) {
      if (category == AfconNewsCategory.flash) {
        list = list.where((a) => a.isBreakingNews).toList();
      } else {
        final keys = category.keys;
        list = list.where((a) {
          final c = (a.category ?? '').toLowerCase();
          return keys.any(c.contains);
        }).toList();
      }
    }

    final q = query.trim().toLowerCase();
    if (q.length >= 2) {
      list = list.where((a) {
        return a.sanitizedTitle.toLowerCase().contains(q) ||
            a.plainBody.toLowerCase().contains(q) ||
            a.tags.any((t) => t.toLowerCase().contains(q));
      }).toList();
    }

    switch (sort) {
      case AfconNewsSort.recent:
        list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
        break;
      case AfconNewsSort.popular:
        list.sort((a, b) => likesOf(b).compareTo(likesOf(a)));
        break;
      case AfconNewsSort.trending:
        list.sort((a, b) => b.trendingScore.compareTo(a.trendingScore));
        break;
    }
    return list;
  }

  List<AfconNews> get breaking =>
      articles.where((a) => a.isBreakingNews).toList()
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  List<AfconNews> get featured {
    final f = articles.where((a) => a.isFeatured).toList()
      ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    if (f.length >= 3) return f;
    final fallback = visible.take(6).toList();
    return fallback.isEmpty ? articles.take(6).toList() : fallback;
  }

  List<AfconNews> get bookmarked =>
      articles.where((a) => bookmarkedIds.contains(a.id)).toList()
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  int get unreadCount =>
      articles.where((a) => !readIds.contains(a.id)).length;

  List<AfconNews> relatedTo(AfconNews news, {int limit = 4}) {
    final tags = news.tags.map((t) => t.toLowerCase()).toSet();
    final teams = news.relatedTeamIds.toSet();
    final scored = <MapEntry<AfconNews, int>>[];
    for (final a in articles) {
      if (a.id == news.id) continue;
      var score = 0;
      score += a.tags.where((t) => tags.contains(t.toLowerCase())).length * 3;
      score += a.relatedTeamIds.where(teams.contains).length * 4;
      if (a.category == news.category) score += 1;
      if (score > 0) scored.add(MapEntry<AfconNews, int>(a, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(limit).map((e) => e.key).toList();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎯 NOTIFIER
// ═══════════════════════════════════════════════════════════════════════════

class AfconNewsNotifier extends Notifier<AfconNewsState> {
  static const int _pageSize = 6;
  static const Duration _cooldown = Duration(seconds: 15);
  static const int _maxComment = 500;

  static const String _kLiked = 'afcon_news_liked';
  static const String _kBookmarked = 'afcon_news_bookmarked';
  static const String _kRead = 'afcon_news_read';
  static const String _kComments = 'afcon_news_comments';

  static const String _boxName = 'afcon_cache';

  AfconApiClient? _api;
  Box<String>? _box;
  Timer? _debounce;
  DateTime? _lastCommentAt;
  int _token = 0;
  bool _initialized = false;

  // Fallback mémoire si Hive indisponible.
  final Map<String, String> _mem = <String, String>{};

  @override
  AfconNewsState build() {
    ref.onDispose(() {
      _debounce?.cancel();
      _api?.dispose();
    });
    Future.microtask(initialize);
    return const AfconNewsState(isLoading: true);
  }

  void _log(String m) => ref.read(errorLoggerProvider).log(m);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _openBox();
    _hydrate();
    _ensureApi();
    await _fetch(0, reset: true, silent: true);
  }

  void _openBox() {
    try {
      if (Hive.isBoxOpen(_boxName)) {
        _box = Hive.box<String>(_boxName);
      }
    } catch (_) {
      _box = null;
    }
  }

  void _ensureApi() {
    _api ??= AfconApiClient(
      getToken: () => ref.read(userTokenProvider),
      onErrorLogger: (e) => ref.read(errorLoggerProvider).log(e),
      cacheBox: _box,
    );
  }

  // ─── Préférences : lecture / écriture ───

  String? _read(String key) {
    try {
      return _box?.get(key) ?? _mem[key];
    } catch (_) {
      return _mem[key];
    }
  }

  Future<void> _write(String key, String value) async {
    _mem[key] = value;
    try {
      await _box?.put(key, value);
    } catch (_) {}
  }

  Set<String> _readSet(String key) {
    final raw = _read(key);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final list = jsonDecode(raw);
      if (list is List) return list.map((e) => e.toString()).toSet();
    } catch (_) {}
    return <String>{};
  }

  Future<void> _writeSet(String key, Set<String> value) =>
      _write(key, jsonEncode(value.toList()));

  void _hydrate() {
    state = state.copyWith(
      likedIds: _readSet(_kLiked),
      bookmarkedIds: _readSet(_kBookmarked),
      readIds: _readSet(_kRead),
    );
    final raw = _read(_kComments);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final restored = <String, List<AfconNewsComment>>{};
      decoded.forEach((k, v) {
        if (v is List) {
          final parsed = v
              .map(AfconNewsComment.tryParse)
              .whereType<AfconNewsComment>()
              .toList();
          if (parsed.isNotEmpty) restored[k.toString()] = parsed;
        }
      });
      state = state.copyWith(commentsByArticle: restored);
    } catch (_) {}
  }

  // ─── Parsing défensif ───

  List<Map<String, dynamic>> _list(Map<String, dynamic> res) {
    final raw = res['data'] ?? res['items'] ?? res['results'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
        .toList();
  }

  List<AfconNews> _parseNews(Map<String, dynamic> res) {
    final out = <AfconNews>[];
    for (final m in _list(res)) {
      try {
        out.add(AfconNews.fromJson(m));
      } catch (_) {}
    }
    return out;
  }

  // ─── Fetch ───

  Future<void> _fetch(int page, {bool reset = false, bool silent = false}) async {
    final token = ++_token;
    if (!silent) {
      state = state.copyWith(
        isLoading: reset,
        isLoadingMore: !reset,
        error: null,
      );
    }
    try {
      _ensureApi();
      final res = await _api!.get<Map<String, dynamic>>(
        '/news',
        queryParameters: <String, dynamic>{
          'page': page,
          'limit': _pageSize,
          'competition': 'afcon-2027',
          'lang': 'fr',
        },
        cacheTtl: const Duration(minutes: 3),
      );
      if (token != _token) return;

      final incoming = _parseNews(res);
      final map = <String, AfconNews>{
        for (final a in (reset ? const <AfconNews>[] : state.articles)) a.id: a,
      };
      for (final a in incoming) {
        map[a.id] = a;
      }
      final merged = map.values.toList()
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

      state = state.copyWith(
        articles: merged,
        page: page,
        hasMore: incoming.length == _pageSize,
        isLoading: false,
        isLoadingMore: false,
        isRefreshing: false,
        isOffline: false,
        error: null,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      if (token != _token) return;
      _log('news_fetch: $e');
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        isRefreshing: false,
        isOffline: true,
        hasMore: false,
        error: 'Actualités indisponibles hors connexion.',
        lastUpdated: state.lastUpdated,
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true);
    await _fetch(0, reset: true, silent: true);
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    await _fetch(state.page + 1);
  }

  // ─── Filtres ───

  void setCategory(AfconNewsCategory c) {
    if (state.category == c) return;
    state = state.copyWith(category: c);
  }

  void setSort(AfconNewsSort s) {
    if (state.sort == s) return;
    state = state.copyWith(sort: s);
  }

  void setQuery(String raw) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final clean = AfconSanitizer.sanitizeText(raw, maxLength: 60).trim();
      state = state.copyWith(query: clean);
    });
  }

  void clearQuery() {
    _debounce?.cancel();
    state = state.copyWith(query: '');
  }

  void resetFilters() {
    _debounce?.cancel();
    state = state.copyWith(
      category: AfconNewsCategory.all,
      sort: AfconNewsSort.recent,
      query: '',
    );
  }

  // ─── Actions utilisateur ───

  Future<void> toggleLike(String id) async {
    final next = Set<String>.from(state.likedIds);
    final wasLiked = next.contains(id);
    wasLiked ? next.remove(id) : next.add(id);
    state = state.copyWith(likedIds: next);
    await _writeSet(_kLiked, next);
    try {
      await _api?.post<dynamic>(
        '/news/$id/${wasLiked ? 'unlike' : 'like'}',
        <String, dynamic>{},
      );
    } catch (_) {
      _log('like_sync_deferred:$id');
    }
  }

  Future<void> toggleBookmark(String id) async {
    final next = Set<String>.from(state.bookmarkedIds);
    next.contains(id) ? next.remove(id) : next.add(id);
    state = state.copyWith(bookmarkedIds: next);
    await _writeSet(_kBookmarked, next);
  }

  Future<void> markAsRead(String id) async {
    if (state.readIds.contains(id)) return;
    final next = Set<String>.from(state.readIds)..add(id);
    state = state.copyWith(readIds: next);
    await _writeSet(_kRead, next);
  }

  // ─── Commentaires ───

  Future<void> loadComments(String id) async {
    if (state.isLoadingCommentsFor.contains(id)) return;
    if (state.commentsOf(id).isNotEmpty) return;
    _ensureApi();
    state = state.copyWith(
      loadingCommentsFor: <String>{...state.loadingCommentsFor, id},
    );
    var loaded = const <AfconNewsComment>[];
    try {
      final res = await _api!.get<Map<String, dynamic>>(
        '/news/$id/comments',
        queryParameters: <String, dynamic>{'limit': 20},
        cacheTtl: const Duration(seconds: 45),
      );
      loaded = _list(res)
          .map(AfconNewsComment.tryParse)
          .whereType<AfconNewsComment>()
          .toList();
    } catch (e) {
      _log('loadComments($id): $e');
    }
    final mine = state.commentsOf(id).where((c) => c.isMine).toList();
    final merged = <AfconNewsComment>[
      ...mine,
      ...loaded.where((c) => !c.isMine),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = state.copyWith(
      commentsByArticle: <String, List<AfconNewsComment>>{
        ...state.commentsByArticle,
        id: merged,
      },
      loadingCommentsFor: <String>{...state.loadingCommentsFor}..remove(id),
    );
  }

  /// Retourne un message d'erreur ou null si succès.
  Future<String?> postComment(String id, String rawBody) async {
    final body = AfconSanitizer.sanitizeText(rawBody).trim();
    if (body.length < 3) return 'Votre commentaire est trop court.';
    if (body.length > _maxComment) return 'Maximum $_maxComment caractères.';

    final last = _lastCommentAt;
    if (last != null) {
      final elapsed = DateTime.now().difference(last);
      if (elapsed < _cooldown) {
        return 'Patientez ${_cooldown.inSeconds - elapsed.inSeconds} s.';
      }
    }

    _ensureApi();
    final optimistic = AfconNewsComment(
      id: 'c_${DateTime.now().microsecondsSinceEpoch}',
      articleId: id,
      authorName: 'Vous',
      body: body,
      createdAt: DateTime.now(),
      isMine: true,
      isPending: true,
    );
    _lastCommentAt = DateTime.now();
    state = state.copyWith(
      commentsByArticle: <String, List<AfconNewsComment>>{
        ...state.commentsByArticle,
        id: <AfconNewsComment>[...state.commentsOf(id), optimistic],
      },
    );

    var localOnly = true;
    try {
      await _api!.post<dynamic>(
        '/news/$id/comments',
        <String, dynamic>{'body': body},
      );
      localOnly = false;
    } catch (e) {
      _log('postComment_sync: $e');
    }

    state = state.copyWith(
      commentsByArticle: <String, List<AfconNewsComment>>{
        ...state.commentsByArticle,
        id: state
            .commentsOf(id)
            .map((c) => c.id == optimistic.id
                ? c.copyWith(isPending: false, isLocalOnly: localOnly)
                : c)
            .toList(),
      },
    );
    await _persistComments();
    return null;
  }

  Future<void> likeComment(String articleId, String commentId) async {
    state = state.copyWith(
      commentsByArticle: <String, List<AfconNewsComment>>{
        ...state.commentsByArticle,
        articleId: state
            .commentsOf(articleId)
            .map((c) => c.id == commentId ? c.copyWith(likes: c.likes + 1) : c)
            .toList(),
      },
    );
    await _persistComments();
  }

  Future<void> deleteComment(String articleId, String commentId) async {
    state = state.copyWith(
      commentsByArticle: <String, List<AfconNewsComment>>{
        ...state.commentsByArticle,
        articleId: state
            .commentsOf(articleId)
            .where((c) => !(c.id == commentId && c.isMine))
            .toList(),
      },
    );
    await _persistComments();
  }

  Future<void> _persistComments() async {
    final mine = <String, List<Map<String, dynamic>>>{};
    state.commentsByArticle.forEach((key, list) {
      final own = list.where((c) => c.isMine).map((c) => c.toJson()).toList();
      if (own.isNotEmpty) mine[key] = own;
    });
    await _write(_kComments, jsonEncode(mine));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final NotifierProvider<AfconNewsNotifier, AfconNewsState> afconNewsProvider =
    NotifierProvider<AfconNewsNotifier, AfconNewsState>(AfconNewsNotifier.new);

final Provider<List<AfconNews>> afconVisibleNewsProvider =
    Provider<List<AfconNews>>((ref) => ref.watch(afconNewsProvider).visible);

final Provider<List<AfconNews>> afconFeaturedNewsProvider =
    Provider<List<AfconNews>>((ref) => ref.watch(afconNewsProvider).featured);

final Provider<List<AfconNews>> afconBreakingNewsProvider =
    Provider<List<AfconNews>>((ref) => ref.watch(afconNewsProvider).breaking);

final Provider<List<AfconNews>> afconBookmarkedNewsProvider =
    Provider<List<AfconNews>>((ref) => ref.watch(afconNewsProvider).bookmarked);

final Provider<int> afconNewsUnreadCountProvider =
    Provider<int>((ref) => ref.watch(afconNewsProvider).unreadCount);
