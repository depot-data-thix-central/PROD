// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/fanzone_provider.dart
// 🎉 PROVIDER FAN ZONE — ZÉRO MOCK · GATING ADMIN STRICT  (✴️ CORRIGÉ)
// ─ Auth : afconAuthProvider (rôle depuis Supabase user_metadata.role)
// ─ isAdminProvider / fanCurrentUserIdProvider : identité LIVE (réactif login/logout)
// ─ USER : createPost · toggleLikePost · addComment · loadComments · deletePost
//          votePoll · votePrediction · registerEvent · participateChallenge
// ─ ADMIN : adminCreatePoll/Prediction/Event/Challenge/FanZone (rejet si !admin)
// ─ Contenu 100 % Supabase (tables fan_*). Vide → état vide, AUCUNE fake data.
// ─ Anti double-vote/like : Hive (offline) + upsert Supabase idempotent
// ─ Optimistic + rollback sur erreur réseau
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/fanzone_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🔐 AUTH — rôle + identité courante (source : Supabase auth)
// ═══════════════════════════════════════════════════════════════════════════

class AfconAuth {
  const AfconAuth({
    this.uid,
    this.role = 'user',
    this.displayName = 'Supporter',
    this.avatarUrl,
    this.verified = false,
    this.countryIso,
  });

  final String? uid;
  final String role;
  final String displayName;
  final String? avatarUrl;
  final bool verified;
  final String? countryIso;

  bool get isAdmin => role == 'admin' || role == 'supervisor';
  bool get isSignedIn => uid != null && uid!.isNotEmpty;

  FanUser toFanUser({int points = 0}) => FanUser(
        id: uid ?? 'anon',
        name: displayName,
        avatarUrl: avatarUrl,
        verified: verified,
        countryIso: countryIso,
        points: points,
        role: role,
      );

