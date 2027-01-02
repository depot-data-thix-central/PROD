// lib/presentation/network/providers/hub_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/models/hub_external_data.dart';
import 'package:thix_id/services/hub_external_apis_service.dart';
import 'package:thix_id/services/document_service.dart';
import 'package:thix_id/presentation/thix_money/services/wallet_service.dart';
import 'package:thix_id/presentation/mon_pays/services/authorities_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final hubExternalApisServiceProvider = Provider<HubExternalApisService>((ref) {
  return HubExternalApisService();
});

final hubMatchesProvider =
    FutureProvider.autoDispose<List<HubMatch>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchTodayMatches();
  } catch (_) {
    return const [];
  }
});

final hubExchangeProvider =
    FutureProvider.autoDispose.family<HubExchangeRate?, String>((ref, base) async {
  try {
    return await ref
        .watch(hubExternalApisServiceProvider)
        .fetchExchange(base: base);
  } catch (_) {
    return null;
  }
});

final hubEarthquakesProvider =
    FutureProvider.autoDispose<List<HubEarthquake>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEarthquakes();
  } catch (_) {
    return const [];
  }
});

final hubEconomyProvider =
    FutureProvider.autoDispose.family<List<HubEconomyIndicator>, String>(
        (ref, code) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEconomy(code);
  } catch (_) {
    return const [];
  }
});

final hubEphemerisProvider =
    FutureProvider.autoDispose<HubEphemeris?>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEphemeris();
  } catch (_) {
    return null;
  }
});

final hubNasaApodProvider =
    FutureProvider.autoDispose<HubNasaApod?>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchNasaApod();
  } catch (_) {
    return null;
  }
});

final hubTrendingMediaProvider =
    FutureProvider.autoDispose<List<HubMediaItem>>((ref) async {
  try {
    return await ref
        .watch(hubExternalApisServiceProvider)
        .fetchTrendingMedia();
  } catch (_) {
    return const [];
  }
});

final hubRecipeProvider =
    FutureProvider.autoDispose<HubExternalCard?>((ref) async {
  try {
    return await ref
        .watch(hubExternalApisServiceProvider)
        .fetchRecipeOfTheDay();
  } catch (_) {
    return null;
  }
});

final hubUserLocationProvider =
    FutureProvider<({double lat, double lng, String city})>((ref) async {
  try {
    final loc =
        await ref.watch(hubExternalApisServiceProvider).fetchIpLocation();
    if (loc != null) return (lat: loc.lat, lng: loc.lng, city: loc.city);
  } catch (_) {}
  return (lat: -4.325, lng: 15.322, city: 'Kinshasa');
});

final hubExternalSnapshotProvider =
    FutureProvider.autoDispose<HubExternalSnapshot>((ref) async {
  final svc = ref.watch(hubExternalApisServiceProvider);
  final loc = await ref.watch(hubUserLocationProvider.future);
  try {
    return await svc.fetchSnapshot(userLat: loc.lat, userLng: loc.lng);
  } catch (_) {
    return HubExternalSnapshot(fetchedAt: DateTime.now());
  }
});

final hubOpportunitiesProvider =
    FutureProvider.autoDispose<List<HubOpportunity>>((ref) async {
  try {
    return await ref
        .watch(hubExternalApisServiceProvider)
        .fetchOpportunities();
  } catch (_) {
    return const [];
  }
});

final hubUrgentOpportunitiesProvider =
    Provider.autoDispose<List<HubOpportunity>>((ref) {
  final all = ref.watch(hubOpportunitiesProvider).valueOrNull ?? [];
  return all.where((o) => o.isUrgent).toList();
});

// ═══════════════════════════════════════════════════════════════════════════
// Services internes (Vault, Wallet, Authorities, Thidia)
// ═══════════════════════════════════════════════════════════════════════════

class MixVaultStats {
  final int total, sealed, public;
  final double ko;
  const MixVaultStats(this.total, this.sealed, this.public, this.ko);
}

final mixVaultStatsProvider =
    FutureProvider.autoDispose<MixVaultStats?>((ref) async {
  try {
    final uid = Supabase.instance.client.auth.currentUser?.id ?? '';
    if (uid.isEmpty) return null;
    final docs = await DocumentService(client: Supabase.instance.client)
        .fetchDocuments(uid, limit: 100);
    var sealed = 0, public = 0;
    double bytes = 0;
    for (final d in docs) {
      final s = '${d['status'] ?? ''}'.toLowerCase();
      if (s.contains('sealed') ||
          s.contains('sign') ||
          s.contains('scell') ||
          s == 'verified') sealed++;
      if (d['is_public'] == true) public++;
      bytes += ((d['size_bytes'] as num?) ?? 0).toDouble();
    }
    return MixVaultStats(docs.length, sealed, public, bytes / 1024);
  } catch (_) {
    return null;
  }
});

final mixWalletProvider = FutureProvider.autoDispose((ref) async {
  try {
    return await WalletService().getWallet();
  } catch (_) {
    return null;
  }
});

final mixAuthoritiesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  try {
    final service = AuthoritiesService();
    final authorities = await service.getActiveAuthorities();
    return authorities.map((a) {
      return <String, dynamic>{
        'id': a.id,
        'name': a.name,
        'title': a.title,
        'image_url': a.imageUrl,
        // 'country': a.country, // ❌ Authority n'a pas ce champ
      };
    }).toList();
  } catch (_) {
    return const [];
  }
});

final mixThidiaVideosProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  try {
    final res = await Supabase.instance.client
        .from('media_content')
        .select('id, title, cover_url, video_url, type, view_count, created_at')
        .order('view_count', ascending: false, nullsFirst: false)
        .limit(14);
    return (res as List)
        .cast<Map<String, dynamic>>()
        .where((m) => '${m['video_url'] ?? ''}'.isNotEmpty)
        .take(10)
        .toList();
  } catch (_) {
    return const [];
  }
});
