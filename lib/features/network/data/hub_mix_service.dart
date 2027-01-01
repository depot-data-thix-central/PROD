// lib/features/network/data/hub_mix_service.dart
// Orchestration du mix : réutilise les services EXISTANTS du dépôt + nouvelles tables hub_*.
// Chaque source est "guarded" : si une table/module manque, le flux continue (dégradation gracieuse).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/providers/news_provider.dart';
import 'package:thix_id/providers/event_provider.dart';
import 'package:thix_id/services/opportunity_service.dart';
import 'package:thix_id/services/media_service.dart';

final hubMixServiceProvider = Provider<HubMixService>((ref) => HubMixService(ref));

class HubMixSources {
  final List<HubMixItem> market, info, events, formations, opportunities, polls, videos;
  const HubMixSources({
    this.market = const [], this.info = const [], this.events = const [],
    this.formations = const [], this.opportunities = const [], this.polls = const [],
    this.videos = const [],
  });
}

class HubSearchResults {
  final List<Map<String, dynamic>> users, posts;
  final List<HubMixItem> market, info, events, videos;
  const HubSearchResults({
    this.users = const [], this.posts = const [], this.market = const [],
    this.info = const [], this.events = const [], this.videos = const [],
  });
  bool get isEmpty => users.isEmpty && posts.isEmpty && market.isEmpty && info.isEmpty && events.isEmpty && videos.isEmpty;
}

class HubMixService {
  final Ref _ref;
  HubMixService(this._ref);
  SupabaseClient get _db => Supabase.instance.client;
  String? get _uid => _db.auth.currentUser?.id;

  static const _productCols =
      'id, title, price, discount_price, currency, image_url, stock, city, brand, created_at, shop:shops(name)';

  final Map<String, Map<String, dynamic>> _extrasCache = {};

  Future<T> _try<T>(Future<T> Function() f, T fallback) async {
    try { return await f(); } catch (e) { debugPrint('[HubMix] $e'); return fallback; }
  }

  // ─── SOURCES DU MIX (parallèles) ───
  Future<HubMixSources> fetchAll() async {
    final r = await Future.wait([
      _market(), _info(), _events(), _formations(), _opportunities(), _polls(), _videos(),
    ]);
    return HubMixSources(
      market: r[0], info: r[1], events: r[2], formations: r[3],
      opportunities: r[4], polls: r[5], videos: r[6],
    );
  }

