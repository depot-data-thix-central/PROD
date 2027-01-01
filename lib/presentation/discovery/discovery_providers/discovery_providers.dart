import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart' show feedPrefsProvider;
import '../discovery_models/discovery_item.dart';
import 'discovery_service.dart';

export 'discovery_service.dart' show discoveryServiceProvider, discoveryConnectionServiceProvider, DiscoveryService;
export 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart'
    show feedPrefsProvider;
// ─── Préférences (activation progressive, géo opt-in, intérêts) ───
class DiscoveryPrefs {
  final Set<String> enabled; // kinds actifs (rollout progressif)
  final Set<String> interests; // intérêt explicite → forte priorité
  final bool geoEnabled; final String localCity;
  const DiscoveryPrefs({
    this.enabled = const {'learning', 'people', 'talent', 'project', 'program'},
    this.interests = const {}, this.geoEnabled = false, this.localCity = '',
  });
  DiscoveryPrefs copy({Set<String>? enabled, Set<String>? interests, bool? geoEnabled, String? localCity}) =>
      DiscoveryPrefs(enabled: enabled ?? this.enabled, interests: interests ?? this.interests,
          geoEnabled: geoEnabled ?? this.geoEnabled, localCity: localCity ?? this.localCity);
}

const _kPrefsKey = 'thix_discovery_prefs_v1';

class DiscoveryPrefsNotifier extends AsyncNotifier<DiscoveryPrefs> {
  @override
  Future<DiscoveryPrefs> build() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kPrefsKey);
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        return DiscoveryPrefs(
          enabled: (m['enabled'] as List? ?? const []).map((e) => '$e').toSet(),
          interests: (m['interests'] as List? ?? const []).map((e) => '$e').toSet(),
          geoEnabled: m['geo'] == true, localCity: '${m['city'] ?? ''}',
        );
      }
    } catch (e) { debugPrint('[DscPrefs] $e'); }
    return const DiscoveryPrefs();
  }

  Future<void> _save(DiscoveryPrefs v) async {
    state = AsyncData(v);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kPrefsKey, jsonEncode({'enabled': v.enabled.toList(), 'interests': v.interests.toList(), 'geo': v.geoEnabled, 'city': v.localCity}));
    } catch (e) { debugPrint('[DscPrefs] save: $e'); }
  }

  Future<void> toggleKind(String kind) async {
    final c = state.valueOrNull ?? const DiscoveryPrefs();
    final s = {...c.enabled};
    s.contains(kind) ? s.remove(kind) : s.add(kind);
    await _save(c.copy(enabled: s));
  }

  Future<void> toggleInterest(String kind) async {
    final c = state.valueOrNull ?? const DiscoveryPrefs();
    final s = {...c.interests};
    s.contains(kind) ? s.remove(kind) : s.add(kind);
    await _save(c.copy(interests: s));
  }

  /// Localisation : UNIQUEMENT avec autorisation explicite. Désactivable.
  Future<bool> setGeo(bool on) async {
    final c = state.valueOrNull ?? const DiscoveryPrefs();
    if (!on) { await _save(c.copy(geoEnabled: false, localCity: '')); return true; }
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return false;
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)));
      var city = '';
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) city = marks.first.locality ?? marks.first.subAdministrativeArea ?? '';
      } catch (_) {}
      if (city.isEmpty) return false;
      await _save(c.copy(geoEnabled: true, localCity: city));
      return true;
    } catch (e) { debugPrint('[DscGeo] $e'); return false; }
  }
}
final discoveryPrefsProvider = AsyncNotifierProvider<DiscoveryPrefsNotifier, DiscoveryPrefs>(DiscoveryPrefsNotifier.new);

// ─── Requête de section (family stable) ───
class DiscoveryQuery {
  final DiscoveryKind kind; final int page; final String filter;
  const DiscoveryQuery(this.kind, {this.page = 0, this.filter = ''});
  @override bool operator ==(Object o) => o is DiscoveryQuery && o.kind == kind && o.page == page && o.filter == filter;
  @override int get hashCode => Object.hash(kind, page, filter);
}

// ─── Ranker : pondération configurable (cahier §11) ───
class DscWeights {
  static const double explicitInterest = 3.0;
  static const double viewSignal = 0.4; // par action, plafonné
  static const double mutual = 0.15;    // par connexion commune, plafonné
  static const double langMatch = 1.5;
  static const double geoMatch = 1.0;
  static const double featured = 0.6;
  static const double recency = 0.8;    // décroissance 30 j
}

double dscScore(DiscoveryItem it, DiscoveryPrefs prefs, Map<String, int> actions, String lang) {
  var s = 0.0;
  if (prefs.interests.contains(it.kind.name)) s += DscWeights.explicitInterest;
  s += (actions[it.kind.name] ?? 0).clamp(0, 10) * DscWeights.viewSignal * 0.3;
  s += (it.mutual ?? 0).clamp(0, 20) * DscWeights.mutual;
  if (it.language != null && it.language == lang) s += DscWeights.langMatch;
  if (prefs.geoEnabled && it.city != null && it.city!.toLowerCase() == prefs.localCity.toLowerCase()) s += DscWeights.geoMatch;
  if (it.featured) s += DscWeights.featured;
  if (it.createdAt != null) {
    final age = DateTime.now().difference(it.createdAt!).inDays;
    s += DscWeights.recency * (1 - (age / 30).clamp(0.0, 1.0));
  }
  return s;
}

