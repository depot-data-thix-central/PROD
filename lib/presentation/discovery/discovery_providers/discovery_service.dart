// Sources RÉELLES uniquement. Chaque requête est guarded : si la table
// n'existe pas encore, la section affiche son état vide — jamais de crash,
// jamais de donnée fictive.
// Sources RÉELLES uniquement. Chaque requête est guarded.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';
import 'package:thix_id/services/chat/connection_service.dart';
import 'package:thix_id/services/opportunity_service.dart';
import 'package:thix_id/models/opportunity_item.dart'; // ✅ AJOUT — type utilisé par _oppCache/_opps()
import '../discovery_models/discovery_item.dart';
import 'package:thix_id/models/network_connection.dart';

final discoveryConnectionServiceProvider = Provider<ConnectionService>((ref) => ConnectionService());

final discoveryServiceProvider = Provider<DiscoveryService>((ref) => DiscoveryService(ref));

class DiscoveryService {
  final Ref _ref;
  DiscoveryService(this._ref);
  SupabaseClient get _db => Supabase.instance.client;
  String get _uid => _db.auth.currentUser?.id ?? '';

  /// ✅ Colonnes profil standard utilisées par toutes les requêtes Discovery.
  /// ⚠️ Doit correspondre aux colonnes réellement présentes dans ta table `profiles`.
  /// ⚠️ `created_at` n'est PAS inclus ici car ajouté explicitement dans `_newMembers`
  ///    (sinon PostgREST renverrait une erreur de colonne dupliquée).
  static const String _profileCols =
      'id, display_name, avatar_url, bio, city, country, is_verified, profession';

  Future<T> _try<T>(Future<T> Function() f, T fb) async {
    try { return await f(); } catch (e) { debugPrint('[Discovery] $e'); return fb; }
  }

  // Cache opportunités partagé (évite 2 requêtes pour program+competition)
  static List<OpportunityItem>? _oppCache;
  static DateTime? _oppAt;
  Future<List<OpportunityItem>> _opps() async {
    if (_oppCache != null && DateTime.now().difference(_oppAt!) < const Duration(minutes: 5)) return _oppCache!;
    final l = await OpportunityService().listOpportunities();
    _oppCache = l; _oppAt = DateTime.now();
    return l;
  }

  static const _programKw = ['bourse', 'scholarship', 'program', 'programme', 'incub', 'accélér', 'acceler', 'leadership', 'exchange', 'échange', 'fellowship', 'grant'];
  static const _competKw = ['concours', 'competition', 'compét', 'hackathon', 'challenge', 'prix', 'award', 'contest', 'défi'];

  bool _match(String cat, List<String> kws) {
    final c = cat.toLowerCase();
    return kws.any(c.contains);
  }

  // ─── Fetch par module (paginé) ───
  Future<List<DiscoveryItem>> fetch(DiscoveryKind kind, {int page = 0, int pageSize = 10, String filter = '', String? localCity}) async {
    switch (kind) {
      case DiscoveryKind.people: return _people(pageSize);
      case DiscoveryKind.talent: return _talents(page, pageSize, filter);
      case DiscoveryKind.newMember: return _newMembers(pageSize);
      case DiscoveryKind.learning: return _learning(page, pageSize);
      case DiscoveryKind.program:
      case DiscoveryKind.competition: return _fromOpps(kind);
      case DiscoveryKind.question: return _questions(page, pageSize, filter);
      case DiscoveryKind.mentor: return _mentors(page, pageSize);
      default: return _items(kind, page, pageSize, localCity: kind == DiscoveryKind.local ? localCity : null);
    }
  }

  Future<List<DiscoveryItem>> _people(int limit) => _try(() async {
    if (_uid.isEmpty) return <DiscoveryItem>[];
    final net = _ref.read(networkServiceProvider);
    final connected = await net.getMyConnectionIds();
    // Demandes envoyées en attente (guarded : table peut varier)
    final sent = await _try(() async {
      final rows = await _db.from('connection_requests')
          .select('id, receiver_id').eq('sender_id', _uid).eq('status', 'pending');
      return {for (final r in rows) '${r['receiver_id']}': '${r['id']}'};
    }, <String, String>{});

    // 1) Source principale : RPC suggestions (amis communs réels)
    final sugg = await _try(() => net.getSuggestedConnections(limit: limit + 6), const <NetworkConnection>[]);

    // 2) Fallback si RPC vide/indisponible : profils récents (jamais soi, jamais déjà connectés)
    var fallback = <DiscoveryItem>[];
    if (sugg.isEmpty) {
      fallback = await _try(() async {
        final rows = await _db.from('profiles').select(_profileCols)
            .neq('id', _uid).order('created_at', ascending: false).limit(limit + 10);
        return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromProfile(Map<String, dynamic>.from(m), DiscoveryKind.people)).toList();
      }, const <DiscoveryItem>[]);
      if (fallback.isEmpty) { // created_at absent sur profiles → requête sans order
        fallback = await _try(() async {
          final rows = await _db.from('profiles').select(_profileCols).neq('id', _uid).limit(limit + 10);
          return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromProfile(Map<String, dynamic>.from(m), DiscoveryKind.people)).toList();
        }, const <DiscoveryItem>[]);
      }
    }

