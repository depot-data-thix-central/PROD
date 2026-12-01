// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/fanzone_provider.dart
// 🎉 PROVIDER FAN ZONE — ZÉRO MOCK · GATING ADMIN STRICT
// ─ Auth : rôle lu dans user_metadata PUIS dans profiles (role / account_type)
// ─ USER  : post (fil global ou espace) · like · commentaire · votes · inscription ·
//           participation · rejoindre un espace · story
// ─ ADMIN : sondage · pronostic · événement · défi · espace (pays / communauté) ·
//           « À ne pas manquer »
// ─ Les erreurs Supabase sont EXPLIQUÉES (table absente / RLS / session)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/fanzone_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🔐 AUTH
// ═══════════════════════════════════════════════════════════════════════════

class AfconAuth {
  const AfconAuth({this.uid, this.role = 'user', this.displayName = 'Supporter', this.avatarUrl, this.verified = false, this.countryIso});

  final String? uid;
  final String role;
  final String displayName;
  final String? avatarUrl;
  final bool verified;
  final String? countryIso;

  bool get isAdmin => role == 'admin' || role == 'supervisor';
  bool get isSignedIn => uid != null && uid!.isNotEmpty;

  FanUser toFanUser({int points = 0}) => FanUser(id: uid ?? 'anon', name: displayName, avatarUrl: avatarUrl, verified: verified, countryIso: countryIso, points: points, role: role);

  AfconAuth withRole(String r) => AfconAuth(uid: uid, role: r, displayName: displayName, avatarUrl: avatarUrl, verified: verified, countryIso: countryIso);

  static AfconAuth fromUser(User? u) {
    if (u == null) return const AfconAuth();
    final meta = u.userMetadata ?? const <String, dynamic>{};
    return AfconAuth(
      uid: u.id,
      role: '${meta['role'] ?? 'user'}',
      displayName: '${meta['full_name'] ?? meta['name'] ?? u.email?.split('@').first ?? 'Supporter'}',
      avatarUrl: meta['avatar_url'] as String?,
      verified: meta['verified'] == true || meta['verified'] == 'true',
      countryIso: meta['country_iso'] as String?,
    );
  }
}

class AfconAuthNotifier extends StateNotifier<AfconAuth> {
  AfconAuthNotifier() : super(const AfconAuth()) {
    _bootstrap();
  }

  StreamSubscription<dynamic>? _sub;

  void _bootstrap() {
    try {
      final client = Supabase.instance.client;
      state = AfconAuth.fromUser(client.auth.currentUser);
      unawaited(_loadRole());
      _sub = client.auth.onAuthStateChange.listen((_) {
        state = AfconAuth.fromUser(client.auth.currentUser);
        unawaited(_loadRole());
      }, onError: (e) => dev.log('auth stream: $e', name: 'afcon.auth'));
    } catch (e) {
      dev.log('auth bootstrap: $e', name: 'afcon.auth');
    }
  }

