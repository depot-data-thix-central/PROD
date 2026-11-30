// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/fanzone_provider.dart
// 🎉 PROVIDER FAN ZONE — contenu ADMIN + votes USERS
// ─ Charge posts/sondages/pronostics/événements/classement/stories/pays
//   depuis Supabase (tables fan_*) ; seed démo si dashboard vide
// ─ Votes : optimistes + anti double-vote (Hive) + upsert Supabase
// ─ Aucun contenu créé côté user : uniquement vote / like / inscription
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
    try {
      final box = await _box();
      final posts = <FanPost>[];
      final polls = <FanPoll>[];
      final predictions = <FanPrediction>[];
      final events = <FanEvent>[];
      var leaderboard = <FanLeaderboardEntry>[];
      var stories = <FanStory>[];
      var countries = <FanCountry>[];

      final client = _client();
      if (client != null) {
        // ─── Posts ───
        final rows = await client
            .from('fan_posts')
            .select('*')
            .order('created_at', ascending: false)
            .limit(30);
        for (final r in rows) {
          final p = FanPost.tryFromJson(Map<String, dynamic>.from(r as Map));
          if (p != null) {
            posts.add(p.copyWith(
                likedByMe: box.get('l:post:${p.id}') == '1'));
          }
        }
        // ─── Sondages ───
        final pollRows = await client
            .from('fan_polls')
            .select('*, options:fan_poll_options(*)')
            .order('created_at', ascending: false);
        for (final r in pollRows) {
          final m = Map<String, dynamic>.from(r as Map);
          m['options'] = (m['options'] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [];
          final p = FanPoll.tryFromJson(m);
          if (p != null) {
            polls.add(p.copyWith(
                votedOptionId: box.get('v:poll:${p.id}') as String?));
          }
        }
        // ─── Pronostics ───
        final predRows = await client
            .from('fan_predictions')
            .select('*, options:fan_prediction_options(*)')
            .order('ends_at', ascending: true);
        for (final r in predRows) {
          final m = Map<String, dynamic>.from(r as Map);
          m['options'] = (m['options'] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [];
          final p = FanPrediction.tryFromJson(m);
          if (p != null) {
            predictions.add(p.copyWith(
                votedOptionId: box.get('v:pred:${p.id}') as String?));
          }
        }
        // ─── Événements ───
        final evtRows = await client
            .from('fan_events')
            .select('*')
            .order('starts_at', ascending: true);
        for (final r in evtRows) {
          final e = FanEvent.tryFromJson(Map<String, dynamic>.from(r as Map));
          if (e != null) {
            events.add(e.copyWith(
                registeredByMe: box.get('r:evt:${e.id}') == '1'));
          }
        }
        // ─── Classement / stories / pays ───
        final lbRows = await client
            .from('fan_leaderboard')
            .select('*')
            .order('points', ascending: false)
            .limit(10);
        leaderboard = lbRows
            .map((r) =>
                FanLeaderboardEntry.tryFromJson(Map<String, dynamic>.from(r as Map)))
            .whereType<FanLeaderboardEntry>()
            .toList();
        final stRows =
            await client.from('fan_stories').select('*').limit(12);
        stories = stRows
            .map((r) => FanStory.tryFromJson(Map<String, dynamic>.from(r as Map)))
            .whereType<FanStory>()
            .toList();
        final ctRows = await client.from('fan_countries').select('*');
        countries = ctRows
            .map((r) =>
                FanCountry.tryFromJson(Map<String, dynamic>.from(r as Map)))
            .whereType<FanCountry>()
            .toList();
      }

      // ─── Seed démo (dashboard vide) : identique à la maquette ───
      if (posts.isEmpty && polls.isEmpty && predictions.isEmpty) {
        final seed = _seedState(box);
        state = seed.copyWith(
            isLoading: false, lastUpdated: DateTime.now());
        return;
      }

      state = state.copyWith(
        posts: posts,
        polls: polls,
        predictions: predictions,
        events: events,
        leaderboard: leaderboard.isEmpty
            ? _seedLeaderboard()
            : leaderboard,
        stories: stories.isEmpty ? _seedStories() : stories,
        countries: countries.isEmpty ? _seedCountries() : countries,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      dev.log('fanzone refresh: $e', name: 'afcon.fanzone');
      // Fallback démo hors-ligne
      state = _seedState(await _box())
          .copyWith(isLoading: false, errorMessage: null);
    }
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
  // 🗳️ ACTIONS USER (vote / like / inscription) — optimistes + Hive
  // ═══════════════════════════════════════════════════════════════════════

  /// Vote sondage. Retourne false si déjà voté ou sondage fermé.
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
                      .map((o) => o.id == optionId
                          ? FanVoteOption(
                              id: o.id,
                              label: o.label,
                              votes: o.votes + 1,
                              flag: o.flag)
                          : o)
                      .toList(),
                  votedOptionId: optionId,
                )
              : p)
          .toList(),
    );
    unawaited(_remoteVote('fan_poll_votes', pollId, optionId));
    return true;
  }

  /// Vote pronostic. Retourne false si déjà voté ou fermé.
  Future<bool> votePrediction(String predId, String optionId) async {
    final pred =
        state.predictions.where((p) => p.id == predId).firstOrNull;
    if (pred == null || !pred.isOpen || pred.hasVoted) return false;

    final box = await _box();
    await box.put('v:pred:$predId', optionId);

    state = state.copyWith(
      predictions: state.predictions
          .map((p) => p.id == predId
              ? p.copyWith(
                  options: p.options
                      .map((o) => o.id == optionId
                          ? FanVoteOption(
                              id: o.id,
                              label: o.label,
                              votes: o.votes + 1,
                              flag: o.flag)
                          : o)
                      .toList(),
                  votedOptionId: optionId,
                )
              : p)
          .toList(),
    );
    unawaited(_remoteVote('fan_prediction_votes', predId, optionId));
    return true;
  }

  /// Inscription / désinscription à un événement.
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
                  registeredCount:
                      e.registeredCount + (registering ? 1 : -1),
                  registeredByMe: registering,
                )
              : e)
          .toList(),
    );

    try {
      final client = _client();
      if (client != null) {
        if (registering) {
          await client.from('fan_event_registrations').upsert({
            'event_id': eventId,
            'created_at': DateTime.now().toIso8601String(),
          });
        } else {
          await client
              .from('fan_event_registrations')
              .delete()
              .eq('event_id', eventId);
        }
      }
    } catch (e) {
      dev.log('event registration: $e', name: 'afcon.fanzone');
    }
    return true;
  }

  /// Like / unlike un post (toggle).
  Future<void> toggleLike(String postId) async {
    final post = state.posts.where((p) => p.id == postId).firstOrNull;
    if (post == null) return;
    final liking = !post.likedByMe;

    final box = await _box();
    if (liking) {
      await box.put('l:post:$postId', '1');
    } else {
      await box.delete('l:post:$postId');
    }

    state = state.copyWith(
      posts: state.posts
          .map((p) => p.id == postId
              ? p.copyWith(
                  likes: p.likes + (liking ? 1 : -1), likedByMe: liking)
              : p)
          .toList(),
    );

    try {
      final client = _client();
      if (client != null) {
        await client.rpc('fan_toggle_like',
            params: {'post_id': postId, 'liking': liking});
      }
    } catch (e) {
      dev.log('post like: $e', name: 'afcon.fanzone');
    }
  }

  Future<void> _remoteVote(String table, String targetId, String optionId) async {
    try {
      final client = _client();
      if (client == null) return;
      await client.from(table).upsert({
        'target_id': targetId,
        'option_id': optionId,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      dev.log('remote vote ($table): $e', name: 'afcon.fanzone');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🌱 SEED DÉMO (identique maquette — remplacé dès que l'admin publie)
  // ═══════════════════════════════════════════════════════════════════════

  FanZoneState _seedState(Box<String> box) => FanZoneState(
        posts: [
          FanPost(
            id: 'seed_post_1',
            author: const FanUser(
                id: 'u_amina',
                name: 'Aminafoot',
                verified: true,
                countryIso: 'KE'),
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
            author: const FanUser(
                id: 'u_passion',
                name: 'FootPassion',
                verified: true,
                countryIso: 'TZ'),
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
        FanLeaderboardEntry(
            rank: 1,
            user: FanUser(
                id: 'u_fc', name: 'FootChampion', points: 12500)),
        FanLeaderboardEntry(
            rank: 2,
            user: FanUser(id: 'u_ce', name: 'CANExpert', points: 11200)),
        FanLeaderboardEntry(
            rank: 3,
            user: FanUser(id: 'u_fd', name: 'FanaDeFoot', points: 10800)),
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

/// Sélecteurs fins pour rebuilds minimaux.
final fanOpenPollsProvider = Provider.autoDispose<List<FanPoll>>(
    (ref) => ref.watch(fanZoneProvider).polls.where((p) => p.isOpen).toList());

final fanOpenPredictionsProvider =
    Provider.autoDispose<List<FanPrediction>>(
        (ref) => ref.watch(fanZoneProvider).openPredictions);

final fanUpcomingEventsProvider = Provider.autoDispose<List<FanEvent>>(
    (ref) => ref.watch(fanZoneProvider).upcomingEvents);
