// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_cache_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 💾 CACHE OFFLINE-FIRST — CAN 2027
// ─ Deux niveaux : mémoire (chaud) + Hive (persistant), repli mémoire si Hive KO
// ─ Enveloppe versionnée { v, t, ttl, etag, data } → invalidation par schéma
// ─ Fresh / stale / usable : stale-while-revalidate pour des millions de lecteurs
// ─ Éviction LRU bornée + purge des entrées expirées (stockage appareil maîtrisé)
// ─ Espaces de noms séparés : api / entity / prefs / comments
// ⚠️ Dépendances : hive: ^2.2.3, hive_flutter: ^1.1.0
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⏱️ POLITIQUES DE FRAÎCHEUR PAR RESSOURCE
// ═══════════════════════════════════════════════════════════════════════════

class AfconCachePolicy {
  AfconCachePolicy._();

  /// Référentiels quasi statiques.
  static const Duration teams = Duration(hours: 6);
  static const Duration stadiums = Duration(hours: 12);
  static const Duration groups = Duration(hours: 2);
  static const Duration players = Duration(minutes: 2);

  /// Listes de matchs : rafraîchies par le polling live.
  static const Duration matchList = Duration(seconds: 60);
  static const Duration matchDetailsLive = Duration(seconds: 12);
  static const Duration matchDetailsIdle = Duration(minutes: 10);

  /// Éditorial.
  static const Duration newsList = Duration(minutes: 3);
  static const Duration newsComments = Duration(seconds: 45);

  /// Préférences locales : source de vérité appareil.
  static const Duration preferences = Duration(days: 365);

  /// Durée pendant laquelle une entrée périmée reste servable hors ligne.
  static const Duration offlineGrace = Duration(hours: 24);

  /// Garde-fou anti-gonflement : aucun payload démesuré n'est persisté.
  static const int maxPayloadBytes = 512 * 1024;

  /// Nombre maximal d'entrées persistées par espace de noms.
  static const int maxEntriesPerNamespace = 400;
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 ENVELOPPE DE CACHE
// ═══════════════════════════════════════════════════════════════════════════

class AfconCacheEntry {
  final String key;
  final Object? data;
  final DateTime storedAt;
  final Duration ttl;
  final String? etag;

  const AfconCacheEntry({
    required this.key,
    required this.data,
    required this.storedAt,
    required this.ttl,
    this.etag,
  });

  Duration get age => DateTime.now().difference(storedAt);

  bool get isFresh => age < ttl;

  bool get isExpired => !isFresh;

  /// Encore affichable hors ligne (dégradation gracieuse).
  bool get isUsableOffline => age < ttl + AfconCachePolicy.offlineGrace;

  bool get hasEtag => (etag ?? '').isNotEmpty;

  Map<String, dynamic> toEnvelope(int schemaVersion) => {
        'v': schemaVersion,
        't': storedAt.millisecondsSinceEpoch,
        'ttl': ttl.inMilliseconds,
        'etag': etag,
        'data': data,
      };