    final merged = <DiscoveryItem>[
      ...sugg
          .where((c) => c.id.isNotEmpty && c.id != _uid && !connected.contains(c.id))
          .map((c) => DiscoveryItem.fromConnection(c,
              connStatus: sent.containsKey(c.id) ? 'pendingSent' : 'none',
              requestId: sent[c.id])),
      ...fallback.where((it) => it.id != _uid && !connected.contains(it.id)),
    ];
    final seen = <String>{};
    return merged.where((it) => seen.add(it.id)).take(limit).toList();
  }, const []);

  Future<List<DiscoveryItem>> _talents(int page, int size, String filter) => _try(() async {
    var q = _db.from('profiles').select(_profileCols)
        .neq('id', _uid).not('profession', 'is', null);
    if (filter.isNotEmpty) q = q.ilike('profession', '%$filter%');
    var rows = await q.range(page * size, page * size + size - 1);
    // Fallback page 0 sans filtre : tous profils (évite section vide)
    if (rows.isEmpty && filter.isEmpty && page == 0) {
      rows = await _db.from('profiles').select(_profileCols).neq('id', _uid).limit(size);
    }
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromProfile(Map<String, dynamic>.from(m), DiscoveryKind.talent)).toList();
  }, const []);

  Future<List<DiscoveryItem>> _newMembers(int limit) => _try(() async {
    // created_at non confirmé sur profiles → guarded : état vide si absent.
    final rows = await _db.from('profiles').select('$_profileCols, created_at')
        .neq('id', _uid).order('created_at', ascending: false).limit(limit);
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromProfile(Map<String, dynamic>.from(m), DiscoveryKind.newMember)).toList();
  }, const []);

  Future<List<DiscoveryItem>> _learning(int page, int size) => _try(() async {
    final rows = await _db.from('hub_trainings').select()
        .eq('status', 'published')
        .or('deadline.is.null,deadline.gte.${DateTime.now().toIso8601String()}')
        .order('is_featured', ascending: false).order('created_at', ascending: false)
        .range(page * size, page * size + size - 1);
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromTraining(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<DiscoveryItem>> _fromOpps(DiscoveryKind kind) => _try(() async {
    final all = await _opps();
    final kws = kind == DiscoveryKind.program ? _programKw : _competKw;
    return all.where((o) => o.isPublished && _match(o.category, kws))
        .take(10).map((o) => DiscoveryItem.fromOpportunity(o, kind)).toList();
  }, const []);

  Future<List<DiscoveryItem>> _mentors(int page, int size) => _try(() async {
    final rows = await _db.from('discovery_items')
        .select('*, profile:profiles!discovery_items_target_user_id_fkey(id, display_name, avatar_url, is_verified)')
        .eq('kind', 'mentor').eq('status', 'published').eq('visibility', 'public')
        .order('is_featured', ascending: false).order('created_at', ascending: false)
        .range(page * size, page * size + size - 1);
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromRow(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<DiscoveryItem>> _items(DiscoveryKind kind, int page, int size, {String? localCity}) => _try(() async {
    if (kind == DiscoveryKind.local && (localCity == null || localCity.isEmpty)) return <DiscoveryItem>[];
    var q = _db.from('discovery_items').select()
        .eq('status', 'published').eq('visibility', 'public')
        .or('deadline.is.null,deadline.gte.${DateTime.now().toIso8601String()}');
    if (kind == DiscoveryKind.local) {
      q = q.inFilter('kind', ['mission', 'partnership', 'deal', 'project', 'local']).ilike('city', '%$localCity%');
    } else {
      q = q.eq('kind', kind.name);
    }
    final rows = await q.order('is_featured', ascending: false).order('created_at', ascending: false)
        .range(page * size, page * size + size - 1);
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromRow(Map<String, dynamic>.from(m))).toList();
  }, const []);

  Future<List<DiscoveryItem>> _questions(int page, int size, String filter) => _try(() async {
    var q = _db.from('discovery_questions')
        .select('*, profile:profiles!discovery_questions_user_id_fkey(id, display_name, avatar_url)')
        .eq('status', 'published');
    if (filter == 'unanswered') q = q.eq('answer_count', 0);
    final rows = await q.order('answer_count', ascending: false).order('created_at', ascending: false)
        .range(page * size, page * size + size - 1);
    return rows.map<DiscoveryItem>((m) => DiscoveryItem.fromQuestion(Map<String, dynamic>.from(m))).toList();
  }, const []);

  // ─── Actions RÉELLES (succès = confirmation serveur uniquement) ───
  Future<bool> connect(DiscoveryItem item) async {
    if (_uid.isEmpty || item.userId == null) return false;
    return _try(() => _ref.read(discoveryConnectionServiceProvider)
        .sendRequest(senderId: _uid, receiverId: item.userId!), false);
  }

  Future<bool> cancelConnect(DiscoveryItem item) async {
    if (item.connRequestId == null) return false;
    return _try(() => _ref.read(discoveryConnectionServiceProvider)
        .cancelRequest(item.connRequestId!, _uid), false);
  }

  Future<bool> participate(DiscoveryItem item, {required String type, String? message}) async {
    if (_uid.isEmpty) return false;
    return _try(() async {
      await _db.from('discovery_participations').insert({
        'user_id': _uid, 'item_kind': item.kind.name, 'item_id': item.id,
        'type': type, 'target_user_id': item.userId,
        'message': (message ?? '').trim().isEmpty ? null : message!.trim(),
      });
      return true; // ← SEULEMENT après confirmation serveur
    }, false);
  }

  Future<Set<String>> myParticipationKeys() => _try(() async {
    if (_uid.isEmpty) return <String>{};
    final rows = await _db.from('discovery_participations').select('item_kind, item_id').eq('user_id', _uid);
    return rows.map<String>((r) => 'dsc:${r['item_kind']}:${r['item_id']}').toSet();
  }, <String>{});

  Future<bool> askQuestion({required String title, String? body, String? sector, String? language}) => _try(() async {
    if (_uid.isEmpty || title.trim().length < 5) return false;
    await _db.from('discovery_questions').insert({
      'user_id': _uid, 'title': title.trim(), 'body': body?.trim(),
      'sector': sector, 'language': language ?? 'fr',
    });
    return true;
  }, false);

  Future<bool> answerQuestion(String questionId, String body) => _try(() async {
    if (_uid.isEmpty || body.trim().length < 2) return false;
    await _db.from('discovery_answers').insert({'question_id': questionId, 'user_id': _uid, 'body': body.trim()});
    return true;
  }, false);

  Future<List<Map<String, dynamic>>> fetchAnswers(String questionId) => _try(() async {
    final rows = await _db.from('discovery_answers')
        .select('*, profile:profiles!discovery_answers_user_id_fkey(id, display_name, avatar_url, is_verified)')
        .eq('question_id', questionId).order('is_useful', ascending: false).order('created_at').limit(50);
    return List<Map<String, dynamic>>.from(rows.map((e) => Map<String, dynamic>.from(e)));
  }, const []);

  Future<void> markUseful(String answerId, bool v) => _try(() async {
    await _db.from('discovery_answers').update({'is_useful': v}).eq('id', answerId);
  }, null);

  // Mentorat : demandes reçues + acceptation par le mentor
  Future<List<Map<String, dynamic>>> mentorRequestsReceived() => _try(() async {
    if (_uid.isEmpty) return const [];
    final rows = await _db.from('discovery_participations')
        .select('*, applicant:profiles!discovery_participations_user_id_fkey(id, display_name, avatar_url)')
        .eq('target_user_id', _uid).eq('type', 'mentor_request').eq('status', 'pending')
        .order('created_at', ascending: false).limit(20);
    return List<Map<String, dynamic>>.from(rows.map((e) => Map<String, dynamic>.from(e)));
  }, const []);

  Future<bool> respondMentorRequest(String id, bool accept) => _try(() async {
    await _db.from('discovery_participations')
        .update({'status': accept ? 'accepted' : 'declined', 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', id).eq('target_user_id', _uid);
    return true;
  }, false);

  // ─── Favoris (réutilise hub_saved_items — kind 'discovery') ───
  Future<Set<String>> savedKeys() => _try(() async {
    if (_uid.isEmpty) return <String>{};
    final rows = await _db.from('hub_saved_items').select('item_key').eq('user_id', _uid).eq('kind', 'discovery');
    return rows.map<String>((r) => '${r['item_key']}').toSet();
  }, <String>{});

  Future<void> setSaved(DiscoveryItem item, bool save) async {
    if (_uid.isEmpty) throw Exception('Non connecté');
    if (save) {
      await _db.from('hub_saved_items').upsert({
        'user_id': _uid, 'item_key': item.saveKey, 'kind': 'discovery',
        'item_id': item.id, 'snapshot': item.toJson(),
      });
    } else {
      await _db.from('hub_saved_items').delete().eq('user_id', _uid).eq('item_key', item.saveKey);
    }
  }

  // ─── Signaux de recommandation + signalement (réutilise hub_reports) ───
  void record(DiscoveryKind kind, String key, String action) {
    if (_uid.isEmpty) return;
    _db.from('discovery_actions').insert({'user_id': _uid, 'kind': kind.name, 'item_key': key, 'action': action})
        .then((_) {}, onError: (e) => debugPrint('[Discovery] record: $e'));
  }

  Future<Map<String, int>> actionCounts() => _try(() async {
    if (_uid.isEmpty) return const {};
    final rows = await _db.from('discovery_actions').select('kind').eq('user_id', _uid)
        .order('created_at', ascending: false).limit(300);
    final m = <String, int>{};
    for (final r in rows) { final k = '${r['kind']}'; m[k] = (m[k] ?? 0) + 1; }
    return m;
  }, const {});

  Future<void> report(DiscoveryItem item, String reason) => _try(() async {
    if (_uid.isEmpty) return;
    await _db.from('hub_reports').insert({'user_id': _uid, 'item_kind': 'discovery:${item.kind.name}', 'item_id': item.id, 'reason': reason});
  }, null);
}