  static AfconAuth fromSession(AuthSession? session) {
    final u = session?.user;
    if (u == null) return const AfconAuth();
    final meta = u.userMetadata ?? const <String, dynamic>{};
    return AfconAuth(
      uid: u.id,
      role: '${meta['role'] ?? 'user'}',
      displayName:
          '${meta['full_name'] ?? meta['name'] ?? u.email?.split('@').first ?? 'Supporter'}',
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

  // ✴️ FIX #1 — typage dynamic = compatible supabase_flutter 1.x (AuthState)
  //    ET 2.x (record (AuthState, AuthSession?)). On ne dépend jamais du
  //    payload : on relit currentSession, garanti présent dans toutes les versions.
  StreamSubscription<dynamic>? _sub;

  void _bootstrap() {
    try {
      final client = Supabase.instance.client;
      state = AfconAuth.fromSession(client.auth.currentSession);
      _sub = client.auth.onAuthStateChange.listen(
        (_) {
          // Ignoré volontairement : on relit la session courante.
          state = AfconAuth.fromSession(client.auth.currentSession);
        },
        onError: (e) => dev.log('auth stream: $e', name: 'afcon.auth'),
      );
    } catch (e) {
      dev.log('auth bootstrap: $e', name: 'afcon.auth');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final afconAuthProvider =
    StateNotifierProvider<AfconAuthNotifier, AfconAuth>((ref) {
  return AfconAuthNotifier();
});

/// ⛔ Les boutons « Créer sondage / pronostic / challenge / événement / zone pays »
/// ne s'affichent QUE si isAdmin == true. (LIVE : lit la source auth, pas le miroir state.)
final isAdminProvider =
    Provider<bool>((ref) => ref.watch(afconAuthProvider).isAdmin);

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

  // ═══════════════════════════════════════════════════════════════════════
  // ✴️ FIX #2 — identité SYNC réelle (remplace l'ancienne extension no-op).
  //    copyWith ne peut PAS mettre myUserId à null (null ?? ancien = ancien),
  //    donc à la déconnexion il FAUT reconstruire l'état pour clear l'uid.
  // ═══════════════════════════════════════════════════════════════════════
  void syncIdentity() {
    if (!mounted) return;
    final s = state;
    state = FanZoneState(
      posts: s.posts,
      polls: s.polls,
      predictions: s.predictions,
      events: s.events,
      challenges: s.challenges,
      fanZones: s.fanZones,
      leaderboard: s.leaderboard,
      stories: s.stories,
      commentsByPost: s.commentsByPost,
      myUserId: _me.uid,   // null si déconnecté → clear effectif
      myRole: _me.role,    // 'user' par défaut
      isLoading: s.isLoading,
      isPosting: s.isPosting,
      errorMessage: s.errorMessage,
      lastUpdated: s.lastUpdated,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🔌 CHARGEMENT (Supabase uniquement — aucun seed)
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> ensureLoaded() async {
    if (_loaded || state.isLoading) return;
    _loaded = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      myUserId: _me.uid,
      myRole: _me.role,
    );
    final box = await _box();

    try {
      final client = _client();
      if (client == null) {
        // Backend non configuré → état VIDE + message, PAS de mock.
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Backend Supabase non configuré.',
        );
        return;
      }

      final posts = <FanPost>[];
      final polls = <FanPoll>[];
      final predictions = <FanPrediction>[];
      final events = <FanEvent>[];
      final challenges = <FanChallenge>[];
      final fanZones = <FanZoneCountry>[];
      final leaderboard = <FanLeaderboardEntry>[];
      final stories = <FanStory>[];

      // ─── Posts (feed user) ───
      final postRows = await client
          .from('fan_posts')
          .select('*')
          .eq('is_visible', true)
          .eq('is_moderated', false)
          .order('created_at', ascending: false)
          .limit(40);
      for (final r in postRows) {
        final p = FanPost.tryFromJson(r);
        if (p == null) continue;
        posts.add(p.copyWith(likedByMe: box.get('l:post:${p.id}') == '1'));
      }

      // ─── Sondages (admin) ───
      final pollRows = await client
          .from('fan_polls')
          .select('*, options:fan_poll_options(*)')
          .eq('is_active', true)
          .order('created_at', ascending: false);
      for (final r in pollRows) {
        final p = FanPoll.tryFromJson(_flattenOptions(r));
        if (p == null) continue;
        polls.add(p.copyWith(votedOptionId: box.get('v:poll:${p.id}') as String?));
      }

      // ─── Pronostics (admin) ───
      final predRows = await client
          .from('fan_predictions')
          .select('*, options:fan_prediction_options(*)')
          .eq('is_active', true)
          .order('ends_at', ascending: true);
      for (final r in predRows) {
        final p = FanPrediction.tryFromJson(_flattenOptions(r));
        if (p == null) continue;
        predictions.add(
            p.copyWith(votedOptionId: box.get('v:pred:${p.id}') as String?));
      }

      // ─── Événements (admin) ───
      final evtRows = await client
          .from('fan_events')
          .select('*')
          .eq('is_active', true)
          .order('starts_at', ascending: true);
      for (final r in evtRows) {
        final e = FanEvent.tryFromJson(r);
        if (e == null) continue;
        events.add(e.copyWith(registeredByMe: box.get('r:evt:${e.id}') == '1'));
      }

      // ─── Challenges (admin) ───
      final chRows = await client
          .from('fan_challenges')
          .select('*')
          .eq('status', 'active')
          .order('ends_at', ascending: true);
      for (final r in chRows) {
        final c = FanChallenge.tryFromJson(r);
        if (c == null) continue;
        challenges.add(
            c.copyWith(participatedByMe: box.get('p:chal:${c.id}') == '1'));
      }

      // ─── Zones pays (admin — après qualification) ───
      final zoneRows = await client.from('fan_zones').select('*');
      for (final r in zoneRows) {
        final z = FanZoneCountry.tryFromJson(r);
        if (z != null) fanZones.add(z);
      }

      // ─── Classement / stories ───
      final lbRows = await client
          .from('fan_leaderboard')
          .select('*')
          .order('points', ascending: false)
          .limit(10);
      for (final r in lbRows) {
        final e = FanLeaderboardEntry.tryFromJson(r);
        if (e != null) leaderboard.add(e);
      }
      final stRows = await client.from('fan_stories').select('*').limit(12);
      for (final r in stRows) {
        final s = FanStory.tryFromJson(r);
        if (s != null) stories.add(s);
      }

      state = state.copyWith(
        posts: posts,
        polls: polls,
        predictions: predictions,
        events: events,
        challenges: challenges,
        fanZones: fanZones,
        leaderboard: leaderboard,
        stories: stories,
        myUserId: _me.uid,
        myRole: _me.role,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      dev.log('fanzone refresh: $e', name: 'afcon.fanzone');
      // Erreur réseau → on garde les données déjà chargées si présentes,
      // sinon état vide + message. JAMAIS de mock.
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Connexion impossible. Contenu indisponible.',
        myUserId: _me.uid,
        myRole: _me.role,
      );
    }
  }

  Map<String, dynamic> _flattenOptions(Object? row) {
    final m = Map<String, dynamic>.from(row as Map);
    final opts = m['options'];
    if (opts is List) {
      m['options'] = opts
          .map((o) => o is Map ? Map<String, dynamic>.from(o as Map) : o)
          .toList();
    }
    return m;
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

  // ═══════════════════════════════════════════════════════════════════════
  // ✍️ FEED USER : créer post · like · commenter · supprimer
  // ═══════════════════════════════════════════════════════════════════════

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
    final optimistic = draft.toPost(id: tempId, author: me, now: now);

    state = state.copyWith(
      posts: [optimistic, ...state.posts],
      isPosting: true,
      myUserId: me.id,
      myRole: me.role,
      clearError: true,
    );

    final client = _client();
    if (client == null) {
      state = state.copyWith(
        isPosting: false,
        errorMessage: 'Backend indisponible, post non synchronisé.',
      );
      return optimistic;
    }

    try {
      final inserted = await client.from('fan_posts').insert({
        ...draft.toPost(id: '', author: me, now: now).toInsertJson(),
        'author_id': me.id,
        'author_name': me.name,
        'author_avatar_url': me.avatarUrl,
        'author_verified': me.verified,
        'author_country_iso': me.countryIso,
        'is_visible': true,
        'is_moderated': false,
        'created_at': now.toIso8601String(),
      }).select('*').single();

      final real = FanPost.tryFromJson(inserted) ??
          draft.toPost(id: '${inserted['id'] ?? tempId}', author: me, now: now);
      state = state.copyWith(
        posts: state.posts.map((p) => p.id == tempId ? real : p).toList(),
        isPosting: false,
      );
      return real;
    } catch (e) {
      dev.log('create post: $e', name: 'afcon.fanzone');
      state = state.copyWith(
        posts: state.posts.where((p) => p.id != tempId).toList(),
        isPosting: false,
        errorMessage: 'Publication impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<void> toggleLikePost(String postId) async {
    final post = state.posts.where((p) => p.id == postId).firstOrNull;
    if (post == null) return;
    final liking = !post.likedByMe;
    final box = await _box();

    state = state.copyWith(
      posts: state.posts
          .map((p) => p.id == postId
              ? p.copyWith(likes: p.likes + (liking ? 1 : -1), likedByMe: liking)
              : p)
          .toList(),
    );
    if (liking) {
      await box.put('l:post:$postId', '1');
    } else {
      await box.delete('l:post:$postId');
    }

    final client = _client();
    if (client == null || !_me.isSignedIn) return;
    try {
      if (liking) {
        await client.from('fan_post_likes').upsert({
          'post_id': postId,
          'user_id': _me.uid,
          'created_at': DateTime.now().toIso8601String(),
        });
      } else {
        await client
            .from('fan_post_likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', _me.uid);
      }
    } catch (e) {
      dev.log('toggle like: $e', name: 'afcon.fanzone');
      state = state.copyWith(
        posts: state.posts
            .map((p) => p.id == postId
                ? p.copyWith(
                    likes: p.likes + (liking ? -1 : 1), likedByMe: !liking)
                : p)
            .toList(),
      );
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
      final rows = await client
          .from('fan_post_comments')
          .select('*')
          .eq('post_id', postId)
          .eq('is_moderated', false)
          .order('created_at', ascending: true)
          .limit(100);
      final box = await _box();
      final list = rows
          .map((r) => FanComment.tryFromJson(r))
          .whereType<FanComment>()
          .map((c) => c.copyWith(likedByMe: box.get('l:cmt:${c.id}') == '1'))
          .toList();
      state = state.copyWith(
        commentsByPost: {...state.commentsByPost, postId: list},
      );
      return list;
    } catch (e) {
      dev.log('load comments: $e', name: 'afcon.fanzone');
      return state.commentsFor(postId);
    }
  }

  Future<FanComment?> addComment({
    required String postId,
    required String text,
    String? parentId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 500) return null;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour commenter.');
      return null;
    }
    final me = _me.toFanUser();
    final now = DateTime.now();
    final tempId = 'tmpc_${now.microsecondsSinceEpoch}';
    final optimistic = FanComment(
      id: tempId,
      postId: postId,
      authorId: me.id,
      author: me,
      text: trimmed,
      createdAt: now,
      parentId: parentId,
    );

    state = state.copyWith(
      commentsByPost: {
        ...state.commentsByPost,
        postId: [...state.commentsFor(postId), optimistic],
      },
      posts: state.posts
          .map((p) => p.id == postId ? p.copyWith(comments: p.comments + 1) : p)
          .toList(),
    );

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
        'created_at': now.toIso8601String(),
      }).select('*').single();

      final real = FanComment.tryFromJson(inserted) ?? optimistic;
      state = state.copyWith(
        commentsByPost: {
          ...state.commentsByPost,
          postId: state.commentsFor(postId)
              .map((c) => c.id == tempId ? real : c)
              .toList(),
        },
      );
      return real;
    } catch (e) {
      dev.log('add comment: $e', name: 'afcon.fanzone');
      state = state.copyWith(
        commentsByPost: {
          ...state.commentsByPost,
          postId: state.commentsFor(postId).where((c) => c.id != tempId).toList(),
        },
        posts: state.posts
            .map((p) => p.id == postId
                ? p.copyWith(comments: (p.comments - 1).clamp(0, 999999))
                : p)
            .toList(),
      );
      return null;
    }
  }

  Future<void> toggleLikeComment(String commentId, String postId) async {
    final list = state.commentsFor(postId);
    final c = list.where((e) => e.id == commentId).firstOrNull;
    if (c == null) return;
    final liking = !c.likedByMe;
    final box = await _box();
    if (liking) {
      await box.put('l:cmt:$commentId', '1');
    } else {
      await box.delete('l:cmt:$commentId');
    }
    state = state.copyWith(
      commentsByPost: {
        ...state.commentsByPost,
        postId: list
            .map((e) => e.id == commentId
                ? e.copyWith(
                    likes: e.likes + (liking ? 1 : -1), likedByMe: liking)
                : e)
            .toList(),
      },
    );
  }

  Future<bool> deletePost(String postId) async {
    final client = _client();
    if (client == null) {
      state = state.copyWith(
          posts: state.posts.where((p) => p.id != postId).toList());
      return true;
    }
    try {
      await client.from('fan_posts').delete().eq('id', postId);
      state = state.copyWith(
        posts: state.posts.where((p) => p.id != postId).toList(),
        commentsByPost: {...state.commentsByPost}..remove(postId),
      );
      return true;
    } catch (e) {
      dev.log('delete post: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Suppression impossible.');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🗳️ USER : vote sondage / pronostic · inscription événement · challenge
  // ═══════════════════════════════════════════════════════════════════════

  Future<bool> votePoll(String pollId, String optionId) async {
    final poll = state.polls.where((p) => p.id == pollId).firstOrNull;
    if (poll == null || !poll.isOpen || poll.hasVoted) return false;
    final box = await _box();
    await box.put('v:poll:$pollId', optionId);
    state = state.copyWith(
      polls: state.polls
          .map((p) => p.id == pollId
              ? p.copyWith(
                  options: p.options
                      .map((o) =>
                          o.id == optionId ? o.copyWith(votes: o.votes + 1) : o)
                      .toList(),
                  votedOptionId: optionId,
                )
              : p)
          .toList(),
    );
    unawaited(_remoteVote('fan_poll_votes', pollId, optionId));
    return true;
  }

  Future<bool> votePrediction(String predId, String optionId) async {
    final pred = state.predictions.where((p) => p.id == predId).firstOrNull;
    if (pred == null || !pred.isOpen || pred.hasVoted) return false;
    final box = await _box();
    await box.put('v:pred:$predId', optionId);
    state = state.copyWith(
      predictions: state.predictions
          .map((p) => p.id == predId
              ? p.copyWith(
                  options: p.options
                      .map((o) =>
                          o.id == optionId ? o.copyWith(votes: o.votes + 1) : o)
                      .toList(),
                  votedOptionId: optionId,
                )
              : p)
          .toList(),
    );
    unawaited(_remoteVote('fan_prediction_votes', predId, optionId));
    return true;
  }

  Future<bool> registerEvent(String eventId) async {
    final evt = state.events.where((e) => e.id == eventId).firstOrNull;
    if (evt == null) return false;
    final registering = !evt.registeredByMe;
    if (registering && evt.isFull) return false;
    final box = await _box();
    if (registering) {
      await box.put('r:evt:$eventId', '1');
    } else {
      await box.delete('r:evt:$eventId');
    }
    state = state.copyWith(
      events: state.events
          .map((e) => e.id == eventId
              ? e.copyWith(
                  registeredCount: e.registeredCount + (registering ? 1 : -1),
                  registeredByMe: registering,
                )
              : e)
          .toList(),
    );
    final client = _client();
    if (client == null || !_me.isSignedIn) return true;
    try {
      if (registering) {
        await client.from('fan_event_registrations').upsert({
          'event_id': eventId,
          'user_id': _me.uid,
          'created_at': DateTime.now().toIso8601String(),
        });
      } else {
        await client
            .from('fan_event_registrations')
            .delete()
            .eq('event_id', eventId)
            .eq('user_id', _me.uid);
      }
    } catch (e) {
      dev.log('event registration: $e', name: 'afcon.fanzone');
    }
    return true;
  }

  /// Participation user à un challenge (upload photo / validation).
  Future<bool> participateChallenge(
    String challengeId, {
    String? mediaUrl,
    String? comment,
  }) async {
    final ch = state.challenges.where((c) => c.id == challengeId).firstOrNull;
    if (ch == null || !ch.isOpen || ch.participatedByMe) return false;
    if (!_me.isSignedIn) {
      state = state.copyWith(errorMessage: 'Connectez-vous pour participer.');
      return false;
    }
    final box = await _box();
    await box.put('p:chal:$challengeId', '1');
    state = state.copyWith(
      challenges: state.challenges
          .map((c) => c.id == challengeId
              ? c.copyWith(
                  participationCount: c.participationCount + 1,
                  participatedByMe: true,
                )
              : c)
          .toList(),
    );
    final client = _client();
    if (client == null) return true;
    try {
      // ✴️ FIX #3 — upsert (idempotent) au lieu de insert : la PK
      // (challenge_id,user_id) ne peut plus rejeter une re-participation.
      await client.from('fan_challenge_participations').upsert({
        'challenge_id': challengeId,
        'user_id': _me.uid,
        'user_name': _me.displayName,
        'user_avatar_url': _me.avatarUrl,
        'media_url': mediaUrl,
        'comment': comment,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      dev.log('challenge participate: $e', name: 'afcon.fanzone');
      await box.delete('p:chal:$challengeId');
      state = state.copyWith(
        challenges: state.challenges
            .map((c) => c.id == challengeId
                ? c.copyWith(
                    participationCount:
                        (c.participationCount - 1).clamp(0, 999999),
                    participatedByMe: false,
                  )
                : c)
            .toList(),
      );
      return false;
    }
    return true;
  }

  Future<void> _remoteVote(String table, String targetId, String optionId) async {
    final client = _client();
    if (client == null || !_me.isSignedIn) return;
    try {
      await client.from(table).upsert({
        'target_id': targetId,
        'option_id': optionId,
        'user_id': _me.uid,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      dev.log('remote vote ($table): $e', name: 'afcon.fanzone');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⛔ ADMIN-ONLY : création de contenu (rejeté si rôle != admin)
  // ═══════════════════════════════════════════════════════════════════════

  void _assertAdmin(String action) {
    if (!_isAdmin) {
      throw StateError('$action réservé au rôle admin/supervisor.');
    }
  }

  Future<FanPoll?> adminCreatePoll({
    required String question,
    required List<String> optionLabels,
    DateTime? endsAt,
    String? zoneIso,
  }) async {
    _assertAdmin('Créer un sondage');
    if (question.trim().isEmpty || optionLabels.length < 2) return null;
    final client = _client();
    if (client == null) return null;
    try {
      final now = DateTime.now();
      final inserted = await client.from('fan_polls').insert({
        'question': question.trim(),
        'ends_at': endsAt?.toIso8601String(),
        'zone_iso': zoneIso,
        'is_active': true,
        'created_by': _me.uid,
        'created_at': now.toIso8601String(),
      }).select('*').single();

      final pollId = '${inserted['id']}';
      final opts = <Map<String, dynamic>>[];
      for (var i = 0; i < optionLabels.length; i++) {
        opts.add({
          'poll_id': pollId,
          'label': optionLabels[i].trim(),
          'votes': 0,
          'sort_order': i,
        });
      }
      await client.from('fan_poll_options').insert(opts);

      final poll = FanPoll(
        id: pollId,
        question: question.trim(),
        endsAt: endsAt,
        zoneIso: zoneIso,
        options: [
          for (var i = 0; i < optionLabels.length; i++)
            FanVoteOption(id: '${now.microsecondsSinceEpoch}_$i', label: optionLabels[i].trim()),
        ],
      );
      state = state.copyWith(polls: [poll, ...state.polls]);
      return poll;
    } catch (e) {
      dev.log('admin create poll: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Création sondage impossible.');
      return null;
    }
  }

  Future<FanPrediction?> adminCreatePrediction({
    required String title,
    required String homeLabel,
    required String homeFlag,
    required String awayLabel,
    required String awayFlag,
    required List<String> scoreOptions, // ex: ["2-1","1-1","0-2"]
    String? matchId,
    DateTime? endsAt,
    String? zoneIso,
  }) async {
    _assertAdmin('Créer un pronostic');
    if (scoreOptions.isEmpty) return null;
    final client = _client();
    if (client == null) return null;
    try {
      final now = DateTime.now();
      final inserted = await client.from('fan_predictions').insert({
        'title': title.trim(),
        'home_label': homeLabel,
        'home_flag': homeFlag,
        'away_label': awayLabel,
        'away_flag': awayFlag,
        'match_id': matchId,
        'ends_at': endsAt?.toIso8601String(),
        'zone_iso': zoneIso,
        'is_active': true,
        'created_by': _me.uid,
        'created_at': now.toIso8601String(),
      }).select('*').single();

      final predId = '${inserted['id']}';
      final opts = <Map<String, dynamic>>[];
      for (var i = 0; i < scoreOptions.length; i++) {
        opts.add({
          'prediction_id': predId,
          'label': scoreOptions[i].trim(),
          'votes': 0,
          'sort_order': i,
        });
      }
      await client.from('fan_prediction_options').insert(opts);

      final pred = FanPrediction(
        id: predId,
        title: title.trim(),
        homeLabel: homeLabel,
        homeFlag: homeFlag,
        awayLabel: awayLabel,
        awayFlag: awayFlag,
        matchId: matchId,
        endsAt: endsAt,
        zoneIso: zoneIso,
        options: [
          for (var i = 0; i < scoreOptions.length; i++)
            FanVoteOption(id: '${now.microsecondsSinceEpoch}_$i', label: scoreOptions[i].trim()),
        ],
      );
      state = state.copyWith(predictions: [pred, ...state.predictions]);
      return pred;
    } catch (e) {
      dev.log('admin create prediction: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Création pronostic impossible.');
      return null;
    }
  }

  Future<FanEvent?> adminCreateEvent({
    required String title,
    required String description,
    required String location,
    required DateTime startsAt,
    DateTime? endsAt,
    String? coverUrl,
    int? capacity,
    String? tag,
    String? zoneIso,
  }) async {
    _assertAdmin('Créer un événement');
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_events').insert({
        'title': title.trim(),
        'description': description.trim(),
        'location': location.trim(),
        'starts_at': startsAt.toIso8601String(),
        'ends_at': endsAt?.toIso8601String(),
        'cover_url': coverUrl,
        'capacity': capacity,
        'tag': tag,
        'zone_iso': zoneIso,
        'registered_count': 0,
        'is_active': true,
        'created_by': _me.uid,
      }).select('*').single();
      final evt = FanEvent.tryFromJson(inserted);
      if (evt != null) state = state.copyWith(events: [...state.events, evt]);
      return evt;
    } catch (e) {
      dev.log('admin create event: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Création événement impossible.');
      return null;
    }
  }

  Future<FanChallenge?> adminCreateChallenge({
    required String title,
    required String description,
    required List<String> rules,
    String? imageUrl,
    String? prize,
    DateTime? startsAt,
    DateTime? endsAt,
    String? zoneIso,
  }) async {
    _assertAdmin('Créer un challenge');
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_challenges').insert({
        'title': title.trim(),
        'description': description.trim(),
        'rules': rules,
        'image_url': imageUrl,
        'prize': prize,
        'starts_at': startsAt?.toIso8601String(),
        'ends_at': endsAt?.toIso8601String(),
        'zone_iso': zoneIso,
        'participation_count': 0,
        'status': 'active',
        'created_by': _me.uid,
      }).select('*').single();
      final ch = FanChallenge.tryFromJson(inserted);
      if (ch != null) state = state.copyWith(challenges: [ch, ...state.challenges]);
      return ch;
    } catch (e) {
      dev.log('admin create challenge: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Création challenge impossible.');
      return null;
    }
  }

  /// Zone pays créée par l'admin APRÈS qualification.
  Future<FanZoneCountry?> adminCreateFanZone({
    required String iso,
    required String name,
    required String flag,
    required bool qualified,
    String? accentHex,
    String? teamId,
  }) async {
    _assertAdmin('Créer une zone pays');
    final client = _client();
    if (client == null) return null;
    try {
      final inserted = await client.from('fan_zones').upsert({
        'iso': iso.toLowerCase(),
        'name': name.trim(),
        'flag': flag,
        'qualified': qualified,
        'accent_hex': accentHex,
        'team_id': teamId,
        'post_count': 0,
        'member_count': 0,
        'created_by': _me.uid,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'iso').select('*').single();
      final z = FanZoneCountry.tryFromJson(inserted);
      if (z != null) {
        state = state.copyWith(fanZones: [
          ...state.fanZones.where((e) => e.iso != z.iso),
          z,
        ]);
      }
      return z;
    } catch (e) {
      dev.log('admin create zone: $e', name: 'afcon.fanzone');
      state = state.copyWith(errorMessage: 'Création zone pays impossible.');
      return null;
    }
  }

  /// Basculer la qualification d'une zone (admin).
  Future<bool> adminSetZoneQualified(String iso, bool qualified) async {
    _assertAdmin('Qualifier une zone');
    final client = _client();
    if (client == null) return false;
    try {
      await client.from('fan_zones').update({
        'qualified': qualified,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('iso', iso.toLowerCase());
      state = state.copyWith(
        fanZones: state.fanZones
            .map((z) => z.iso == iso.toLowerCase()
                ? FanZoneCountry(
                    iso: z.iso,
                    name: z.name,
                    flag: z.flag,
                    qualified: qualified,
                    accentHex: z.accentHex,
                    postCount: z.postCount,
                    memberCount: z.memberCount,
                    teamId: z.teamId,
                    createdAt: z.createdAt,
                  )
                : z)
            .toList(),
      );
      return true;
    } catch (e) {
      dev.log('admin set zone qualified: $e', name: 'afcon.fanzone');
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final fanZoneProvider =
    StateNotifierProvider<FanZoneNotifier, FanZoneState>((ref) {
  final auth = ref.watch(afconAuthProvider.notifier);
  final notifier = FanZoneNotifier(auth);
  // ✴️ FIX #2 — re-sync identité à chaque changement auth (login/logout/rôle).
  ref.listen(afconAuthProvider, (_, __) => notifier.syncIdentity());
  Future.microtask(notifier.ensureLoaded);
  return notifier;
});

// ✴️ FIX #4 — identité LIVE (ne dépend pas du miroir state, toujours à jour).
final fanCurrentUserIdProvider =
    Provider<String?>((ref) => ref.watch(afconAuthProvider).uid);

// Sélecteurs fins (rebuilds minimaux).
final fanFeedProvider = Provider.autoDispose<List<FanPost>>(
    (ref) => ref.watch(fanZoneProvider).posts);

final fanOpenPollsProvider = Provider.autoDispose<List<FanPoll>>(
    (ref) => ref.watch(fanZoneProvider).polls.where((p) => p.isOpen).toList());

final fanOpenPredictionsProvider = Provider.autoDispose<List<FanPrediction>>(
    (ref) => ref.watch(fanZoneProvider).openPredictions);

final fanUpcomingEventsProvider = Provider.autoDispose<List<FanEvent>>(
    (ref) => ref.watch(fanZoneProvider).upcomingEvents);

final fanOpenChallengesProvider = Provider.autoDispose<List<FanChallenge>>(
    (ref) => ref.watch(fanZoneProvider).openChallenges);

final fanQualifiedZonesProvider = Provider.autoDispose<List<FanZoneCountry>>(
    (ref) => ref.watch(fanZoneProvider).qualifiedZones);

final fanLeaderboardProvider = Provider.autoDispose<List<FanLeaderboardEntry>>(
    (ref) => ref.watch(fanZoneProvider).leaderboard);

final fanStoriesProvider = Provider.autoDispose<List<FanStory>>(
    (ref) => ref.watch(fanZoneProvider).stories);

final fanFeaturedPollProvider = Provider.autoDispose<FanPoll?>(
    (ref) => ref.watch(fanZoneProvider).featuredPoll);