  Future<List<HubMixItem>> _market() => _try(() async {
    final rows = await _db.from('products').select(_productCols)
        .eq('status', 'active').order('created_at', ascending: false).limit(14);
    return rows.map<HubMixItem>((m) => HubMixItem.fromProduct(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<HubMixItem>> _info() => _try(() async {
    final svc = _ref.read(newsServiceProvider);
    var list = await svc.getArticles(category: 'featured', limit: 10);
    if (list.isEmpty) list = await svc.getArticles(limit: 10);
    return list.map(HubMixItem.fromNews).toList();
  }, const []);

  Future<List<HubMixItem>> _events() => _try(() async {
    final svc = _ref.read(eventServiceProvider);
    var list = await svc.getFeaturedEvents();
    if (list.isEmpty) list = await svc.getRecentEvents(limit: 10);
    return list.map(HubMixItem.fromEvent).toList();
  }, const []);

  Future<List<HubMixItem>> _formations() => _try(() async {
    final rows = await _db.from('hub_trainings').select()
        .eq('status', 'published').order('is_featured', ascending: false)
        .order('created_at', ascending: false).limit(12);
    return rows.map<HubMixItem>((m) => HubMixItem.fromTraining(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<HubMixItem>> _opportunities() => _try(() async {
    final list = await OpportunityService().listOpportunities();
    return list.where((o) => o.isPublished).take(12).map(HubMixItem.fromOpportunity).toList();
  }, const []);

  Future<List<HubMixItem>> _polls() => _try(() async {
    final rows = await _db.from('hub_polls').select()
        .eq('is_active', true).order('created_at', ascending: false).limit(4);
    return rows.map<HubMixItem>((m) => HubMixItem.fromPoll(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<HubMixItem>> _videos() => _try(() async {
    final list = await MediaService().fetchAllMedia(page: 0, limit: 16);
    return list.where((m) => m.videoUrl.isNotEmpty).map(HubMixItem.fromMedia).toList();
  }, const []);

  // ─── FAVORIS « ENREGISTRER » ───
  Future<Set<String>> fetchSavedKeys() => _try(() async {
    if (_uid == null) return <String>{};
    final rows = await _db.from('hub_saved_items').select('item_key').eq('user_id', _uid!);
    return rows.map<String>((r) => '${r['item_key']}').toSet();
  }, <String>{});

  Future<void> setSaved(HubMixItem item, bool save) async {
    final uid = _uid;
    if (uid == null) throw Exception('Non connecté');
    if (save) {
      await _db.from('hub_saved_items').upsert({
        'user_id': uid, 'item_key': item.saveKey, 'kind': item.kind.name,
        'item_id': item.id, 'snapshot': item.toJson(),
      });
    } else {
      await _db.from('hub_saved_items').delete().eq('user_id', uid).eq('item_key', item.saveKey);
    }
  }

  Future<List<HubMixItem>> fetchSavedItems() => _try(() async {
    if (_uid == null) return <HubMixItem>[];
    final rows = await _db.from('hub_saved_items').select('snapshot')
        .eq('user_id', _uid!).order('created_at', ascending: false).limit(60);
    return rows
        .map((r) => HubMixItem.fromJson(Map<String, dynamic>.from(r['snapshot'] as Map)))
        .toList();
  }, const []);

  // ─── PRÉFÉRENCES DU MIX ───
  Future<({Set<String> hidden, Set<String> muted})> fetchPrefs() => _try(() async {
    if (_uid == null) return (hidden: <String>{}, muted: <String>{});
    final row = await _db.from('hub_feed_prefs').select().eq('user_id', _uid!).maybeSingle();
    if (row == null) return (hidden: <String>{}, muted: <String>{});
    return (
      hidden: (row['hidden_ids'] as List? ?? const []).map((e) => '$e').toSet(),
      muted: (row['muted_kinds'] as List? ?? const []).map((e) => '$e').toSet(),
    );
  }, (hidden: <String>{}, muted: <String>{}));

  Future<void> persistPrefs(Set<String> hidden, Set<String> muted) => _try(() async {
    if (_uid == null) return;
    await _db.from('hub_feed_prefs').upsert({
      'user_id': _uid, 'hidden_ids': hidden.toList(), 'muted_kinds': muted.toList(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }, null);

  // ─── SONDAGES / SIGNALEMENTS ───
  Future<void> votePoll(String pollId, String optionId) async {
    final uid = _uid;
    if (uid == null) throw Exception('Non connecté');
    await _db.from('hub_poll_votes').upsert(
      {'poll_id': pollId, 'user_id': uid, 'option_id': optionId},
      onConflict: 'poll_id,user_id',
    );
  }

  Future<void> report(HubMixItem item, String reason) => _try(() async {
    if (_uid == null) return;
    await _db.from('hub_reports').insert({
      'user_id': _uid, 'item_kind': item.kind.name, 'item_id': item.id, 'reason': reason,
    });
  }, null);

  // ─── STATUT DE DISPONIBILITÉ / BADGES PROFILS ───
  Future<String?> fetchAvailability(String userId) => _try(() async {
    final row = await _db.from('profiles').select('availability_status').eq('id', userId).maybeSingle();
    return row?['availability_status'] as String?;
  }, null);

  Future<void> setAvailability(String? status) async {
    final uid = _uid;
    if (uid == null) throw Exception('Non connecté');
    await _db.from('profiles').update({'availability_status': status}).eq('id', uid);
  }

  Future<Map<String, Map<String, dynamic>>> profileExtras(List<String> ids) => _try(() async {
    final missing = ids.where((id) => !_extrasCache.containsKey(id)).toList();
    if (missing.isNotEmpty) {
      final rows = await _db.from('profiles')
          .select('id, is_verified, certification_status, availability_status')
          .inFilter('id', missing);
      for (final r in rows) { _extrasCache['${r['id']}'] = Map<String, dynamic>.from(r); }
    }
    return {for (final id in ids) if (_extrasCache[id] != null) id: _extrasCache[id]!};
  }, const {});

  // ─── RECHERCHE UNIFIÉE INTELLIGENTE ───
  Future<HubSearchResults> search(String q) async {
    final query = q.trim();
    if (query.length < 2) return const HubSearchResults();
    final net = _ref.read(networkServiceProvider);
    final fUsers = _try(() => net.searchUsers(query), const <Map<String, dynamic>>[]);
    final fPosts = _try(() => net.searchPosts(query), const <Map<String, dynamic>>[]);
    final fInfo = _try(() async => (await _ref.read(newsServiceProvider).searchArticles(query))
        .take(6).map(HubMixItem.fromNews).toList(), const <HubMixItem>[]);
    final fEvents = _try(() async => (await _ref.read(eventServiceProvider).searchEvents(query))
        .take(6).map(HubMixItem.fromEvent).toList(), const <HubMixItem>[]);
    final fMarket = _try(() async {
      final rows = await _db.from('products').select(_productCols)
          .eq('status', 'active').ilike('title', '%$query%').limit(6);
      return rows.map<HubMixItem>((m) => HubMixItem.fromProduct(Map<String, dynamic>.from(m))).toList();
    }, const <HubMixItem>[]);
    final fVideos = _try(() async {
      final rows = await _db.from('media_content')
          .select('id, title, cover_url, video_url, type, view_count, created_at')
          .ilike('title', '%$query%').limit(6);
      return rows.map<HubMixItem>((m) => HubMixItem.fromMediaRow(Map<String, dynamic>.from(m))).toList();
    }, const <HubMixItem>[]);
    return HubSearchResults(
      users: await fUsers, posts: await fPosts, market: await fMarket,
      info: await fInfo, events: await fEvents, videos: await fVideos,
    );
  }
}
