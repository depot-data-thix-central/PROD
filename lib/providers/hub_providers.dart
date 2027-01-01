// lib/providers/hub_providers.dart
// Tous les providers Riverpod pour opportunités B2B + APIs externes + services
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hub_models.dart';
import '../models/hub_opportunity.dart';
import '../presentation/thix_money/models/wallet_model.dart';
import '../services/hub_services.dart';
import '../services/hub_external_apis_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SERVICES
// ═══════════════════════════════════════════════════════════════════════════
final hubWalletServiceProvider = Provider<HubWalletService>((ref) => HubWalletService());
final hubAuthoritiesServiceProvider = Provider<HubAuthoritiesService>((ref) => HubAuthoritiesService());
final hubThidiaServiceProvider = Provider<HubThidiaService>((ref) => HubThidiaService());
final hubDocumentServiceProvider = Provider<HubDocumentService>((ref) => HubDocumentService());
final hubExternalApisServiceProvider = Provider<HubExternalApisService>((ref) => HubExternalApisService());

// ═══════════════════════════════════════════════════════════════════════════
// WALLET
// ═══════════════════════════════════════════════════════════════════════════
final mixWalletProvider = FutureProvider.autoDispose<WalletModel?>((ref) async {
  try {
    return await ref.watch(hubWalletServiceProvider).getWallet();
  } catch (_) {
    return null;
  }
});

// ═══════════════════════════════════════════════════════════════════════════
// AUTHORITIES
// ═══════════════════════════════════════════════════════════════════════════
final mixAuthoritiesProvider = FutureProvider.autoDispose<List<Authority>>((ref) async {
  try {
    return await ref.watch(hubAuthoritiesServiceProvider).fetchActiveAuthorities();
  } catch (_) {
    return const [];
  }
});

// ═══════════════════════════════════════════════════════════════════════════
// THIDIA VIDEOS
// ═══════════════════════════════════════════════════════════════════════════
final mixThidiaVideosProvider = FutureProvider.autoDispose<List<ThidiaVideo>>((ref) async {
  try {
    return await ref.watch(hubThidiaServiceProvider).fetchTrendingVideos(limit: 10);
  } catch (_) {
    return const [];
  }
});

// ═══════════════════════════════════════════════════════════════════════════
// VAULT STATS
// ═══════════════════════════════════════════════════════════════════════════
class MixVaultStats {
  final int total, sealed, public;
  final double ko;
  const MixVaultStats(this.total, this.sealed, this.public, this.ko);
}

final mixVaultStatsProvider = FutureProvider.autoDispose<MixVaultStats?>((ref) async {
  try {
    final docs = await ref.watch(hubDocumentServiceProvider).fetchDocuments();
    var sealed = 0, public = 0;
    double bytes = 0;
    for (final d in docs) {
      final s = '${d['status'] ?? ''}'.toLowerCase();
      if (s.contains('sealed') || s.contains('sign') || s == 'verified') sealed++;
      if (d['is_public'] == true) public++;
      bytes += ((d['size_bytes'] as num?) ?? 0).toDouble();
    }
    return MixVaultStats(docs.length, sealed, public, bytes / 1024);
  } catch (_) {
    return null;
  }
});

// ═══════════════════════════════════════════════════════════════════════════
// OPPORTUNITÉS B2B
// ═══════════════════════════════════════════════════════════════════════════
final hubOpportunitiesProvider = FutureProvider.autoDispose<List<HubOpportunity>>((ref) async {
  return await ref.watch(hubExternalApisServiceProvider).fetchOpportunities();
});

final hubUrgentOpportunitiesProvider = Provider.autoDispose<List<HubOpportunity>>((ref) {
  final all = ref.watch(hubOpportunitiesProvider).valueOrNull ?? [];
  return all.where((o) => o.isUrgent).toList();
});

// ═══════════════════════════════════════════════════════════════════════════
// APIs EXTERNES
// ═══════════════════════════════════════════════════════════════════════════
final hubMatchesProvider = FutureProvider.autoDispose<List<HubMatch>>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchTodayMatches();
});

final hubExchangeProvider = FutureProvider.autoDispose.family<HubExchangeRate?, String>((ref, base) {
  return ref.watch(hubExternalApisServiceProvider).fetchExchange(base: base);
});

final hubEarthquakesProvider = FutureProvider.autoDispose<List<HubEarthquake>>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchEarthquakes();
});

final hubEconomyProvider = FutureProvider.autoDispose.family<List<HubEconomyIndicator>, String>((ref, code) {
  return ref.watch(hubExternalApisServiceProvider).fetchEconomy(code);
});

final hubEphemerisProvider = FutureProvider.autoDispose<HubEphemeris?>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchEphemeris();
});

final hubNasaApodProvider = FutureProvider.autoDispose<HubNasaApod?>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchNasaApod();
});

final hubTrendingMediaProvider = FutureProvider.autoDispose<List<HubMediaItem>>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchTrendingMedia();
});

final hubRecipeProvider = FutureProvider.autoDispose<HubExternalCard?>((ref) {
  return ref.watch(hubExternalApisServiceProvider).fetchRecipeOfTheDay();
});

final hubUserLocationProvider = FutureProvider<({double lat, double lng, String city})>((ref) async {
  final loc = await ref.watch(hubExternalApisServiceProvider).fetchIpLocation();
  if (loc != null) return (lat: loc.lat, lng: loc.lng, city: loc.city);
  return (lat: -4.325, lng: 15.322, city: 'Kinshasa');
});

final hubExternalSnapshotProvider = FutureProvider.autoDispose<HubExternalSnapshot>((ref) async {
  final svc = ref.watch(hubExternalApisServiceProvider);
  final loc = await ref.watch(hubUserLocationProvider.future);
  return svc.fetchSnapshot(userLat: loc.lat, userLng: loc.lng);
});