  /// Rôle réel = table profiles (comme le reste de THIX), pas seulement les métadonnées.
  Future<void> _loadRole() async {
    final uid = state.uid;
    if (uid == null) return;
    try {
      final row = await Supabase.instance.client.from('profiles').select('role, account_type').eq('id', uid).maybeSingle();
      if (row == null || !mounted) return;
      final r = '${row['role'] ?? row['account_type'] ?? ''}'.toLowerCase().trim();
      if ((r == 'admin' || r == 'supervisor') && state.uid == uid && state.role != r) state = state.withRole(r);
    } catch (e) {
      dev.log('profile role: $e', name: 'afcon.auth');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final afconAuthProvider = StateNotifierProvider<AfconAuthNotifier, AfconAuth>((ref) => AfconAuthNotifier());

final isAdminProvider = Provider<bool>((ref) => ref.watch(afconAuthProvider).isAdmin);

// ═══════════════════════════════════════════════════════════════════════════
// 🎉 FAN ZONE — NOTIFIER
// ═══════════════════════════════════════════════════════════════════════════

class FanZoneNotifier extends StateNotifier<FanZoneState> {
  FanZoneNotifier(this._auth) : super(const FanZoneState());

  final AfconAuthNotifier _auth;
  static const String _boxName = 'afcon_fanzone';
  bool _loaded = false;

  AfconAuth get _me => _auth.state;
  bool get _isAdmin => _me.isAdmin;

  void syncIdentity() {
    if (!mounted) return;
    state = state.copyWith(myUserId: _me.uid, clearUser: _me.uid == null, myRole: _me.role);
  }

  void clearError() {
    if (!mounted) return;
    state = state.copyWith(clearError: true);
  }

  /// Traduit une erreur Supabase en message actionnable.
  String _explain(Object e, String fallback) {
    final s = e.toString().toLowerCase();
    if (s.contains('42p01') || s.contains('does not exist') || s.contains('schema cache') || s.contains('could not find the')) return 'Table ou colonne Fan Zone absente : exécutez fan_zone_setup.sql dans Supabase.';
    if (s.contains('42501') || s.contains('row-level security') || s.contains('permission denied')) return 'Droits refusés (RLS) : vérifiez que vous êtes connecté et que les policies fan_* sont créées.';
    if (s.contains('jwt') || s.contains('not authenticated') || s.contains('401')) return 'Session expirée : reconnectez-vous.';
    if (s.contains('bucket') || s.contains('storage')) return 'Stockage fanzone_media indisponible : exécutez fan_zone_setup.sql.';
    final short = e.toString().replaceAll('\n', ' ');
    return '$fallback (${short.length > 110 ? short.substring(0, 110) : short})';
  }

  SupabaseClient? _client() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box<String>(_boxName);
    return Hive.openBox<String>(_boxName);
  }

  // ───────────────────────── CHARGEMENT ─────────────────────────

  Future<void> ensureLoaded() async {
    if (_loaded || state.isLoading) return;
    _loaded = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true, myUserId: _me.uid, clearUser: _me.uid == null, myRole: _me.role);
    final client = _client();
    if (client == null) {
      state = state.copyWith(isLoading: false, errorMessage: 'Backend Supabase non configuré.');
      return;
    }
    final box = await _box();
    final failed = <String>[];

    Future<List<T>> load<T>(String table, Future<List<T>> Function() f) async {
      try {
        return await f();
      } catch (e) {
        dev.log('$table: $e', name: 'afcon.fanzone');
        failed.add(table);
        return <T>[];
      }
    }

    final posts = await load<FanPost>('fan_posts', () async {
      final rows = await client.from('fan_posts').select('*').eq('is_visible', true).eq('is_moderated', false).or('zone_iso.is.null').order('created_at', ascending: false).limit(40);
      return rows.map(FanPost.tryFromJson).whereType<FanPost>().map((p) => p.copyWith(likedByMe: box.get('l:post:${p.id}') == '1')).toList();
    });

    final polls = await load<FanPoll>('fan_polls', () async {
      final rows = await client.from('fan_polls').select('*, options:fan_poll_options(*)').eq('is_active', true).order('created_at', ascending: false);
      return rows.map(FanPoll.tryFromJson).whereType<FanPoll>().map((p) => p.copyWith(votedOptionId: box.get('v:poll:${p.id}'))).toList();
    });

    final predictions = await load<FanPrediction>('fan_predictions', () async {
      final rows = await client.from('fan_predictions').select('*, options:fan_prediction_options(*)').eq('is_active', true).order('ends_at', ascending: true);
      return rows.map(FanPrediction.tryFromJson).whereType<FanPrediction>().map((p) => p.copyWith(votedOptionId: box.get('v:pred:${p.id}'))).toList();
    });

    final events = await load<FanEvent>('fan_events', () async {
      final rows = await client.from('fan_events').select('*').eq('is_active', true).order('starts_at', ascending: true);
      return rows.map(FanEvent.tryFromJson).whereType<FanEvent>().map((e) => e.copyWith(registeredByMe: box.get('r:evt:${e.id}') == '1')).toList();
    });

    final challenges = await load<FanChallenge>('fan_challenges', () async {
      final rows = await client.from('fan_challenges').select('*').eq('status', 'active').order('ends_at', ascending: true);
      return rows.map(FanChallenge.tryFromJson).whereType<FanChallenge>().map((c) => c.copyWith(participatedByMe: box.get('p:chal:${c.id}') == '1')).toList();
    });

    final joined = <String>{};
    final uid = _me.uid;
    if (uid != null) {
      await load<String>('fan_zone_members', () async {
        final rows = await client.from('fan_zone_members').select('zone_iso').eq('user_id', uid);
        joined.addAll(rows.map((r) => '${r['zone_iso']}'.toLowerCase()));
        return <String>[];
      });
    }
    final zones = await load<FanZoneCountry>('fan_zones', () async {
      final rows = await client.from('fan_zones').select('*');
      return rows.map(FanZoneCountry.tryFromJson).whereType<FanZoneCountry>().map((z) => z.copyWith(joinedByMe: joined.contains(z.iso))).toList();
    });

    final leaderboard = await load<FanLeaderboardEntry>('fan_leaderboard', () async {
      final rows = await client.from('fan_leaderboard').select('*').order('points', ascending: false).limit(10);
      return rows.map(FanLeaderboardEntry.tryFromJson).whereType<FanLeaderboardEntry>().toList();
    });

    final stories = await load<FanStory>('fan_stories', () async {
      final rows = await client.from('fan_stories').select('*').gt('expires_at', DateTime.now().toUtc().toIso8601String()).order('created_at', ascending: false).limit(16);
      return rows.map(FanStory.tryFromJson).whereType<FanStory>().map((s) => s.copyWith(seen: box.get('s:story:${s.id}') == '1')).toList();
    });

    final highlights = await load<FanHighlight>('fan_highlights', () async {
      final rows = await client.from('fan_highlights').select('*').eq('is_active', true).order('sort_order', ascending: true).order('created_at', ascending: false).limit(12);
      return rows.map(FanHighlight.tryFromJson).whereType<FanHighlight>().toList();
    });

    state = state.copyWith(
      posts: posts, polls: polls, predictions: predictions, events: events, challenges: challenges, fanZones: zones, leaderboard: leaderboard, stories: stories, highlights: highlights,
      myUserId: _me.uid, clearUser: _me.uid == null, myRole: _me.role, isLoading: false, lastUpdated: DateTime.now(),
      errorMessage: failed.isEmpty ? null : 'Tables indisponibles (${failed.join(', ')}) : exécutez fan_zone_setup.sql dans Supabase et vérifiez votre connexion.',
      clearError: failed.isEmpty,
    );
  }

  // ───────────────────────── POSTS ─────────────────────────

  void _patchPost(String id, FanPost Function(FanPost) f) {
    state = state.copyWith(
      posts: [for (final p in state.posts) p.id == id ? f(p) : p],
      zonePosts: {for (final e in state.zonePosts.entries) e.key: [for (final p in e.value) p.id == id ? f(p) : p]},
    );
  }

  FanPost? _findPost(String id) {
    for (final p in state.posts) {
      if (p.id == id) return p;
    }
    for (final list in state.zonePosts.values) {
      for (final p in list) {
        if (p.id == id) return p;
      }
    }
    return null;
  }

  Future<void> loadZonePosts(String iso) async {
    final client = _client();
    final key = iso.toLowerCase();
    if (client == null) return;
    try {
      final box = await _box();
      final rows = await client.from('fan_posts').select('*').eq('zone_iso', key).eq('is_visible', true).eq('is_moderated', false).order('created_at', ascending: false).limit(40);
      final list = rows.map(FanPost.tryFromJson).whereType<FanPost>().map((p) => p.copyWith(likedByMe: box.get('l:post:${p.id}') == '1')).toList();
      state = state.copyWith(zonePosts: {...state.zonePosts, key: list});
    } catch (e) {
      dev.log('zone posts: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Chargement impossible'));
    }
  }