  static AfconCacheEntry? fromEnvelope(
    String key,
    String raw,
    int schemaVersion,
  ) {
    try {
      final json = afconMap(jsonDecode(raw));
      if (afconInt(json['v']) != schemaVersion) return null;
      final millis = afconIntOrNull(json['t']);
      if (millis == null) return null;
      return AfconCacheEntry(
        key: key,
        data: json['data'],
        storedAt: DateTime.fromMillisecondsSinceEpoch(millis),
        ttl: Duration(milliseconds: afconInt(json['ttl'])),
        etag: afconStringOrNull(json['etag']),
      );
    } catch (_) {
      return null;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 MÉTRIQUES
// ═══════════════════════════════════════════════════════════════════════════

class AfconCacheStats {
  final bool persistent;
  final int memoryEntries;
  final int persistedEntries;
  final int hits;
  final int misses;
  final int staleHits;
  final int evictions;

  const AfconCacheStats({
    required this.persistent,
    required this.memoryEntries,
    required this.persistedEntries,
    required this.hits,
    required this.misses,
    required this.staleHits,
    required this.evictions,
  });

  double get hitRate {
    final total = hits + misses;
    return total == 0 ? 0 : hits / total;
  }

  @override
  String toString() => 'AfconCacheStats(persistent=$persistent, '
      'mem=$memoryEntries, disk=$persistedEntries, '
      'hitRate=${(hitRate * 100).toStringAsFixed(1)}%, evictions=$evictions)';
}

// ═══════════════════════════════════════════════════════════════════════════
// 💾 SERVICE
// ═══════════════════════════════════════════════════════════════════════════

class AfconCacheService {
  /// Incrémenter pour invalider tout le cache après un changement de contrat API.
  static const int schemaVersion = 1;

  static const String boxName = 'afcon_cache';

  static const String nsApi = 'api';
  static const String nsEntity = 'entity';
  static const String nsPrefs = 'prefs';
  static const String nsComments = 'comments';

  final Map<String, String> _memory = {};
  final Map<String, DateTime> _lastAccess = {};

  Box<String>? _box;
  bool _persistentUnavailable = false;
  bool _disposed = false;

  int _hits = 0;
  int _misses = 0;
  int _staleHits = 0;
  int _evictions = 0;

  late final Future<void> ready;

  AfconCacheService() {
    ready = _open();
  }

  bool get isPersistent => _box != null;

  // ═════════════════════════════════════════════════════════════════════
  // 🚀 OUVERTURE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _open() async {
    try {
      await Hive.initFlutter();
      _box = Hive.isBoxOpen(boxName)
          ? Hive.box<String>(boxName)
          : await Hive.openBox<String>(boxName);
      await _hydrateMemory();
      await pruneExpired();
      await _enforceCapacity();
    } catch (_) {
      // Hive indisponible (tests, isolate, plateforme non initialisée) :
      // le cache mémoire prend le relais, aucune fonctionnalité n'est perdue.
      _persistentUnavailable = true;
      _box = null;
    }
  }

  Future<void> _hydrateMemory() async {
    final box = _box;
    if (box == null) return;
    for (final key in box.keys) {
      if (key is! String) continue;
      final raw = box.get(key);
      if (raw != null) _memory[key] = raw;
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🔑 CLÉS
  // ═════════════════════════════════════════════════════════════════════

  String buildKey(String namespace, String identifier) =>
      'afcon:v$schemaVersion:$namespace:$identifier';

  /// Clé API stable : query triée, valeurs null écartées.
  String buildApiKey(String path, [Map<String, dynamic>? query]) {
    final normalized = <String, String>{};
    if (query != null) {
      final keys = query.keys.toList()..sort();
      for (final k in keys) {
        final v = query[k];
        if (v == null) continue;
        normalized[k] = v.toString();
      }
    }
    final suffix = normalized.isEmpty
        ? ''
        : '?${normalized.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return buildKey(nsApi, '$path$suffix');
  }

  // ═════════════════════════════════════════════════════════════════════
  // 📥 LECTURE
  // ═════════════════════════════════════════════════════════════════════

  AfconCacheEntry? entry(String key) {
    if (_disposed) return null;
    final raw = _memory[key] ?? _box?.get(key);
    if (raw == null) {
      _misses++;
      return null;
    }
    final parsed = AfconCacheEntry.fromEnvelope(key, raw, schemaVersion);
    if (parsed == null) {
      _misses++;
      unawaited(remove(key));
      return null;
    }
    _lastAccess[key] = DateTime.now();
    return parsed;
  }

  /// Retourne les données si fraîches, ou périmées mais encore exploitables.
  Object? read(
    String key, {
    bool allowStale = false,
    Duration grace = AfconCachePolicy.offlineGrace,
  }) {
    final e = entry(key);
    if (e == null) return null;
    if (e.isFresh) {
      _hits++;
      return e.data;
    }
    if (allowStale && e.age < e.ttl + grace) {
      _staleHits++;
      return e.data;
    }
    _misses++;
    return null;
  }

  Map<String, dynamic> readMap(String key, {bool allowStale = false}) {
    final value = read(key, allowStale: allowStale);
    return value == null ? const {} : afconMap(value);
  }

  List<Map<String, dynamic>> readMapList(String key, {bool allowStale = false}) {
    final value = read(key, allowStale: allowStale);
    return value == null ? const [] : afconMapList(value);
  }

  String? etagOf(String key) => entry(key)?.etag;

  // ═════════════════════════════════════════════════════════════════════
  // 📤 ÉCRITURE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> write(
    String key,
    Object? data, {
    required Duration ttl,
    String? etag,
  }) async {
    if (_disposed) return;

    final envelope = AfconCacheEntry(
      key: key,
      data: data,
      storedAt: DateTime.now(),
      ttl: ttl,
      etag: etag,
    );

    String encoded;
    try {
      encoded = jsonEncode(envelope.toEnvelope(schemaVersion));
    } catch (_) {
      return; // Payload non sérialisable : on n'altère pas le cache.
    }

    if (encoded.length > AfconCachePolicy.maxPayloadBytes) return;

    _memory[key] = encoded;
    _lastAccess[key] = DateTime.now();

    try {
      await _box?.put(key, encoded);
    } catch (_) {
      _persistentUnavailable = true;
    }

    await _enforceCapacity();
  }

  /// Rafraîchit l'horodatage sans re-sérialiser le payload (réponse 304).
  Future<void> touch(String key, {Duration? ttl, String? etag}) async {
    final e = entry(key);
    if (e == null) return;
    await write(key, e.data, ttl: ttl ?? e.ttl, etag: etag ?? e.etag);
  }

  Future<void> remove(String key) async {
    _memory.remove(key);
    _lastAccess.remove(key);
    try {
      await _box?.delete(key);
    } catch (_) {
      // Repli mémoire déjà purgé.
    }
  }

  Future<void> invalidatePrefix(String prefix) async {
    final targets = _memory.keys.where((k) => k.startsWith(prefix)).toList();
    for (final key in targets) {
      await remove(key);
    }
  }

  Future<void> invalidateNamespace(String namespace) =>
      invalidatePrefix('afcon:v$schemaVersion:$namespace:');

  Future<void> clearApi() => invalidateNamespace(nsApi);

  // ═════════════════════════════════════════════════════════════════════
  // 🧹 MAINTENANCE
  // ═════════════════════════════════════════════════════════════════════

  Future<int> pruneExpired() async {
    var removed = 0;
    for (final key in _memory.keys.toList()) {
      final e = AfconCacheEntry.fromEnvelope(key, _memory[key]!, schemaVersion);
      if (e == null || !e.isUsableOffline) {
        await remove(key);
        removed++;
      }
    }
    return removed;
  }

  Future<void> _enforceCapacity() async {
    for (final namespace in [nsApi, nsEntity, nsComments]) {
      final prefix = 'afcon:v$schemaVersion:$namespace:';
      final keys = _memory.keys.where((k) => k.startsWith(prefix)).toList();
      final overflow = keys.length - AfconCachePolicy.maxEntriesPerNamespace;
      if (overflow <= 0) continue;

      keys.sort((a, b) {
        final ta = _lastAccess[a] ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = _lastAccess[b] ?? DateTime.fromMillisecondsSinceEpoch(0);
        return ta.compareTo(tb);
      });

      for (final key in keys.take(overflow)) {
        await remove(key);
        _evictions++;
      }
    }
  }

  AfconCacheStats stats() => AfconCacheStats(
        persistent: isPersistent,
        memoryEntries: _memory.length,
        persistedEntries: _box?.length ?? 0,
        hits: _hits,
        misses: _misses,
        staleHits: _staleHits,
        evictions: _evictions,
      );

  // ═════════════════════════════════════════════════════════════════════
  // ⚙️ PRÉFÉRENCES UTILISATEUR (source de vérité locale)
  // ═════════════════════════════════════════════════════════════════════

  Set<String> readSet(String identifier) {
    final raw = _rawPref(identifier);
    if (raw == null) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toSet();
      }
    } catch (_) {
      // Corrompu : on repart propre.
    }
    return <String>{};
  }

  Future<void> writeSet(String identifier, Set<String> values) =>
      _writePref(identifier, jsonEncode(values.toList()));

  List<String> readStringList(String identifier) {
    final raw = _rawPref(identifier);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return List.unmodifiable(decoded.map((e) => e.toString()));
      }
    } catch (_) {
      // ignore
    }
    return const [];
  }

