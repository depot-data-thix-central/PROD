// lib/presentation/network/providers/hub_external_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/hub_external_apis_service.dart';
import '../../../models/hub_external_data.dart';

/// Instance partagée du service.
final hubExternalServiceProvider = Provider<HubExternalApisService>((ref) {
  return HubExternalApisService();
});

/// Snapshot complet (matchs + devises + séismes + etc.) — refresh toutes les heures.
final hubExternalSnapshotProvider =
    FutureProvider.autoDispose<HubExternalSnapshot>((ref) async {
  final svc = ref.watch(hubExternalServiceProvider);
  final loc = await ref.watch(hubUserLocationProvider.future);
  return svc.fetchSnapshot(
    currency: 'USD', economyCountry: 'CD',
    userLat: loc.lat, userLng: loc.lng,
  );
});

/// Devise rapide (pour le widget THIX Money).
final hubExchangeProvider =
    FutureProvider.autoDispose.family<HubExchangeRate?, String>((ref, base) {
  return ref.watch(hubExternalServiceProvider).fetchExchange(base: base);
});

/// Matches du jour.
final hubMatchesProvider = FutureProvider.autoDispose<List<HubMatch>>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchTodayMatches();
});

/// Séismes récents.
final hubEarthquakesProvider =
    FutureProvider.autoDispose<List<HubEarthquake>>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchEarthquakes();
});

/// Éphéméride.
final hubEphemerisProvider = FutureProvider.autoDispose<HubEphemeris?>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchEphemeris();
});

/// NASA APOD.
final hubNasaApodProvider = FutureProvider.autoDispose<HubNasaApod?>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchNasaApod();
});

/// Médias tendances (anime + livres + TV).
final hubTrendingMediaProvider =
    FutureProvider.autoDispose<List<HubMediaItem>>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchTrendingMedia();
});

/// Recette du jour.
final hubRecipeProvider = FutureProvider.autoDispose<HubExternalCard?>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchRecipeOfTheDay();
});

/// Opportunités B2B.
final hubOpportunitiesProvider =
    FutureProvider.autoDispose<List<HubOpportunity>>((ref) {
  return ref.watch(hubExternalServiceProvider).fetchOpportunities();
});

/// Localisation utilisateur (IP puis GPS si dispo).
final hubUserLocationProvider = FutureProvider<({double lat, double lng, String city})>((ref) async {
  final svc = ref.watch(hubExternalServiceProvider);
  final ip = await svc.fetchIpLocation();
  if (ip != null) {
    return (lat: ip.lat, lng: ip.lng, city: ip.city);
  }
  // Fallback : Kinshasa
  return (lat: -4.325, lng: 15.322, city: 'Kinshasa');
});