  Future<FanPost?> createPost(FanPostDraft draft) async {
    if (!draft.isValid) {
      state = state.copyWith(errorMessage: 'Message vide ou trop long.');
      return null;
    }
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour publier.');
      return null;
    }
    final me = _me.toFanUser();
    final now = DateTime.now();
    final tempId = 'tmp_${now.microsecondsSinceEpoch}';
    final zone = draft.zoneIso?.toLowerCase();
    final optimistic = draft.toPost(id: tempId, author: me, now: now);
    final isZone = zone != null && zone.isNotEmpty;

    void put(FanPost p) {
      if (isZone) {
        state = state.copyWith(zonePosts: {...state.zonePosts, zone: [p, ...state.zonePostsFor(zone)]});
      } else {
        state = state.copyWith(posts: [p, ...state.posts]);
      }
    }

    void swap(String id, FanPost? next) {
      if (isZone) {
        state = state.copyWith(zonePosts: {...state.zonePosts, zone: [for (final p in state.zonePostsFor(zone)) if (p.id != id) p else if (next != null) next]});
      } else {
        state = state.copyWith(posts: [for (final p in state.posts) if (p.id != id) p else if (next != null) next]);
      }
    }

    put(optimistic);
    state = state.copyWith(isPosting: true, clearError: true);

