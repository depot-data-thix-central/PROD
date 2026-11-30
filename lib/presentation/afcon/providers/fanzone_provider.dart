// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/fanzone_provider.dart
// 🎉 PROVIDER FAN ZONE — feed USER + contenu ADMIN
// ─ Users : createPost · toggleLikePost · addComment · loadComments · deletePost
// ─ Admin-only (users votent/s'inscrivent) : votePoll · votePrediction · toggleEventRegistration
// ─ Supabase (tables fan_*) + seed démo si dashboard vide + anti double-vote Hive
// ─ Optimistic updates + rollback sur erreur réseau
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/fanzone_models.dart';

class FanZoneNotifier extends StateNotifier<FanZoneState> {
  FanZoneNotifier() : super(const FanZoneState());

  static const String _boxName = 'afcon_fanzone';
  bool _loaded = false;

  String? get currentUserId {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🔌 CHARGEMENT (Supabase admin-content → seed démo si vide)
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> ensureLoaded() async {
    if (_loaded || state.isLoading) return;
    _loaded = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final box = await _box();
    final myId = currentUserId;

    try {
      final client = _client();
      if (client == null) {
        state = _seedState(box, myId).copyWith(isLoading: false, lastUpdated: DateTime.now());
        return;
      }

      final posts = <FanPost>[];
      final polls = <FanPoll>[];
      final predictions = <FanPrediction>[];
      final events = <FanEvent>[];
      var leaderboard = <FanLeaderboardEntry>[];
      var stories = <FanStory>[];
      var countries = <FanCountry>[];

      // ─── Posts (feed) ───
      final postRows = await client
          .from('fan_posts')
          .select('*')
          .eq('is_visible', true)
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
        predictions.add(p.copyWith(votedOptionId: box.get('v:pred:${p.id}') as String?));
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

      // ─── Classement / stories / pays ───
      final lbRows = await client
          .from('fan_leaderboard')
          .select('*')
          .order('points', ascending: false)
          .limit(10);
      leaderboard = lbRows
          .map((r) => FanLeaderboardEntry.tryFromJson(r))
          .whereType<FanLeaderboardEntry>()
          .toList();
      final stRows = await client.from('fan_stories').select('*').limit(12);
      stories = stRows.map((r) => FanStory.tryFromJson(r)).whereType<FanStory>().toList();
      final ctRows = await client.from('fan_countries').select('*');
      countries = ctRows.map((r) => FanCountry.tryFromJson(r)).whereType<FanCountry>().toList();

      // Dashboard vide → seed démo (identique maquette)
      if (posts.isEmpty && polls.isEmpty && predictions.isEmpty) {
        state = _seedState(box, myId)
            .copyWith(isLoading: false, lastUpdated: DateTime.now());
        return;
      }

      state = state.copyWith(
        posts: posts,
        polls: polls,
        predictions: predictions,
        events: events,
        leaderboard: leaderboard.isEmpty ? _seedLeaderboard() : leaderboard,
        stories: stories.isEmpty ? _seedStories() : stories,
        countries: countries.isEmpty ? _seedCountries() : countries,
        myUserId: myId,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      dev.log('fanzone refresh: $e', name: 'afcon.fanzone');
      state = _seedState(box, myId).copyWith(isLoading: false, errorMessage: null);
    }
  }

  /// Aplatit le join imbriqué `options` en liste plate pour tryFromJson.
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

  FanUser _meAsAuthor() {
    final u = _client()?.auth.currentUser;
    final meta = u?.userMetadata ?? const {};
    return FanUser(
      id: u?.id ?? 'anon',
      name: '${meta['full_name'] ?? meta['name'] ?? u?.email?.split('@').first ?? 'Supporter'}',
      avatarUrl: meta['avatar_url'] as String?,
      verified: meta['verified'] == true || meta['verified'] == 'true',
      countryIso: meta['country_iso'] as String?,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ✍️ FEED USER : créer post · like · commenter · supprimer
  // ═══════════════════════════════════════════════════════════════════════

  /// Publie un post user. Retourne le post créé, ou null si erreur/invalide.
  Future<FanPost?> createPost(FanPostDraft draft) async {
    if (!draft.isValid) {
      state = state.copyWith(errorMessage: 'Message vide ou trop long.');
      return null;
    }
    final client = _client();
    final me = _meAsAuthor();
    final now = DateTime.now();
    final box = await _box();

    // Optimistic : on affiche immédiatement (id local temp)
    final tempId = 'tmp_${now.microsecondsSinceEpoch}';
    final optimistic = draft.toPost(id: tempId, author: me, now: now);
    state = state.copyWith(
      posts: [optimistic, ...state.posts],
      isPosting: true,
      myUserId: me.id,
      clearError: true,
    );

    if (client == null) {
      // Hors-ligne : on garde le post local (id temp), on le marquera à la reconnexion
      state = state.copyWith(isPosting: false);
      return optimistic;
    }

    try {
      final inserted = await client
          .from('fan_posts')
          .insert({
            ...draft.toPost(id: '', author: me, now: now).toInsertJson(),
            'author_id': me.id,
            'author_name': me.name,
            'author_avatar_url': me.avatarUrl,
            'author_verified': me.verified,
            'author_country_iso': me.countryIso,
            'is_visible': true,
            'is_moderated': false,
            'created_at': now.toIso8601String(),
          })
          .select('*')
          .single();

      final real = FanPost.tryFromJson(inserted) ??
          draft.toPost(id: '${inserted['id'] ?? tempId}', author: me, now: now);
      final finalPost = real.copyWith(likedByMe: false);

      state = state.copyWith(
        posts: state.posts.map((p) => p.id == tempId ? finalPost : p).toList(),
        isPosting: false,
      );
      unawaited(box.put('p:mapping:$tempId', finalPost.id));
      return finalPost;
    } catch (e) {
      dev.log('create post: $e', name: 'afcon.fanzone');
      // Rollback optimistic
      state = state.copyWith(
        posts: state.posts.where((p) => p.id != tempId).toList(),
        isPosting: false,
        errorMessage: 'Publication impossible. Réessayez.',
      );
      return null;
    }
  }

  /// Like / un-like (toggle) — optimiste + rollback.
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
    if (client == null) return;
    try {
      if (liking) {
        await client.from('fan_post_likes').upsert({
          'post_id': postId,
          'user_id': client.auth.currentUser?.id,
          'created_at': DateTime.now().toIso8601String(),
        });
      } else {
        await client
            .from('fan_post_likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', client.auth.currentUser!.id);
      }
    } catch (e) {
      dev.log('toggle like: $e', name: 'afcon.fanzone');
      // Rollback
      state = state.copyWith(
        posts: state.posts
            .map((p) => p.id == postId
                ? p.copyWith(likes: p.likes + (liking ? -1 : 1), likedByMe: !liking)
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

  /// Charge (et met en cache) les commentaires d'un post.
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
      final list = rows
          .map((r) => FanComment.tryFromJson(r))
          .whereType<FanComment>()
          .toList();
      final box = await _box();
      final enriched = list
          .map((c) => c.copyWith(likedByMe: box.get('l:cmt:${c.id}') == '1'))
          .toList();
      state = state.copyWith(
        commentsByPost: {...state.commentsByPost, postId: enriched},
      );
      return enriched;
    } catch (e) {
      dev.log('load comments: $e', name: 'afcon.fanzone');
      return state.commentsFor(postId);
    }
  }

  /// Ajoute un commentaire (optimiste + rollback).
  Future<FanComment?> addComment({
    required String postId,
    required String text,
    String? parentId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 500) return null;
    final me = _meAsAuthor();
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

    // Insert optimiste dans le cache + bump compteur post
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
      final inserted = await client
          .from('fan_post_comments')
          .insert({
            'post_id': postId,
            'author_id': me.id,
            'author_name': me.name,
            'author_avatar_url': me.avatarUrl,
            'author_verified': me.verified,
            'text': trimmed,
            if (parentId != null) 'parent_id': parentId,
            'is_moderated': false,
            'created_at': now.toIso8601String(),
          })
          .select('*')
          .single();

      final real = FanComment.tryFromJson(inserted) ?? optimistic;
      final finalComment = real.copyWith(id: '${inserted['id'] ?? tempId}');
      state = state.copyWith(
        commentsByPost: {
          ...state.commentsByPost,
          postId: state.commentsFor(postId)
              .map((c) => c.id == tempId ? finalComment : c)
              .toList(),
        },
      );
      return finalComment;
    } catch (e) {
      dev.log('add comment: $e', name: 'afcon.fanzone');
      // Rollback
      state = state.copyWith(
        commentsByPost: {
          ...state.commentsByPost,
          postId: state.commentsFor(postId).where((c) => c.id != tempId).toList(),
        },
        posts: state.posts
            .map((p) => p.id == postId ? p.copyWith(comments: (p.comments - 1).clamp(0, 999999)) : p)
            .toList(),
      );
      return null;
    }
  }

  /// Like d'un commentaire (toggle léger, cache Hive + best-effort réseau).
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
                ? e.copyWith(likes: e.likes + (liking ? 1 : -1), likedByMe: liking)
                : e)
            .toList(),
      },
    );
  }

