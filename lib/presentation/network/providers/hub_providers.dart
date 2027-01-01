// lib/presentation/network/providers/hub_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/models/hub_opportunity.dart';
import 'package:thix_id/models/hub_external_data.dart';
import 'package:thix_id/services/hub_external_apis_service.dart';

final hubExternalApisServiceProvider = Provider<HubExternalApisService>((ref) {
  return HubExternalApisService();
});

final hubMatchesProvider = FutureProvider.autoDispose<List<HubMatch>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchTodayMatches();
  } catch (_) {
    return const [];
  }
});

final hubExchangeProvider = FutureProvider.autoDispose.family<HubExchangeRate?, String>((ref, base) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchExchange(base: base);
  } catch (_) {
    return null;
  }
});

final hubEarthquakesProvider = FutureProvider.autoDispose<List<HubEarthquake>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEarthquakes();
  } catch (_) {
    return const [];
  }
});

final hubEconomyProvider = FutureProvider.autoDispose.family<List<HubEconomyIndicator>, String>((ref, code) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEconomy(code);
  } catch (_) {
    return const [];
  }
});

final hubEphemerisProvider = FutureProvider.autoDispose<HubEphemeris?>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchEphemeris();
  } catch (_) {
    return null;
  }
});

final hubNasaApodProvider = FutureProvider.autoDispose<HubNasaApod?>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchNasaApod();
  } catch (_) {
    return null;
  }
});

final hubTrendingMediaProvider = FutureProvider.autoDispose<List<HubMediaItem>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchTrendingMedia();
  } catch (_) {
    return const [];
  }
});

final hubRecipeProvider = FutureProvider.autoDispose<HubExternalCard?>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchRecipeOfTheDay();
  } catch (_) {
    return null;
  }
});

final hubUserLocationProvider = FutureProvider<({double lat, double lng, String city})>((ref) async {
  try {
    final loc = await ref.watch(hubExternalApisServiceProvider).fetchIpLocation();
    if (loc != null) return (lat: loc.lat, lng: loc.lng, city: loc.city);
  } catch (_) {}
  return (lat: -4.325, lng: 15.322, city: 'Kinshasa');
});

final hubExternalSnapshotProvider = FutureProvider.autoDispose<HubExternalSnapshot>((ref) async {
  final svc = ref.watch(hubExternalApisServiceProvider);
  final loc = await ref.watch(hubUserLocationProvider.future);
  try {
    return await svc.fetchSnapshot(userLat: loc.lat, userLng: loc.lng);
  } catch (_) {
    return const HubExternalSnapshot();
  }
});

final hubOpportunitiesProvider = FutureProvider.autoDispose<List<HubOpportunity>>((ref) async {
  try {
    return await ref.watch(hubExternalApisServiceProvider).fetchOpportunities();
  } catch (_) {
    return const [];
  }
});

final hubUrgentOpportunitiesProvider = Provider.autoDispose<List<HubOpportunity>>((ref) {
  final all = ref.watch(hubOpportunitiesProvider).valueOrNull ?? [];
  return all.where((o) => o.isUrgent).toList();
});
