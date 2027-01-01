// lib/features/network/presentation/providers/hub_mix_providers.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import '../../data/hub_mix_service.dart';

// ✅ Ré-exporte le service pour tous les widgets du mix.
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

// ─── MÉTÉO & LOCALISATION (Open-Meteo, sans clé API) ───
// Priorité : ville enregistrée → localisation IP (auto, sans permission)
// → choix manuel / GPS à la demande → Kinshasa SEULEMENT en dernier recours.

enum WeatherLocSource { saved, ip, gps, manual, fallback }

class WeatherSpot {
  final double lat, lon;
  final String city, subtitle;
  final WeatherLocSource source;
  const WeatherSpot(this.lat, this.lon, this.city,
      {this.subtitle = '', this.source = WeatherLocSource.manual});

  bool get isApproximate =>
      source == WeatherLocSource.ip || source == WeatherLocSource.fallback;

  String get sourceLabel => switch (source) {
    WeatherLocSource.saved => 'Ville enregistrée',
    WeatherLocSource.ip => 'Position approx. (réseau)',
    WeatherLocSource.gps => 'Position GPS',
    WeatherLocSource.manual => 'Ville choisie',
    WeatherLocSource.fallback => 'Par défaut · touchez pour choisir',
  };

  Map<String, dynamic> toJson() =>
      {'lat': lat, 'lon': lon, 'city': city, 'subtitle': subtitle};

  factory WeatherSpot.fromJson(Map<String, dynamic> m) => WeatherSpot(
    (m['lat'] as num?)?.toDouble() ?? -4.325,
    (m['lon'] as num?)?.toDouble() ?? 15.322,
    '${m['city'] ?? 'Kinshasa'}',
    subtitle: '${m['subtitle'] ?? ''}',
    source: WeatherLocSource.saved,
  );
}

const _kWeatherSpotKey = 'hub_weather_spot_v1';
const _kWeatherFallback =
    WeatherSpot(-4.325, 15.322, 'Kinshasa', source: WeatherLocSource.fallback);

