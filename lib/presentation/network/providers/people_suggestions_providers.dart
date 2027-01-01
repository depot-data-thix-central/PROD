// lib/presentation/network/providers/people_suggestions_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/features/network/data/network_service_provider.dart';

/// Talents = profils avec métier renseigné, non suivis, triés par audience.
final talentSuggestionsProvider =
    FutureProvider.autoDispose<List<NetworkConnection>>((ref) async {
  final supa = ref.read(supabaseClientProvider);
  final me = supa.auth.currentUser?.id ?? '';
  if (me.isEmpty) return const [];

  final following = await supa.from('follows').select('following_id').eq('follower_id', me);
  final excluded = <String>{me, for (final r in (following as List)) '${r['following_id']}'};

  final res = await supa
      .from('profiles')
      .select('id, display_name, photo_url, avatar_url, profession, followers_count')
      .not('profession', 'is', null)
      .neq('profession', '')
      .order('followers_count', ascending: false, nullsFirst: false)
      .limit(40);

  final list = (res as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .where((p) => !excluded.contains('${p['id']}'))
      .take(24)
      .map((p) => NetworkConnection(
            id: '${p['id']}',
            name: '${p['display_name'] ?? 'Utilisateur'}',
            avatar: (p['avatar_url'] ?? p['photo_url']) as String?,
            title: '${p['profession'] ?? 'Membre THIX'}',
            mutualConnections: 0,
          ))
      .toList();
  list.shuffle(); // variété, comme le Radar
  return list;
});
