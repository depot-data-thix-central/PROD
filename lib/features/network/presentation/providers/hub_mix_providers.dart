// lib/features/network/presentation/providers/hub_mix_providers.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import '../../data/hub_mix_service.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ✅ LIGNE MANQUANTE — ré-exporte le service pour tous les widgets du mix.
// Corrige : HubMixSources / HubSearchResults / hubMixServiceProvider "not found".
export '../../data/hub_mix_service.dart'
    show hubMixServiceProvider, HubMixService, HubMixSources, HubSearchResults;

/// Filtres intelligents : all | news | market | opps | learning | videos
final mixFilterProvider = StateProvider<String>((ref) => 'all');

/// Sources du mix (cache global, invalidé au pull-to-refresh).
final hubMixSourcesProvider = FutureProvider<HubMixSources>(
  (ref) => ref.read(hubMixServiceProvider).fetchAll(),
);

// ─── FAVORIS ───
class SavedItemsNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() => ref.read(hubMixServiceProvider).fetchSavedKeys();

  Future<void> toggle(HubMixItem item) async {
    final cur = state.valueOrNull ?? <String>{};
    final save = !cur.contains(item.saveKey);
    final next = {...cur};
    save ? next.add(item.saveKey) : next.remove(item.saveKey);
    state = AsyncData(next); // optimiste
    try {
      await ref.read(hubMixServiceProvider).setSaved(item, save);
    } catch (e) {
      debugPrint('[Saved] $e');
      state = AsyncData(cur); // rollback
    }
  }
}
final savedItemsProvider =
    AsyncNotifierProvider<SavedItemsNotifier, Set<String>>(SavedItemsNotifier.new);

// ─── PRÉFÉRENCES « PAS INTÉRESSÉ » ───
class FeedPrefs {
  final Set<String> hidden, muted;
  const FeedPrefs({this.hidden = const {}, this.muted = const {}});
  bool isHidden(String key) => hidden.contains(key);
  bool isMuted(String kind) => muted.contains(kind);
}

class FeedPrefsNotifier extends AsyncNotifier<FeedPrefs> {
  @override
  Future<FeedPrefs> build() async {
    final p = await ref.read(hubMixServiceProvider).fetchPrefs();
    return FeedPrefs(hidden: p.hidden, muted: p.muted);
  }

  Future<void> hide(String key) async {
    final cur = state.valueOrNull ?? const FeedPrefs();
    final next = FeedPrefs(hidden: {...cur.hidden, key}, muted: cur.muted);
    state = AsyncData(next);
    await ref.read(hubMixServiceProvider).persistPrefs(next.hidden, next.muted);
  }

  Future<void> mute(String kind) async {
    final cur = state.valueOrNull ?? const FeedPrefs();
    final next = FeedPrefs(hidden: cur.hidden, muted: {...cur.muted, kind});
    state = AsyncData(next);
    await ref.read(hubMixServiceProvider).persistPrefs(next.hidden, next.muted);
  }

  Future<void> reset() async {
    state = const AsyncData(FeedPrefs());
    await ref.read(hubMixServiceProvider).persistPrefs({}, {});
  }
}
final feedPrefsProvider =
    AsyncNotifierProvider<FeedPrefsNotifier, FeedPrefs>(FeedPrefsNotifier.new);

// ─── SONDAGES TEMPS RÉEL ───
final pollVotesProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, pollId) async* {
  try {
    await for (final rows in Supabase.instance.client
        .from('hub_poll_votes')
        .stream(primaryKey: ['poll_id', 'user_id']).eq('poll_id', pollId)) {
      yield rows;
    }
  } catch (e) {
    debugPrint('[Poll] stream: $e');
    yield const <Map<String, dynamic>>[];
  }
});

// ─── MÉTÉO (Open-Meteo, sans clé API) ───
class WeatherSpot {
  final double lat, lon;
  final String city;
  const WeatherSpot(this.lat, this.lon, this.city);
}

final weatherLocationProvider = StateProvider<WeatherSpot>(
  (ref) => const WeatherSpot(-4.325, 15.322, 'Kinshasa'), // défaut RDC — brancher le profil/pays si dispo
);

final weatherProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final keep = ref.keepAlive();
  final t = Timer(const Duration(minutes: 30), keep.close);
  ref.onDispose(t.cancel);
  final spot = ref.watch(weatherLocationProvider);
  final uri = Uri.parse(
    'https://api.open-meteo.com/v1/forecast?latitude=${spot.lat}&longitude=${spot.lon}'
    '&current=temperature_2m,weather_code,wind_speed_10m'
    '&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto',
  );
  final res = await http.get(uri).timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) throw Exception('Météo indisponible (${res.statusCode})');
  return jsonDecode(res.body) as Map<String, dynamic>;
});

/// Géolocalisation optionnelle (déclenchée par l'utilisateur, pas au chargement).
Future<bool> useMyLocationForWeather(WidgetRef ref) async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return false;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)),
    );
    ref.read(weatherLocationProvider.notifier).state =
        WeatherSpot(pos.latitude, pos.longitude, 'Ma position');
    return true;
  } catch (e) {
    debugPrint('[Weather] location: $e');
    return false;
  }
}

// ─── STATUT DE DISPONIBILITÉ + BADGES PROFILS ───
final myAvailabilityProvider = FutureProvider<String?>((ref) async {
  final uid = Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return null;
  return ref.read(hubMixServiceProvider).fetchAvailability(uid);
});

final profileExtrasProvider = FutureProvider.autoDispose
    .family<Map<String, Map<String, dynamic>>, String>((ref, idsKey) {
  final ids = idsKey.split(',').where((e) => e.isNotEmpty).toList();
  if (ids.isEmpty) return Future.value(const {});
  return ref.read(hubMixServiceProvider).profileExtras(ids);
});
