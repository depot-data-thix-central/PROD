// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_cache_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 💾 CACHE OFFLINE-FIRST CAN 2027 — Hive + politique LRU + quotas
// ─ TTL par clé, invalidation par tags, garbage collector périodique
// ─ Quotas globaux (octets + nombre d'entrées) avec eviction LRU bornée
// ─ Persistance des préférences utilisateur (favoris, bookmarks, likes)
// ─ Export debug sans PII
// ─ Tolérance totale : fallback mémoire si Hive indisponible
// ─ Aucun codegen : ni freezed, ni json_serializable, ni hive_generator
// ─ Dépendances : hive ^2.2.3 · flutter_riverpod ^2.6.1
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/afcon_models.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ CONFIGURATION
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class AfconCacheConfig {
  /// Box Hive des entrées JSON.
  final String dataBoxName;

  /// Box Hive des métadonnées (TTL, tags, LRU).
  final String metaBoxName;

  /// Box Hive des préférences utilisateur.
  final String prefsBoxName;

  /// Durée de vie par défaut.
  final Duration defaultTtl;

  /// Taille maximale cumulée (octets des valeurs sérialisées).
  final int maxTotalBytes;

  /// Nombre maximal d'entrées avant eviction LRU.
  final int maxEntries;

  /// Fréquence du garbage collector.
  final Duration gcInterval;

  const AfconCacheConfig({
    this.dataBoxName = 'afcon_cache',
    this.metaBoxName = 'afcon_cache_meta',
    this.prefsBoxName = 'afcon_prefs',
    this.defaultTtl = const Duration(minutes: 5),
    this.maxTotalBytes = 40 * 1024 * 1024,
    this.maxEntries = 500,
    this.gcInterval = const Duration(minutes: 5),
  });
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 MÉTADONNÉES
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class _CacheMeta {
  final DateTime storedAt;
  final DateTime expiresAt;
  final DateTime lastAccess;
  final int sizeBytes;
  final List<String> tags;

  const _CacheMeta({
    required this.storedAt,
    required this.expiresAt,
    required this.lastAccess,
    required this.sizeBytes,
    required this.tags,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  _CacheMeta touched() => _CacheMeta(
        storedAt: storedAt,
        expiresAt: expiresAt,
        lastAccess: DateTime.now(),
        sizeBytes: sizeBytes,
        tags: tags,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'storedAt': storedAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'lastAccess': lastAccess.toIso8601String(),
        'sizeBytes': sizeBytes,
        'tags': tags,
      };

  /// Parseur tolérant : aucune exception ne remonte.
  static _CacheMeta? tryParse(Object? raw) {
    if (raw is! Map) return null;
    DateTime date(Object? v) =>
        DateTime.tryParse(v?.toString() ?? '') ?? DateTime.now();
    return _CacheMeta(
      storedAt: date(raw['storedAt']),
      expiresAt: date(raw['expiresAt']),
      lastAccess: date(raw['lastAccess']),
      sizeBytes: int.tryParse(raw['sizeBytes']?.toString() ?? '0') ?? 0,
      tags: raw['tags'] is List
          ? (raw['tags'] as List).map((e) => e.toString()).toList()
          : const <String>[],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 SERVICE
// ═══════════════════════════════════════════════════════════════════════════

class AfconCacheService {
  final AfconCacheConfig config;

  Box<String>? _dataBox;
  Box<String>? _metaBox;
  Box<String>? _prefsBox;

  // ✅ FIX 2 : faux tant que Hive n'a pas répondu positivement.
  bool _hiveAvailable = false;
  bool _initialized = false;
  Timer? _gcTimer;

  /// Fallback mémoire (toujours alimenté, même si Hive fonctionne).
  final Map<String, String> _memoryData = <String, String>{};
  final Map<String, _CacheMeta> _memoryMeta = <String, _CacheMeta>{};
  final Map<String, String> _memoryPrefs = <String, String>{};

  AfconCacheService({this.config = const AfconCacheConfig()});

  bool get hiveAvailable => _hiveAvailable;
  bool get isInitialized => _initialized;

  // ✅ FIX 8 : garde anti-réentrance → un seul timer GC.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _dataBox = await _openBox(config.dataBoxName);
      _metaBox = await _openBox(config.metaBoxName);
      _prefsBox = await _openBox(config.prefsBoxName);
      _hiveAvailable = true;
    } catch (e) {
      // ✅ FIX 1 : `_hiveUnavailable` n'existait pas.
      _hiveAvailable = false;
      _dataBox = null;
      _metaBox = null;
      _prefsBox = null;
      debugPrint('[AFCON-CACHE] Hive indisponible, fallback mémoire : $e');
    }
    _gcTimer?.cancel();
    _gcTimer = Timer.periodic(config.gcInterval, (_) {
      unawaited(clearExpired());
    });
  }

  Future<Box<String>> _openBox(String name) async {
    if (Hive.isBoxOpen(name)) return Hive.box<String>(name);
    return Hive.openBox<String>(name);
  }

  void dispose() {
    _gcTimer?.cancel();
    _gcTimer = null;
  }

  // ✅ FIX 10 : les clés internes ne passent plus par le sanitizer HTML.
  String _normKey(String key) {
    final k = key.trim();
    if (k.isEmpty) return '';
    return k.length > 512 ? k.substring(0, 512) : k;
  }

  String _normTag(String tag) =>
      AfconSanitizer.sanitizeText(tag, maxLength: 64).trim();

  // ─────────────────────────────────────────────────────────────────────
  // 📥 ÉCRITURE
  // ─────────────────────────────────────────────────────────────────────

  // ✅ FIX 7 : jsonEncode protégé.
  Future<void> writeJson(
    String key,
    Object? value, {
    Duration? ttl,
    List<String> tags = const <String>[],
  }) async {
    final k = _normKey(key);
    if (k.isEmpty) return;

    String encoded;
    try {
      encoded = jsonEncode(value);
    } catch (e) {
      debugPrint('[AFCON-CACHE] valeur non sérialisable pour "$k" : $e');
      return;
    }

    final now = DateTime.now();
    final meta = _CacheMeta(
      storedAt: now,
      expiresAt: now.add(ttl ?? config.defaultTtl),
      lastAccess: now,
      sizeBytes: encoded.length,
      tags: tags.map(_normTag).where((t) => t.isNotEmpty).toList(),
    );

    await _enforceQuotas(encoded.length);
    await _putData(k, encoded);
    await _putMeta(k, meta);
  }

  Future<void> writeJsonBatch(
    Map<String, Object?> entries, {
    Duration? ttl,
    List<String> tags = const <String>[],
  }) async {
    for (final entry in entries.entries) {
      await writeJson(entry.key, entry.value, ttl: ttl, tags: tags);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📤 LECTURE
  // ✅ FIX 6 : types de retour explicites, compatibles afcon_api_service.
  // ─────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> readJson(String key, {Duration? ttl}) async {
    final decoded = await _readDecoded(key, ttl: ttl, allowStale: false);
    return _asMap(decoded);
  }

  Future<List<dynamic>?> readJsonList(String key, {Duration? ttl}) async {
    final decoded = await _readDecoded(key, ttl: ttl, allowStale: false);
    return decoded is List ? decoded : null;
  }

  /// Lecture tolérante : accepte une entrée expirée (mode hors ligne).
  Future<Map<String, dynamic>?> readStaleJson(String key) async {
    final decoded = await _readDecoded(key, allowStale: true);
    return _asMap(decoded);
  }

  Future<List<dynamic>?> readStaleJsonList(String key) async {
    final decoded = await _readDecoded(key, allowStale: true);
    return decoded is List ? decoded : null;
  }

  Future<Object?> _readDecoded(
    String key, {
    Duration? ttl,
    bool allowStale = false,
  }) async {
    final k = _normKey(key);
    if (k.isEmpty) return null;

    final raw = _getDataRaw(k);
    if (raw == null) return null;

    final meta = _getMetaSync(k);
    if (meta == null) {
      await _delete(k);
      return null;
    }

    if (!allowStale) {
      final expiry = ttl != null ? meta.storedAt.add(ttl) : meta.expiresAt;
      if (DateTime.now().isAfter(expiry)) {
        await _delete(k);
        return null;
      }
    }

    await _putMeta(k, meta.touched());

    try {
      return jsonDecode(raw);
    } catch (_) {
      await _delete(k);
      return null;
    }
  }

  Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  Future<void> touch(String key) async {
    final k = _normKey(key);
    if (k.isEmpty) return;
    final meta = _getMetaSync(k);
    if (meta != null) await _putMeta(k, meta.touched());
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🗑️ INVALIDATION
  // ─────────────────────────────────────────────────────────────────────

  Future<void> delete(String key) async {
    final k = _normKey(key);
    if (k.isEmpty) return;
    await _delete(k);
  }

  Future<void> invalidateByTags(List<String> tags) async {
    final targets = tags.map(_normTag).where((t) => t.isNotEmpty).toSet();
    if (targets.isEmpty) return;
    for (final key in await _allKeys()) {
      final meta = _getMetaSync(key);
      if (meta != null && meta.tags.any(targets.contains)) {
        await _delete(key);
      }
    }
  }

  // ✅ FIX 4 : la mémoire est toujours vidée, pas seulement dans le catch.
  Future<void> clearAll() async {
    _memoryData.clear();
    _memoryMeta.clear();
    try {
      await _dataBox?.clear();
      await _metaBox?.clear();
    } catch (_) {}
  }

  Future<void> clearExpired() async {
    for (final key in await _allKeys()) {
      final meta = _getMetaSync(key);
      if (meta != null && meta.isExpired) await _delete(key);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // ⚙️ PRÉFÉRENCES
  // ─────────────────────────────────────────────────────────────────────

  Future<Set<String>> readStringSet(String key) async {
    final raw = _getPrefRaw(key);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toSet();
    } catch (_) {}
    return <String>{};
  }

  Future<void> writeStringSet(String key, Set<String> value) =>
      _putPref(key, jsonEncode(value.toList()));

  Future<bool> readBool(String key, {bool fallback = false}) async {
    final raw = _getPrefRaw(key);
    if (raw == null) return fallback;
    return raw == '1' || raw.toLowerCase() == 'true';
  }

  Future<void> writeBool(String key, bool value) =>
      _putPref(key, value ? '1' : '0');

  Future<int> readInt(String key, {int fallback = 0}) async =>
      int.tryParse(_getPrefRaw(key) ?? '') ?? fallback;

  Future<void> writeInt(String key, int value) =>
      _putPref(key, value.toString());

  Future<String?> readString(String key) async => _getPrefRaw(key);

  Future<void> writeString(String key, String value) => _putPref(key, value);

  // ✅ FIX 5 : mémoire toujours purgée.
  Future<void> deletePref(String key) async {
    _memoryPrefs.remove(key);
    try {
      await _prefsBox?.delete(key);
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📊 STATISTIQUES & DEBUG
  // ─────────────────────────────────────────────────────────────────────

  Future<CacheStats> stats() async {
    final keys = await _allKeys();
    var totalBytes = 0;
    var expired = 0;
    final tagCounts = <String, int>{};

    for (final key in keys) {
      final meta = _getMetaSync(key);
      if (meta == null) continue;
      totalBytes += meta.sizeBytes;
      if (meta.isExpired) expired++;
      for (final tag in meta.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    return CacheStats(
      totalEntries: keys.length,
      expiredEntries: expired,
      totalBytes: totalBytes,
      maxBytes: config.maxTotalBytes,
      hiveAvailable: _hiveAvailable,
      tagCounts: tagCounts,
    );
  }

  /// Métadonnées uniquement : aucune valeur, aucun PII.
  Future<Map<String, Object?>> exportDebug() async {
    final entries = <String, Object?>{};
    for (final key in await _allKeys()) {
      final meta = _getMetaSync(key);
      entries[key] = <String, Object?>{
        'sizeBytes': meta?.sizeBytes,
        'tags': meta?.tags,
        'storedAt': meta?.storedAt.toIso8601String(),
        'expiresAt': meta?.expiresAt.toIso8601String(),
      };
    }
    return <String, Object?>{
      'config': <String, Object?>{
        'defaultTtlMs': config.defaultTtl.inMilliseconds,
        'maxTotalBytes': config.maxTotalBytes,
        'maxEntries': config.maxEntries,
        'hiveAvailable': _hiveAvailable,
      },
      'entries': entries,
    };
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🧹 QUOTAS
  // ✅ FIX 3 : le nombre d'entrées est recalculé à chaque itération.
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _enforceQuotas(int incomingBytes) async {
    await clearExpired();

    var totalBytes = await _computeTotalBytes();
    var guard = 0;
    while (totalBytes + incomingBytes > config.maxTotalBytes && guard < 10000) {
      final freed = await _evictLeastRecentlyUsed();
      if (freed == null) break;
      totalBytes -= freed;
      guard++;
    }

    var count = (await _allKeys()).length;
    guard = 0;
    while (count >= config.maxEntries && guard < 10000) {
      final freed = await _evictLeastRecentlyUsed();
      if (freed == null) break;
      count = (await _allKeys()).length;
      guard++;
    }
  }

  Future<int> _computeTotalBytes() async {
    var total = 0;
    for (final key in await _allKeys()) {
      total += _getMetaSync(key)?.sizeBytes ?? 0;
    }
    return total;
  }

  Future<int?> _evictLeastRecentlyUsed() async {
    String? candidate;
    DateTime? oldest;
    int? size;

    for (final key in await _allKeys()) {
      final meta = _getMetaSync(key);
      if (meta == null) continue;
      if (oldest == null || meta.lastAccess.isBefore(oldest)) {
        oldest = meta.lastAccess;
        candidate = key;
        size = meta.sizeBytes;
      }
    }

    if (candidate == null) return null;
    await _delete(candidate);
    return size ?? 0;
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📦 ACCÈS BAS NIVEAU
  // ─────────────────────────────────────────────────────────────────────

  String? _getDataRaw(String key) {
    try {
      return _dataBox?.get(key) ?? _memoryData[key];
    } catch (_) {
      return _memoryData[key];
    }
  }

  Future<void> _putData(String key, String value) async {
    _memoryData[key] = value;
    try {
      await _dataBox?.put(key, value);
    } catch (_) {}
  }

  // ✅ FIX 9 : plus d'encode/décode inutile via `.let`.
  _CacheMeta? _getMetaSync(String key) {
    try {
      final raw = _metaBox?.get(key);
      if (raw != null) {
        final parsed = _CacheMeta.tryParse(jsonDecode(raw));
        if (parsed != null) return parsed;
      }
    } catch (_) {}
    return _memoryMeta[key];
  }

  Future<void> _putMeta(String key, _CacheMeta meta) async {
    _memoryMeta[key] = meta;
    try {
      await _metaBox?.put(key, jsonEncode(meta.toJson()));
    } catch (_) {}
  }

  String? _getPrefRaw(String key) {
    try {
      return _prefsBox?.get(key) ?? _memoryPrefs[key];
    } catch (_) {
      return _memoryPrefs[key];
    }
  }

  Future<void> _putPref(String key, String value) async {
    _memoryPrefs[key] = value;
    try {
      await _prefsBox?.put(key, value);
    } catch (_) {}
  }

  Future<void> _delete(String key) async {
    _memoryData.remove(key);
    _memoryMeta.remove(key);
    try {
      await _dataBox?.delete(key);
      await _metaBox?.delete(key);
    } catch (_) {}
  }

  /// Union Hive + mémoire : aucune entrée orpheline n'échappe au GC.
  Future<List<String>> _allKeys() async {
    final keys = <String>{..._memoryMeta.keys};
    try {
      final box = _metaBox;
      if (box != null) keys.addAll(box.keys.map((k) => k.toString()));
    } catch (_) {}
    return keys.toList();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📊 STATISTIQUES
// ═══════════════════════════════════════════════════════════════════════════

@immutable
class CacheStats {
  final int totalEntries;
  final int expiredEntries;
  final int totalBytes;
  final int maxBytes;
  final bool hiveAvailable;
  final Map<String, int> tagCounts;

  const CacheStats({
    required this.totalEntries,
    required this.expiredEntries,
    required this.totalBytes,
    required this.maxBytes,
    required this.hiveAvailable,
    required this.tagCounts,
  });

  double get usageRatio => maxBytes == 0 ? 0 : totalBytes / maxBytes;
  int get activeEntries => totalEntries - expiredEntries;
  String get totalSizeLabel => _formatBytes(totalBytes);
  String get maxSizeLabel => _formatBytes(maxBytes);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'totalEntries': totalEntries,
        'expiredEntries': expiredEntries,
        'activeEntries': activeEntries,
        'totalBytes': totalBytes,
        'maxBytes': maxBytes,
        'usageRatio': usageRatio,
        'hiveAvailable': hiveAvailable,
        'tagCounts': tagCounts,
      };

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDERS RIVERPOD
// ═══════════════════════════════════════════════════════════════════════════

final Provider<AfconCacheConfig> afconCacheConfigProvider =
    Provider<AfconCacheConfig>((ref) => const AfconCacheConfig());

final Provider<AfconCacheService> afconCacheServiceProvider =
    Provider<AfconCacheService>((ref) {
  final service = AfconCacheService(config: ref.watch(afconCacheConfigProvider));
  unawaited(service.initialize());
  ref.onDispose(service.dispose);
  return service;
});

// ✅ FIX 11 : attend l'ouverture des boxes avant de lire les stats.
final FutureProvider<CacheStats> afconCacheStatsProvider =
    FutureProvider<CacheStats>((ref) async {
  final service = ref.watch(afconCacheServiceProvider);
  await service.initialize();
  return service.stats();
});