  /// Supprime son propre post (ou post admin si rôle admin).
  Future<bool> deletePost(String postId) async {
    final client = _client();
    if (client == null) {
      state = state.copyWith(posts: state.posts.where((p) => p.id != postId).toList());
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
  // 🗳️ ADMIN-ONLY : vote sondage / pronostic · inscription événement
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
                      .map((o) => o.id == optionId ? o.copyWith(votes: o.votes + 1) : o)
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
                      .map((o) => o.id == optionId ? o.copyWith(votes: o.votes + 1) : o)
                      .toList(),
                  votedOptionId: optionId,
                )
              : p)
          .toList(),
    );
    unawaited(_remoteVote('fan_prediction_votes', predId, optionId));
    return true;
  }

  Future<bool> toggleEventRegistration(String eventId) async {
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
    if (client == null) return true;
    try {
      if (registering) {
        await client.from('fan_event_registrations').upsert({
          'event_id': eventId,
          'user_id': client.auth.currentUser?.id,
          'created_at': DateTime.now().toIso8601String(),
        });
      } else {
        await client
            .from('fan_event_registrations')
            .delete()
            .eq('event_id', eventId)
            .eq('user_id', client.auth.currentUser!.id);
      }
    } catch (e) {
      dev.log('event registration: $e', name: 'afcon.fanzone');
    }
    return true;
  }

  Future<void> _remoteVote(String table, String targetId, String optionId) async {
    final client = _client();
    if (client == null) return;
    try {
      await client.from(table).upsert({
        'target_id': targetId,
        'option_id': optionId,
        'user_id': client.auth.currentUser?.id,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      dev.log('remote vote ($table): $e', name: 'afcon.fanzone');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🌱 SEED DÉMO (identique maquette — disparaît dès que l'admin publie)
  // ═══════════════════════════════════════════════════════════════════════

  FanZoneState _seedState(Box<String> box, String? myId) => FanZoneState(
        myUserId: myId,
        posts: [
          FanPost(
            id: 'seed_post_1',
            authorId: 'u_amina',
            author: const FanUser(id: 'u_amina', name: 'Aminafoot', verified: true, countryIso: 'KE'),
            createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
            text: 'Quelle ambiance incroyable à Nairobi ! ❤️🔥',
            hashtags: const ['#CAN2027', '#Kenya', '#Football', '#FanZone'],
            mediaType: FanMediaType.video,
            durationSec: 12,
            likes: 2400,
            comments: 312,
            likedByMe: box.get('l:post:seed_post_1') == '1',
          ),
          FanPost(
            id: 'seed_post_2',
            authorId: 'u_passion',
            author: const FanUser(id: 'u_passion', name: 'FootPassion', verified: true, countryIso: 'TZ'),
            createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
            text: 'Mon pronostic pour ce soir : 2-1 pour la Tanzanie 🇹🇿',
            hashtags: const ['#Pronostic', '#Tanzanie', '#CAN2027'],
            likes: 1100,
            comments: 123,
            likedByMe: box.get('l:post:seed_post_2') == '1',
          ),
        ],
        polls: [
          FanPoll(
            id: 'seed_poll_1',
            question: 'Qui sera le meilleur buteur de la CAN 2027 ?',
            endsAt: DateTime.now().add(const Duration(hours: 12)),
            votedOptionId: box.get('v:poll:seed_poll_1') as String?,
            options: const [
              FanVoteOption(id: 'o_mane', label: 'Sadio Mané', votes: 4800),
              FanVoteOption(id: 'o_look', label: 'Lookman', votes: 3400),
              FanVoteOption(id: 'o_other', label: 'Autre', votes: 1800),
            ],
          ),
        ],
        predictions: [
          FanPrediction(
            id: 'seed_pred_1',
            title: 'Pronostic : Tanzanie vs Ouganda',
            homeLabel: 'Tanzanie',
            homeFlag: '🇹🇿',
            awayLabel: 'Ouganda',
            awayFlag: '🇺🇬',
            endsAt: DateTime.now().add(const Duration(hours: 12)),
            votedOptionId: box.get('v:pred:seed_pred_1') as String?,
            options: const [
              FanVoteOption(id: 'o_21', label: '2-1', votes: 15376),
              FanVoteOption(id: 'o_11', label: '1-1', votes: 9424),
            ],
          ),
        ],
        events: const [
          FanEvent(
            id: 'seed_evt_1',
            title: 'Fan Walk Nairobi → Stade',
            description:
                'Marche collective des supporters depuis le centre-ville jusqu\'au stade, ambiance garantie.',
            location: 'Nairobi, Kenya',
            startsAt: _seedEventDate,
            capacity: 5000,
            registeredCount: 3120,
            tag: 'Fan Walk',
          ),
        ],
        leaderboard: _seedLeaderboard(),
        stories: _seedStories(),
        countries: _seedCountries(),
        lastUpdated: DateTime.now(),
      );

  static final DateTime _seedEventDate =
      DateTime.now().add(const Duration(days: 2, hours: 4));

  List<FanLeaderboardEntry> _seedLeaderboard() => const [
        FanLeaderboardEntry(rank: 1, user: FanUser(id: 'u_fc', name: 'FootChampion', points: 12500)),
        FanLeaderboardEntry(rank: 2, user: FanUser(id: 'u_ce', name: 'CANExpert', points: 11200)),
        FanLeaderboardEntry(rank: 3, user: FanUser(id: 'u_fd', name: 'FanaDeFoot', points: 10800)),
      ];

  List<FanStory> _seedStories() => const [
        FanStory(id: 's1', userName: 'Stade NY', thumbUrl: ''),
        FanStory(id: 's2', userName: 'Supporter', thumbUrl: ''),
        FanStory(id: 's3', userName: 'Ambiance', thumbUrl: ''),
      ];

  List<FanCountry> _seedCountries() => const [
        FanCountry(iso: 'KE', name: 'Kenya', flag: '🇰🇪'),
        FanCountry(iso: 'TZ', name: 'Tanzanie', flag: '🇹🇿'),
        FanCountry(iso: 'UG', name: 'Ouganda', flag: '🇺🇬'),
        FanCountry(iso: 'DZ', name: 'Algérie', flag: '🇩🇿'),
        FanCountry(iso: 'MA', name: 'Maroc', flag: '🇲🇦'),
        FanCountry(iso: 'SN', name: 'Sénégal', flag: '🇸🇳'),
      ];
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS
// ═══════════════════════════════════════════════════════════════════════════

final fanZoneProvider =
    StateNotifierProvider<FanZoneNotifier, FanZoneState>((ref) {
  final notifier = FanZoneNotifier();
  Future.microtask(notifier.ensureLoaded);
  return notifier;
});

/// Sélecteurs fins (rebuilds minimaux).
final fanFeedProvider =
    Provider.autoDispose<List<FanPost>>((ref) => ref.watch(fanZoneProvider).posts);

final fanOpenPollsProvider = Provider.autoDispose<List<FanPoll>>(
    (ref) => ref.watch(fanZoneProvider).polls.where((p) => p.isOpen).toList());

final fanOpenPredictionsProvider = Provider.autoDispose<List<FanPrediction>>(
    (ref) => ref.watch(fanZoneProvider).openPredictions);

final fanUpcomingEventsProvider = Provider.autoDispose<List<FanEvent>>(
    (ref) => ref.watch(fanZoneProvider).upcomingEvents);

final fanLeaderboardProvider = Provider.autoDispose<List<FanLeaderboardEntry>>(
    (ref) => ref.watch(fanZoneProvider).leaderboard);

final fanStoriesProvider =
    Provider.autoDispose<List<FanStory>>((ref) => ref.watch(fanZoneProvider).stories);

final fanCountriesProvider =
    Provider.autoDispose<List<FanCountry>>((ref) => ref.watch(fanZoneProvider).countries);

final fanFeaturedPollProvider =
    Provider.autoDispose<FanPoll?>((ref) => ref.watch(fanZoneProvider).featuredPoll);

final fanCurrentUserIdProvider =
    Provider.autoDispose<String?>((ref) => ref.watch(fanZoneProvider).myUserId);
