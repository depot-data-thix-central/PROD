// lib/presentation/network/providers/people_suggestions_providers.dart
// Suggestions « personnes » : talents (métiers) + amis (avec fallback si RPC vide).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';

Future<List<NetworkConnection>> _profilesSuggestions(Ref ref,
    {required bool withProfession, int limit = 30}) async {
  final supa = ref.read(supabaseClientProvider);
  final me = supa.auth.currentUser?.id ?? '';
  if (me.isEmpty) return const [];
  final following =
      await supa.from('follows').select('following_id').eq('follower_id', me);
  final excluded = <String>{
    me,
    for (final r in (following as List)) '${r['following_id']}'
  };
  var q = supa
      .from('profiles')
      .select('id, display_name, photo_url, avatar_url, profession, followers_count');
  final res = await q
      .order('followers_count', ascending: false, nullsFirst: false)
      .limit(80);
  final list = (res as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .where((p) => !excluded.contains('${p['id']}'))
      .where((p) => !withProfession ||
          ('${p['profession'] ?? ''}'.trim().isNotEmpty))
      .take(limit)
      .map((p) => NetworkConnection(
            id: '${p['id']}',
            name: '${p['display_name'] ?? 'Utilisateur'}',
            avatar: (p['avatar_url'] ?? p['photo_url']) as String?,
            title: '${p['profession'] ?? 'Membre THIX'}',
            mutualConnections: 0,
          ))
      .toList();
  list.shuffle();
  return list;
}

/// Talents = profils avec métier renseigné, non suivis.
final talentSuggestionsProvider =
    FutureProvider.autoDispose<List<NetworkConnection>>((ref) async {
  try {
    return await _profilesSuggestions(ref, withProfession: true, limit: 24);
  } catch (_) {
    return const [];
  }
});

/// ✅ Amis = RPC get_suggested_connections ; si vide → fallback profils.
/// La bande « Suggestions d'amis » n'est donc plus jamais invisible.
final friendSuggestionsProvider =
    FutureProvider.autoDispose<List<NetworkConnection>>((ref) async {
  try {
    final rpc = await ref
        .read(networkServiceProvider)
        .getSuggestedConnections(limit: 30);
    if (rpc.isNotEmpty) return rpc;
  } catch (_) {}
  try {
    return await _profilesSuggestions(ref, withProfession: false, limit: 24);
  } catch (_) {
    return const [];
  }
});