final discoveryActionCountsProvider = FutureProvider<Map<String, int>>((ref) {
  final keep = ref.keepAlive();
  final t = Timer(const Duration(minutes: 10), keep.close);
  ref.onDispose(t.cancel);
  return ref.read(discoveryServiceProvider).actionCounts();
});

// ─── Section lazy : chargement à la demande, cache 5 min, tri personnalisé ───
final discoverySectionProvider = FutureProvider.autoDispose.family<List<DiscoveryItem>, DiscoveryQuery>((ref, q) async {
  final keep = ref.keepAlive();
  final t = Timer(const Duration(minutes: 5), keep.close);
  ref.onDispose(t.cancel);
  final prefs = await ref.watch(discoveryPrefsProvider.future);
  final actions = await ref.watch(discoveryActionCountsProvider.future);
  final feedPrefs = ref.watch(feedPrefsProvider).valueOrNull;
  final lang = 'fr'; // aligné locale active via AppLocalizations au build des sections
  var items = await ref.read(discoveryServiceProvider).fetch(q.kind, page: q.page, filter: q.filter,
      localCity: prefs.geoEnabled ? prefs.localCity : null);
  // Contenus expirés jamais présentés comme actifs ; masqués réduits à néant.
  items = items.where((it) {
    if (it.isExpired && (it.kind == DiscoveryKind.deal || it.kind == DiscoveryKind.competition)) return false;
    if (feedPrefs != null && feedPrefs.isHidden(it.saveKey)) return false;
    return true;
  }).toList();
  items.sort((a, b) => dscScore(b, prefs, actions, lang).compareTo(dscScore(a, prefs, actions, lang)));
  return items;
});

// ─── Favoris discovery (optimiste + rollback) ───
class DiscoverySavedNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() => ref.read(discoveryServiceProvider).savedKeys();
  Future<void> toggle(DiscoveryItem it) async {
    final cur = state.valueOrNull ?? <String>{};
    final save = !cur.contains(it.saveKey);
    final next = {...cur};
    save ? next.add(it.saveKey) : next.remove(it.saveKey);
    state = AsyncData(next);
    try {
      await ref.read(discoveryServiceProvider).setSaved(it, save);
      ref.read(discoveryServiceProvider).record(it.kind, it.saveKey, save ? 'save' : 'view');
    } catch (e) { debugPrint('[DscSaved] $e'); state = AsyncData(cur); }
  }
}
final discoverySavedProvider = AsyncNotifierProvider<DiscoverySavedNotifier, Set<String>>(DiscoverySavedNotifier.new);

// ─── Participations confirmées (états boutons) ───
final discoveryParticipatedProvider = FutureProvider<Set<String>>((ref) => ref.read(discoveryServiceProvider).myParticipationKeys());

// ─── Dédup session : jamais le même profil/opportunité en boucle ───
final discoverySeenProvider = StateProvider<Set<String>>((ref) => {});
// ─── FILE D'ATTENTE DÉCOUVERTE POUR LE FIL (cartes dissoutes, alternées) ───
final discoveryFeedQueueProvider = FutureProvider.autoDispose<List<DiscoveryItem>>((ref) async {
  final keep = ref.keepAlive();
  final t = Timer(const Duration(minutes: 5), keep.close);
  ref.onDispose(t.cancel);
  final prefs = await ref.watch(discoveryPrefsProvider.future);
  final actions = await ref.watch(discoveryActionCountsProvider.future);
  final feedPrefs = ref.watch(feedPrefsProvider).valueOrNull;
  final svc = ref.read(discoveryServiceProvider);
  final kinds = kDiscoveryOrder.where((k) => prefs.enabled.contains(k.name)).toList();
  if (kinds.isEmpty) return const [];
  // Chargement parallèle (perf) : 1 requête par module activé
  final lists = await Future.wait(kinds.map((k) => svc.fetch(
        k, page: 0, filter: '',
        localCity: prefs.geoEnabled ? prefs.localCity : null)));
  // Alternance des catégories (jamais deux cartes du même type à la suite)
  final merged = <DiscoveryItem>[];
  final seen = <String>{};
  var maxLen = 0;
  for (final l in lists) { if (l.length > maxLen) maxLen = l.length; }
  for (var i = 0; i < 4 && i < maxLen; i++) {
    for (final l in lists) {
      if (i < l.length && seen.add(l[i].saveKey)) merged.add(l[i]);
    }
  }
  // Contenus expirés / masqués exclus → aucun faux actif, aucun espace vide
  return merged.where((it) {
    if (it.isExpired) return false;
    if (feedPrefs != null && feedPrefs.isHidden(it.saveKey)) return false;
    return true;
  }).take(14).toList();
});