  Future<void> writeStringList(String identifier, List<String> values) =>
      _writePref(identifier, jsonEncode(values));

  Map<String, dynamic> readJson(String identifier) {
    final raw = _rawPref(identifier);
    if (raw == null) return const {};
    try {
      return afconMap(jsonDecode(raw));
    } catch (_) {
      return const {};
    }
  }

  Future<void> writeJson(String identifier, Map<String, dynamic> value) =>
      _writePref(identifier, jsonEncode(value));

  String? _rawPref(String identifier) {
    final key = buildKey(nsPrefs, identifier);
    return _memory[key] ?? _box?.get(key);
  }

  Future<void> _writePref(String identifier, String encoded) async {
    final key = buildKey(nsPrefs, identifier);
    _memory[key] = encoded;
    _lastAccess[key] = DateTime.now();
    try {
      await _box?.put(key, encoded);
    } catch (_) {
      _persistentUnavailable = true;
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // 🗑️ FERMETURE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> wipe() async {
    _memory.clear();
    _lastAccess.clear();
    try {
      await _box?.clear();
    } catch (_) {
      // ignore
    }
  }

  void dispose() {
    _disposed = true;
    _memory.clear();
    _lastAccess.clear();
    // La box reste ouverte : elle est partagée avec le reste de l'application.
  }

  bool get persistentUnavailable => _persistentUnavailable;
}