/// Localisation IP silencieuse (ville approximative) — fonctionne aussi sur le
/// web, sans aucune permission. Deux fournisseurs gratuits en cascade.
Future<WeatherSpot?> _spotFromIp() async {
  try {
    final res = await http.get(Uri.parse('https://ipwho.is/'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode == 200) {
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      final lat = (m['latitude'] as num?)?.toDouble();
      final lon = (m['longitude'] as num?)?.toDouble();
      if (m['success'] != false && lat != null && lon != null) {
        return WeatherSpot(lat, lon, '${m['city'] ?? 'Ma région'}',
            subtitle: '${m['country'] ?? ''}', source: WeatherLocSource.ip);
      }
    }
  } catch (e) { debugPrint('[Weather] ipwho.is: $e'); }
  try {
    final res = await http.get(Uri.parse('https://ipapi.co/json/'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode == 200) {
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      final lat = (m['latitude'] as num?)?.toDouble();
      final lon = (m['longitude'] as num?)?.toDouble();
      if (lat != null && lon != null) {
        return WeatherSpot(lat, lon, '${m['city'] ?? 'Ma région'}',
            subtitle: '${m['country_name'] ?? ''}', source: WeatherLocSource.ip);
      }
    }
  } catch (e) { debugPrint('[Weather] ipapi.co: $e'); }
  return null;
}

/// Géocodage inverse HTTP (BigDataCloud — gratuit, sans clé, CORS ok).
/// Fallback WEB : le plugin `geocoding` n'a pas d'implémentation web.
Future<({String city, String sub})?> _reverseGeocodeHttp(double lat, double lon) async {
  try {
    final res = await http.get(Uri.parse(
      'https://api.bigdatacloud.net/data/reverse-geocode-client'
      '?latitude=$lat&longitude=$lon&localityLanguage=fr',
    )).timeout(const Duration(seconds: 6));
    if (res.statusCode == 200) {
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      final city = '${m['city'] ?? m['locality'] ?? ''}'.trim();
      if (city.isNotEmpty) return (city: city, sub: '${m['countryName'] ?? ''}');
    }
  } catch (e) { debugPrint('[Weather] reverse http: $e'); }
  return null;
}

/// Recherche de villes mondiale (Open-Meteo Geocoding — gratuit, sans clé).
Future<List<WeatherSpot>> searchWeatherCities(String query, {String lang = 'fr'}) async {
  final q = query.trim();
  if (q.length < 2) return const [];
  try {
    final uri = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeQueryComponent(q)}&count=8&language=$lang&format=json',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return const [];
    final results = (jsonDecode(res.body)['results'] as List? ?? const []);
    return results.map<WeatherSpot>((r) {
      final m = Map<String, dynamic>.from(r as Map);
      final sub = ['${m['admin1'] ?? ''}', '${m['country'] ?? ''}']
          .where((s) => s.isNotEmpty).join(', ');
      return WeatherSpot(
        (m['latitude'] as num).toDouble(), (m['longitude'] as num).toDouble(),
        '${m['name']}', subtitle: sub, source: WeatherLocSource.manual,
      );
    }).toList();
  } catch (e) {
    debugPrint('[Weather] geocoding: $e');
    return const [];
  }
}

class WeatherLocationNotifier extends AsyncNotifier<WeatherSpot> {
  @override
  Future<WeatherSpot> build() async {
    // 1) Ville enregistrée → affichage instantané
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kWeatherSpotKey);
      if (raw != null && raw.isNotEmpty) {
        return WeatherSpot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (e) { debugPrint('[Weather] prefs: $e'); }
    // 2) Localisation IP automatique (sans permission)
    final ip = await _spotFromIp();
    if (ip != null) return ip;
    // 3) Dernier recours uniquement (hors-ligne au 1er lancement)
    return _kWeatherFallback;
  }

  Future<void> _save(WeatherSpot s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kWeatherSpotKey, jsonEncode(s.toJson()));
    } catch (e) { debugPrint('[Weather] save: $e'); }
  }

  /// Choix manuel d'une ville (sheet de recherche) → persisté.
  Future<void> setManual(WeatherSpot spot) async {
    final s = WeatherSpot(spot.lat, spot.lon, spot.city,
        subtitle: spot.subtitle, source: WeatherLocSource.manual);
    state = AsyncData(s);
    await _save(s);
  }

  /// GPS à la demande (bouton 📍) + nom de ville via géocodage inverse.
  Future<bool> useGps() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return false;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)),
      );
      var city = 'Ma position';
      var sub = '';
      // a) Plugin natif (Android/iOS)
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) {
          final p = marks.first;
          city = (p.locality?.isNotEmpty ?? false) ? p.locality!
              : (p.subAdministrativeArea?.isNotEmpty ?? false) ? p.subAdministrativeArea!
              : (p.administrativeArea?.isNotEmpty ?? false) ? p.administrativeArea! : city;
          sub = p.country ?? '';
        }
      } catch (e) { debugPrint('[Weather] reverse geocode: $e'); }
      // b) Fallback HTTP (web / plugin indisponible)
      if (city == 'Ma position') {
        final viaHttp = await _reverseGeocodeHttp(pos.latitude, pos.longitude);
        if (viaHttp != null) { city = viaHttp.city; sub = viaHttp.sub; }
      }
      final s = WeatherSpot(pos.latitude, pos.longitude, city,
          subtitle: sub, source: WeatherLocSource.gps);
      state = AsyncData(s);
      await _save(s);
      return true;
    } catch (e) {
      debugPrint('[Weather] gps: $e');
      return false;
    }
  }

  /// Re-détection IP (si l'utilisateur a changé de région sans ville enregistrée).
  Future<void> refreshFromIp() async {
    final ip = await _spotFromIp();
    if (ip != null) state = AsyncData(ip);
  }
}

final weatherLocationProvider =
    AsyncNotifierProvider<WeatherLocationNotifier, WeatherSpot>(
        WeatherLocationNotifier.new);

final weatherProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final keep = ref.keepAlive();
  final t = Timer(const Duration(minutes: 30), keep.close);
  ref.onDispose(t.cancel);
  final spot = await ref.watch(weatherLocationProvider.future); // suit la ville active
  final uri = Uri.parse(
    'https://api.open-meteo.com/v1/forecast?latitude=${spot.lat}&longitude=${spot.lon}'
    '&current=temperature_2m,weather_code,wind_speed_10m'
    '&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto',
  );
  final res = await http.get(uri).timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) throw Exception('Météo indisponible (${res.statusCode})');
  return jsonDecode(res.body) as Map<String, dynamic>;
});

/// Compat : ancien helper GPS (délègue au notifier).
Future<bool> useMyLocationForWeather(WidgetRef ref) =>
    ref.read(weatherLocationProvider.notifier).useGps();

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