    final client = _client();
    if (client == null) {
      state = state.copyWith(isPosting: false, errorMessage: 'Backend indisponible, post non synchronisé.');
      return optimistic;
    }
    try {
      final inserted = await client.from('fan_posts').insert({
        ...optimistic.toInsertJson(),
        'author_id': me.id,
        'author_name': me.name,
        'author_avatar_url': me.avatarUrl,
        'author_verified': me.verified,
        'author_country_iso': me.countryIso,
        'is_official': draft.isOfficial && _isAdmin,
        'zone_iso': isZone ? zone : null,
        'is_visible': true,
        'is_moderated': false,
      }).select('*').single();
      final real = FanPost.tryFromJson(inserted) ?? optimistic;
      swap(tempId, real);
      state = state.copyWith(isPosting: false);
      return real;
    } catch (e) {
      dev.log('create post: $e', name: 'afcon.fanzone');
      swap(tempId, null);
      state = state.copyWith(isPosting: false, errorMessage: _explain(e, 'Publication impossible'));
      return null;
    }
  }

  Future<void> toggleLikePost(String postId) async {
    final post = _findPost(postId);
    if (post == null) return;
    final liking = !post.likedByMe;
    final box = await _box();
    _patchPost(postId, (p) => p.copyWith(likes: (p.likes + (liking ? 1 : -1)).clamp(0, 999999).toInt(), likedByMe: liking));
    if (liking) {
      await box.put('l:post:$postId', '1');
    } else {
      await box.delete('l:post:$postId');
    }
    final client = _client();
    final uid = _me.uid;
    if (client == null || uid == null) return;
    try {
      if (liking) {
        await client.from('fan_post_likes').upsert({'post_id': postId, 'user_id': uid});
      } else {
        await client.from('fan_post_likes').delete().eq('post_id', postId).eq('user_id', uid);
      }
    } catch (e) {
      dev.log('toggle like: $e', name: 'afcon.fanzone');
      _patchPost(postId, (p) => p.copyWith(likes: (p.likes + (liking ? -1 : 1)).clamp(0, 999999).toInt(), likedByMe: !liking));
      if (liking) {
        await box.delete('l:post:$postId');
      } else {
        await box.put('l:post:$postId', '1');
      }
    }
  }

  Future<List<FanComment>> loadComments(String postId) async {
    final client = _client();
    if (client == null) return state.commentsFor(postId);
    try {
      final rows = await client.from('fan_post_comments').select('*').eq('post_id', postId).eq('is_moderated', false).order('created_at', ascending: true).limit(100);
      final box = await _box();
      final list = rows.map(FanComment.tryFromJson).whereType<FanComment>().map((c) => c.copyWith(likedByMe: box.get('l:cmt:${c.id}') == '1')).toList();
      state = state.copyWith(commentsByPost: {...state.commentsByPost, postId: list});
      return list;
    } catch (e) {
      dev.log('load comments: $e', name: 'afcon.fanzone');
      return state.commentsFor(postId);
    }
  }

  Future<FanComment?> addComment({required String postId, required String text, String? parentId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 500) return null;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour commenter.');
      return null;
    }
    final me = _me.toFanUser();
    final now = DateTime.now();
    final tempId = 'tmpc_${now.microsecondsSinceEpoch}';
    final optimistic = FanComment(id: tempId, postId: postId, authorId: me.id, author: me, text: trimmed, createdAt: now, parentId: parentId);

    state = state.copyWith(commentsByPost: {...state.commentsByPost, postId: [...state.commentsFor(postId), optimistic]});
    _patchPost(postId, (p) => p.copyWith(comments: p.comments + 1));

    final client = _client();
    if (client == null) return optimistic;
    try {
      final inserted = await client.from('fan_post_comments').insert({
        'post_id': postId,
        'author_id': me.id,
        'author_name': me.name,
        'author_avatar_url': me.avatarUrl,
        'author_verified': me.verified,
        'text': trimmed,
        if (parentId != null) 'parent_id': parentId,
        'is_moderated': false,
      }).select('*').single();
      final real = FanComment.tryFromJson(inserted) ?? optimistic;
      state = state.copyWith(commentsByPost: {...state.commentsByPost, postId: [for (final c in state.commentsFor(postId)) c.id == tempId ? real : c]});
      return real;
    } catch (e) {
      dev.log('add comment: $e', name: 'afcon.fanzone');
      state = state.copyWith(commentsByPost: {...state.commentsByPost, postId: state.commentsFor(postId).where((c) => c.id != tempId).toList()}, errorMessage: _explain(e, 'Commentaire impossible'));
      _patchPost(postId, (p) => p.copyWith(comments: (p.comments - 1).clamp(0, 999999).toInt()));
      return null;
    }
  }

  Future<bool> deletePost(String postId) async {
    final client = _client();
    void removeLocal() {
      state = state.copyWith(
        posts: state.posts.where((p) => p.id != postId).toList(),
        zonePosts: {for (final e in state.zonePosts.entries) e.key: e.value.where((p) => p.id != postId).toList()},
        commentsByPost: {...state.commentsByPost}..remove(postId),
      );
    }

    if (client == null) {
      removeLocal();
      return true;
    }
    try {
      await client.from('fan_posts').delete().eq('id', postId);
      removeLocal();
      return true;
    } catch (e) {
      dev.log('delete post: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Suppression impossible'));
      return false;
    }
  }

  // ───────────────────────── VOTES / INSCRIPTIONS / DÉFIS ─────────────────────────

  Future<bool> votePoll(String pollId, String optionId) async {
    final poll = state.polls.where((p) => p.id == pollId).firstOrNull;
    if (poll == null || !poll.isOpen || poll.hasVoted) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour voter.');
      return false;
    }
    final box = await _box();
    await box.put('v:poll:$pollId', optionId);
    state = state.copyWith(polls: [for (final p in state.polls) p.id == pollId ? p.copyWith(options: [for (final o in p.options) o.id == optionId ? o.copyWith(votes: o.votes + 1) : o], votedOptionId: optionId) : p]);
    unawaited(_remoteVote('fan_poll_votes', pollId, optionId));
    return true;
  }

  Future<bool> votePrediction(String predId, String optionId) async {
    final pred = state.predictions.where((p) => p.id == predId).firstOrNull;
    if (pred == null || !pred.isOpen || pred.hasVoted) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour voter.');
      return false;
    }
    final box = await _box();
    await box.put('v:pred:$predId', optionId);
    state = state.copyWith(predictions: [for (final p in state.predictions) p.id == predId ? p.copyWith(options: [for (final o in p.options) o.id == optionId ? o.copyWith(votes: o.votes + 1) : o], votedOptionId: optionId) : p]);
    unawaited(_remoteVote('fan_prediction_votes', predId, optionId));
    return true;
  }

  Future<void> _remoteVote(String table, String targetId, String optionId) async {
    final client = _client();
    final uid = _me.uid;
    if (client == null || uid == null) return;
    try {
      await client.from(table).upsert({'target_id': targetId, 'option_id': optionId, 'user_id': uid});
    } catch (e) {
      dev.log('remote vote ($table): $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Vote non synchronisé'));
    }
  }

  Future<bool> registerEvent(String eventId) async {
    final evt = state.events.where((e) => e.id == eventId).firstOrNull;
    if (evt == null) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: "Connectez-vous pour vous inscrire.");
      return false;
    }
    final registering = !evt.registeredByMe;
    if (registering && evt.isFull) return false;
    final box = await _box();
    if (registering) {
      await box.put('r:evt:$eventId', '1');
    } else {
      await box.delete('r:evt:$eventId');
    }
    state = state.copyWith(events: [for (final e in state.events) e.id == eventId ? e.copyWith(registeredCount: (e.registeredCount + (registering ? 1 : -1)).clamp(0, 999999).toInt(), registeredByMe: registering) : e]);
    final client = _client();
    final uid = _me.uid;
    if (client == null || uid == null) return true;
    try {
      if (registering) {
        await client.from('fan_event_registrations').upsert({'event_id': eventId, 'user_id': uid});
      } else {
        await client.from('fan_event_registrations').delete().eq('event_id', eventId).eq('user_id', uid);
      }
    } catch (e) {
      dev.log('event registration: $e', name: 'afcon.fanzone');
    }
    return true;
  }

  Future<bool> participateChallenge(String challengeId, {String? mediaUrl, String? comment}) async {
    final ch = state.challenges.where((c) => c.id == challengeId).firstOrNull;
    if (ch == null || !ch.isOpen || ch.participatedByMe) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour participer.');
      return false;
    }
    final box = await _box();
    await box.put('p:chal:$challengeId', '1');
    state = state.copyWith(challenges: [for (final c in state.challenges) c.id == challengeId ? c.copyWith(participationCount: c.participationCount + 1, participatedByMe: true) : c]);
    final client = _client();
    if (client == null) return true;
    try {
      await client.from('fan_challenge_participations').upsert({'challenge_id': challengeId, 'user_id': _me.uid, 'user_name': _me.displayName, 'user_avatar_url': _me.avatarUrl, 'media_url': mediaUrl, 'comment': comment});
    } catch (e) {
      dev.log('challenge participate: $e', name: 'afcon.fanzone');
      await box.delete('p:chal:$challengeId');
      state = state.copyWith(challenges: [for (final c in state.challenges) c.id == challengeId ? c.copyWith(participationCount: (c.participationCount - 1).clamp(0, 999999).toInt(), participatedByMe: false) : c], errorMessage: _explain(e, 'Participation impossible'));
      return false;
    }
    return true;
  }

  // ───────────────────────── ESPACES (mini réseau social) ─────────────────────────

  Future<bool> toggleJoinZone(String iso) async {
    final key = iso.toLowerCase();
    final z = state.zoneByIso(key);
    if (z == null) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour rejoindre cet espace.');
      return false;
    }
    final joining = !z.joinedByMe;
    state = state.copyWith(fanZones: [for (final e in state.fanZones) e.iso == key ? e.copyWith(joinedByMe: joining, memberCount: (e.memberCount + (joining ? 1 : -1)).clamp(0, 9999999).toInt()) : e]);
    final client = _client();
    final uid = _me.uid;
    if (client == null || uid == null) return true;
    try {
      if (joining) {
        await client.from('fan_zone_members').upsert({'zone_iso': key, 'user_id': uid});
      } else {
        await client.from('fan_zone_members').delete().eq('zone_iso', key).eq('user_id', uid);
      }
      return true;
    } catch (e) {
      dev.log('join zone: $e', name: 'afcon.fanzone');
      state = state.copyWith(fanZones: [for (final e2 in state.fanZones) e2.iso == key ? e2.copyWith(joinedByMe: !joining, memberCount: (e2.memberCount + (joining ? -1 : 1)).clamp(0, 9999999).toInt()) : e2], errorMessage: _explain(e, 'Action impossible'));
      return false;
    }
  }

  // ───────────────────────── STORIES ─────────────────────────

  Future<FanStory?> createStory(String mediaUrl) async {
    if (!_me.isSignedIn) return null;
    final client = _client();
    if (client == null) return null;
    try {
      final row = await client.from('fan_stories').insert({'user_id': _me.uid, 'user_name': _me.displayName, 'thumb_url': mediaUrl, 'media_url': mediaUrl}).select('*').single();
      final s = FanStory.tryFromJson(row);
      if (s != null) state = state.copyWith(stories: [s, ...state.stories]);
      return s;
    } catch (e) {
      dev.log('create story: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Story impossible'));
      return null;
    }
  }

  Future<void> markStorySeen(String id) async {
    final box = await _box();
    await box.put('s:story:$id', '1');
    state = state.copyWith(stories: [for (final s in state.stories) s.id == id ? s.copyWith(seen: true) : s]);
  }

  // ───────────────────────── ADMIN ─────────────────────────

  void _assertAdmin(String action) {
    if (!_isAdmin) throw StateError('$action réservé au rôle admin/supervisor.');
  }

  Future<FanPoll?> adminCreatePoll({required String question, required List<String> optionLabels, DateTime? endsAt, String? zoneIso}) async {
    _assertAdmin('Créer un sondage');
    if (question.trim().isEmpty || optionLabels.length < 2) return null;
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_polls').insert({'question': question.trim(), 'ends_at': endsAt?.toUtc().toIso8601String(), 'zone_iso': zoneIso, 'is_active': true, 'created_by': _me.uid}).select('*').single();
      final pollId = '${inserted['id']}';
      final optRows = await client.from('fan_poll_options').insert([for (var i = 0; i < optionLabels.length; i++) {'poll_id': pollId, 'label': optionLabels[i].trim(), 'votes': 0, 'sort_order': i}]).select('*');
      final options = optRows.map(FanVoteOption.tryFromJson).whereType<FanVoteOption>().toList();
      final poll = FanPoll(id: pollId, question: question.trim(), endsAt: endsAt, zoneIso: zoneIso, options: options);
      state = state.copyWith(polls: [poll, ...state.polls]);
      return poll;
    } catch (e) {
      dev.log('admin create poll: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création sondage impossible'));
      return null;
    }
  }

  Future<FanPrediction?> adminCreatePrediction({required String title, required String homeLabel, required String homeFlag, required String awayLabel, required String awayFlag, required List<String> scoreOptions, String? matchId, DateTime? endsAt, String? zoneIso}) async {
    _assertAdmin('Créer un pronostic');
    if (scoreOptions.isEmpty) return null;
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_predictions').insert({'title': title.trim(), 'home_label': homeLabel, 'home_flag': homeFlag, 'away_label': awayLabel, 'away_flag': awayFlag, 'match_id': matchId, 'ends_at': endsAt?.toUtc().toIso8601String(), 'zone_iso': zoneIso, 'is_active': true, 'created_by': _me.uid}).select('*').single();
      final predId = '${inserted['id']}';
      final optRows = await client.from('fan_prediction_options').insert([for (var i = 0; i < scoreOptions.length; i++) {'prediction_id': predId, 'label': scoreOptions[i].trim(), 'votes': 0, 'sort_order': i}]).select('*');
      final options = optRows.map(FanVoteOption.tryFromJson).whereType<FanVoteOption>().toList();
      final pred = FanPrediction(id: predId, title: title.trim(), homeLabel: homeLabel, homeFlag: homeFlag, awayLabel: awayLabel, awayFlag: awayFlag, matchId: matchId, endsAt: endsAt, zoneIso: zoneIso, options: options);
      state = state.copyWith(predictions: [pred, ...state.predictions]);
      return pred;
    } catch (e) {
      dev.log('admin create prediction: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création pronostic impossible'));
      return null;
    }
  }

  Future<FanEvent?> adminCreateEvent({required String title, required String description, required String location, required DateTime startsAt, DateTime? endsAt, String? coverUrl, int? capacity, String? tag, String? zoneIso}) async {
    _assertAdmin('Créer un événement');
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_events').insert({'title': title.trim(), 'description': description.trim(), 'location': location.trim(), 'starts_at': startsAt.toUtc().toIso8601String(), 'ends_at': endsAt?.toUtc().toIso8601String(), 'cover_url': coverUrl, 'capacity': capacity, 'tag': tag, 'zone_iso': zoneIso, 'registered_count': 0, 'is_active': true, 'created_by': _me.uid}).select('*').single();
      final evt = FanEvent.tryFromJson(inserted);
      if (evt != null) state = state.copyWith(events: [...state.events, evt]);
      return evt;
    } catch (e) {
      dev.log('admin create event: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création événement impossible'));
      return null;
    }
  }

  Future<FanChallenge?> adminCreateChallenge({required String title, required String description, required List<String> rules, String? imageUrl, String? prize, DateTime? startsAt, DateTime? endsAt, String? zoneIso}) async {
    _assertAdmin('Créer un challenge');
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_challenges').insert({'title': title.trim(), 'description': description.trim(), 'rules': rules, 'image_url': imageUrl, 'prize': prize, 'starts_at': startsAt?.toUtc().toIso8601String(), 'ends_at': endsAt?.toUtc().toIso8601String(), 'zone_iso': zoneIso, 'participation_count': 0, 'status': 'active', 'created_by': _me.uid}).select('*').single();
      final ch = FanChallenge.tryFromJson(inserted);
      if (ch != null) state = state.copyWith(challenges: [ch, ...state.challenges]);
      return ch;
    } catch (e) {
      dev.log('admin create challenge: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création défi impossible'));
      return null;
    }
  }

  /// Espace : pays qualifié (kind 'country') ou communauté libre (kind 'community').
  Future<FanZoneCountry?> adminCreateFanZone({required String iso, required String name, required String flag, required bool qualified, String kind = 'country', String? description, String? coverUrl, String? accentHex, String? teamId}) async {
    _assertAdmin('Créer un espace');
    final client = _client();
    if (client == null) return null;
    try {
      final row = await client.from('fan_zones').upsert({'iso': iso.toLowerCase(), 'name': name.trim(), 'flag': flag, 'qualified': qualified, 'kind': kind, 'description': description, 'cover_url': coverUrl, 'accent_hex': accentHex, 'team_id': teamId, 'created_by': _me.uid, 'updated_at': DateTime.now().toUtc().toIso8601String()}, onConflict: 'iso').select('*').single();
      final z = FanZoneCountry.tryFromJson(row);
      if (z != null) {
        final old = state.zoneByIso(z.iso);
        state = state.copyWith(fanZones: [...state.fanZones.where((e) => e.iso != z.iso), z.copyWith(joinedByMe: old?.joinedByMe ?? false)]);
      }
      return z;
    } catch (e) {
      dev.log('admin create zone: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création espace impossible'));
      return null;
    }
  }

  Future<bool> adminSetZoneQualified(String iso, bool qualified) async {
    _assertAdmin('Qualifier un espace');
    final client = _client();
    if (client == null) return false;
    try {
      await client.from('fan_zones').update({'qualified': qualified, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('iso', iso.toLowerCase());
      state = state.copyWith(fanZones: [for (final z in state.fanZones) z.iso == iso.toLowerCase() ? z.copyWith(qualified: qualified) : z]);
      return true;
    } catch (e) {
      dev.log('admin set zone qualified: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Action impossible'));
      return false;
    }
  }

  Future<FanHighlight?> adminCreateHighlight({required String title, required String body, String? imageUrl, String? tag, int readMinutes = 3, String? linkUrl}) async {
    _assertAdmin('Créer un contenu à la une');
    final client = _client();
    if (client == null) return null;
    try {
      final row = await client.from('fan_highlights').insert({'title': title.trim(), 'body': body.trim(), 'image_url': imageUrl, 'tag': tag, 'read_minutes': readMinutes, 'link_url': linkUrl, 'is_active': true, 'created_by': _me.uid}).select('*').single();
      final h = FanHighlight.tryFromJson(row);
      if (h != null) state = state.copyWith(highlights: [h, ...state.highlights]);
      return h;
    } catch (e) {
      dev.log('admin create highlight: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: _explain(e, 'Création impossible'));
      return null;
    }
  }

  Future<bool> adminDeleteHighlight(String id) async {
    _assertAdmin('Supprimer un contenu');
    final client = _client();
    if (client == null) return false;
    try {
      await client.from('fan_highlights').delete().eq('id', id);
      state = state.copyWith(highlights: state.highlights.where((h) => h.id != id).toList());
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: _explain(e, 'Suppression impossible'));
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final fanZoneProvider = StateNotifierProvider<FanZoneNotifier, FanZoneState>((ref) {
  final auth = ref.watch(afconAuthProvider.notifier);
  final notifier = FanZoneNotifier(auth);
  ref.listen(afconAuthProvider, (_, __) => notifier.syncIdentity());
  Future.microtask(notifier.ensureLoaded);
  return notifier;
});

final fanCurrentUserIdProvider = Provider<String?>((ref) => ref.watch(afconAuthProvider).uid);

final fanFeedProvider = Provider.autoDispose<List<FanPost>>((ref) => ref.watch(fanZoneProvider).posts);
final fanOpenPollsProvider = Provider.autoDispose<List<FanPoll>>((ref) => ref.watch(fanZoneProvider).polls.where((p) => p.isOpen).toList());
final fanOpenPredictionsProvider = Provider.autoDispose<List<FanPrediction>>((ref) => ref.watch(fanZoneProvider).openPredictions);
final fanUpcomingEventsProvider = Provider.autoDispose<List<FanEvent>>((ref) => ref.watch(fanZoneProvider).upcomingEvents);
final fanOpenChallengesProvider = Provider.autoDispose<List<FanChallenge>>((ref) => ref.watch(fanZoneProvider).openChallenges);
final fanQualifiedZonesProvider = Provider.autoDispose<List<FanZoneCountry>>((ref) => ref.watch(fanZoneProvider).qualifiedZones);
final fanLeaderboardProvider = Provider.autoDispose<List<FanLeaderboardEntry>>((ref) => ref.watch(fanZoneProvider).leaderboard);
final fanStoriesProvider = Provider.autoDispose<List<FanStory>>((ref) => ref.watch(fanZoneProvider).stories);
final fanHighlightsProvider = Provider.autoDispose<List<FanHighlight>>((ref) => ref.watch(fanZoneProvider).highlights);
final fanFeaturedPollProvider = Provider.autoDispose<FanPoll?>((ref) => ref.watch(fanZoneProvider).featuredPoll);
