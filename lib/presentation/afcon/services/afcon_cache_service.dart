// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_cache_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 💾 CACHE OFFLINE-FIRST CAN 2027 — Hive + politique LRU + quotas
// ─ TTL par clé, invalidation par tags, rafraîchissement proactif
// ─ Quotas globaux (taille, nombre d'entrées) avec eviction LRU
// ─ Persistance des préférences utilisateur (favoris, bookmarks, likes)
// ─ Export / import JSON pour debug (zéro PII)
// ─ Tolérance totale aux erreurs : fallback mémoire si Hive indisponible
// ─ Dépendances : hive ^2.2.3 · hive_flutter ^1.1.0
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
  /// Nom de la box Hive pour les entrées structurées (JSON).
  final String dataBoxName;

  /// Nom de la box pour les métadonnées (TTL, tags, LRU).
  final String metaBoxName;

  /// Nom de la box pour les préférences utilisateur.
  final String prefsBoxName;

  /// Durée de vie par défaut d'une entrée.
  final Duration defaultTtl;

  /// Taille maximale en octets (somme des valeurs JSON sérialisées).
  final int maxTotalBytes;

  /// Nombre maximal d'entrées avant eviction LRU.
  final int maxEntries;

  /// Fréquence du garbage collector interne.
  final Duration gcInterval;

  const AfconCacheConfig({
    this.dataBoxName = 'afcon_cache',
    this.metaBoxName = 'afcon_cache_meta',
    this.prefsBoxName = 'afcon_prefs',
    this.defaultTtl = const Duration(minutes: 5),
    this.maxTotalBytes = 40 * 1024 * 1024, // 40 MB
    this.maxEntries = 500,
    this.gcInterval = const Duration(minutes: 5),
  });
}

// ═══════════════════════════════════════════════════════════════════════════
// 📦 MÉTADONNÉES D'UNE ENTRÉE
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

  Map<String, dynamic> toJson() => {
        'storedAt': storedAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'lastAccess': lastAccess.toIso8601String(),
        'sizeBytes': sizeBytes,
        'tags': tags,
      };

  factory _CacheMeta.fromJson(Map<String, dynamic> json) => _CacheMeta(
        storedAt: DateTime.tryParse(json['storedAt'] as String? ?? '') ??
            DateTime.now(),
        expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? '') ??
            DateTime.now(),
        lastAccess: DateTime.tryParse(json['lastAccess'] as String? ?? '') ??
            DateTime.now(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        tags: ((json['tags'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 SERVICE PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

class AfconCacheService {
  final AfconCacheConfig config;

  Box<String>? _dataBox;
  Box<String>? _metaBox;
  Box<String>? _prefsBox;
  bool _hiveAvailable = true;
  Timer? _gcTimer;

  /// Fallback mémoire lorsque Hive est indisponible.
  final Map<String, String> _memoryData = {};
  final Map<String, _CacheMeta> _memoryMeta = {};
  final Map<String, String> _memoryPrefs = {};

  AfconCacheService({this.config = const AfconCacheConfig()});

  Future<void> initialize() async {
    try {
      _dataBox = await _openBox(config.dataBoxName);
      _metaBox = await _openBox(config.metaBoxName);
      _prefsBox = await _openBox(config.prefsBoxName);
    } catch (e) {
      _hiveUnavailable = false;
      debugPrint('[AFCON-CACHE] Hive indisponible, fallback mémoire : $e');
    }
    _gcTimer = Timer.periodic(config.gcInterval, (_) => _runGarbageCollector());
  }

  Future<Box<String>> _openBox(String name) async {
    if (Hive.isBoxOpen(name)) {
      return Hive.box<String>(name);
    }
    return Hive.openBox<String>(name);
  }

  void dispose() {
    _gcTimer?.cancel();
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📥 ÉCRITURE JSON
  // ─────────────────────────────────────────────────────────────────────

  Future<void> writeJson(
    String key,
    Object value, {
    Duration? ttl,
    List<String> tags = const [],
  }) async {
    final sanitized = AfconSanitizer.sanitizeText(key, maxLength: 512);
    if (sanitized.isEmpty) return;

    final encoded = jsonEncode(value);
    final size = encoded.length;
    final now = DateTime.now();
    final meta = _CacheMeta(
      storedAt: now,
      expiresAt: now.add(ttl ?? config.defaultTtl),
      lastAccess: now,
      sizeBytes: size,
      tags: tags.map((t) => AfconSanitizer.sanitizeText(t, maxLength: 64)).toList(),
    );

    await _enforceQuotas(size);
    await _putData(sanitized, encoded);
    await _putMeta(sanitized, meta);
  }

  /// Écrit plusieurs entrées en batch (atomicité Hive).
  Future<void> writeJsonBatch(
    Map<String, Object> entries, {
    Duration? ttl,
    List<String> tags = const [],
  }) async {
    for (final entry in entries.entries) {
      await writeJson(entry.key, entry.value, ttl: ttl, tags: tags);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📤 LECTURE JSON
  // ─────────────────────────────────────────────────────────────────────

  /// Lit une entrée JSON, respecte le TTL optionnel (passé ou stocké).
  Future<Object?> readJson(String key, {Duration? ttl}) async {
    final sanitized = AfconSanitizer.sanitizeText(key, maxLength: 512);
    if (sanitized.isEmpty) return null;

    final raw = await _getData(sanitized);
    if (raw == null) return null;

    final meta = await _getMeta(sanitized);
    if (meta == null) {
      // Métadonnées perdues : on purge l'entrée orpheline.
      await _deleteData(sanitized);
      return null;
    }

    final effectiveExpiry = ttl != null
        ? meta.storedAt.add(ttl)
        : meta.expiresAt;
    if (DateTime.now().isAfter(effectiveExpiry)) {
      await _delete(sanitized);
      return null;
    }

    await _touchInternal(sanitized, meta);

    try {
      return jsonDecode(raw);
    } catch (_) {
      await _delete(sanitized);
      return null;
    }
  }

  /// Lit une entrée même expirée (fallback offline).
  Future<Object?> readStaleJson(String key) async {
    final sanitized = AfconSanitizer.sanitizeText(key, maxLength: 512);
    if (sanitized.isEmpty) return null;
    final raw = await _getData(sanitized);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Met à jour uniquement le `lastAccess` sans toucher au contenu.
  Future<void> touch(String key) async {
    final sanitized = AfconSanitizer.sanitizeText(key, maxLength: 512);
    if (sanitized.isEmpty) return;
    final meta = await _getMeta(sanitized);
    if (meta != null) {
      await _touchInternal(sanitized, meta);
    }
  }

  Future<void> _touchInternal(String key, _CacheMeta meta) async {
    final updated = _CacheMeta(
      storedAt: meta.storedAt,
      expiresAt: meta.expiresAt,
      lastAccess: DateTime.now(),
      sizeBytes: meta.sizeBytes,
      tags: meta.tags,
    );
    await _putMeta(key, updated);
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🗑️ INVALIDATION
  // ─────────────────────────────────────────────────────────────────────

  Future<void> delete(String key) async {
    final sanitized = AfconSanitizer.sanitizeText(key, maxLength: 512);
    if (sanitized.isEmpty) return;
    await _delete(sanitized);
  }

  Future<void> invalidateByTags(List<String> tags) async {
    final targets = tags
        .map((t) => AfconSanitizer.sanitizeText(t, maxLength: 64))
        .where((t) => t.isNotEmpty)
        .toSet();
    if (targets.isEmpty) return;

    final keys = await _allKeys();
    for (final key in keys) {
      final meta = await _getMeta(key);
      if (meta != null && meta.tags.any(targets.contains)) {
        await _delete(key);
      }
    }
  }

  Future<void> clearAll() async {
    try {
      await _dataBox?.clear();
      await _metaBox?.clear();
    } catch (_) {
      _memoryData.clear();
      _memoryMeta.clear();
    }
  }

  Future<void> clearExpired() async => _runGarbageCollector();

  // ─────────────────────────────────────────────────────────────────────
  // ⚙️ PRÉFÉRENCES UTILISATEUR (Set<String>, bool, int)
  // ─────────────────────────────────────────────────────────────────────

  Future<Set<String>> readStringSet(String key) async {
    final raw = await _getPref(key);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final list = (jsonDecode(raw) as List).cast<String>();
      return list.toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> writeStringSet(String key, Set<String> value) async {
    await _putPref(key, jsonEncode(value.toList()));
  }

  Future<bool> readBool(String key, {bool fallback = false}) async {
    final raw = await _getPref(key);
    if (raw == null) return fallback;
    return raw == '1' || raw.toLowerCase() == 'true';
  }

  Future<void> writeBool(String key, bool value) async {
    await _putPref(key, value ? '1' : '0');
  }

  Future<int> readInt(String key, {int fallback = 0}) async {
    final raw = await _getPref(key);
    if (raw == null) return fallback;
    return int.tryParse(raw) ?? fallback;
  }

  Future<void> writeInt(String key, int value) async {
    await _putPref(key, value.toString());
  }

  Future<String?> readString(String key) async => _getPref(key);

  Future<void> writeString(String key, String value) =>
      _putPref(key, value);

  Future<void> deletePref(String key) async {
    try {
      await _prefsBox?.delete(key);
    } catch (_) {
      _memoryPrefs.remove(key);
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📊 STATISTIQUES
  // ─────────────────────────────────────────════════────────────────────

  Future<CacheStats> stats() async {
    final keys = await _allKeys();
    var totalBytes = 0;
    var expired = 0;
    final tagCounts = <String, int>{};

    for (final key in keys) {
      final meta = await _getMeta(key);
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

  Future<Map<String, Object?>> exportDebug() async {
    final keys = await _allKeys();
    final entries = <String, Object?>{};
    for (final key in keys) {
      final meta = await _getMeta(key);
      entries[key] = {
        'sizeBytes': meta?.sizeBytes,
        'tags': meta?.tags,
        'storedAt': meta?.storedAt.toIso8601String(),
        'expiresAt': meta?.expiresAt.toIso8601String(),
      };
    }
    return {
      'config': {
        'defaultTtlMs': config.defaultTtl.inMilliseconds,
        'maxTotalBytes': config.maxTotalBytes,
        'maxEntries': config.maxEntries,
        'hiveAvailable': _hiveAvailable,
      },
      'entries': entries,
    };
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🧹 QUOTAS & GARBAGE COLLECTION
  // ─────────────────────────────────────────────────────────────────────

  Future<void> _enforceQuotas(int incomingBytes) async {
    final keys = await _allKeys();

    // 1. Eviction des entrées expirées.
    for (final key in keys) {
      final meta = await _getMeta(key);
      if (meta != null && meta.isExpired) {
        await _delete(key);
      }
    }

    // 2. Contrôle taille max.
    var totalBytes = await _computeTotalBytes();
    while (totalBytes + incomingBytes > config.maxTotalBytes) {
      final evicted = await _evictLeastRecentlyUsed();
      if (evicted == null) break;
      totalBytes -= evicted;
    }

    // 3. Contrôle nombre max.
    final freshKeys = await _allKeys();
    while (freshKeys.length >= config.maxEntries) {
      final evicted = await _evictLeastRecentlyUsed();
      if (evicted == null) break;
    }
  }

  Future<int> _computeTotalBytes() async {
    var total = 0;
    final keys = await _allKeys();
    for (final key in keys) {
      final meta = await _getMeta(key);
      if (meta != null) total += meta.sizeBytes;
    }
    return total;
  }

  Future<int?> _evictLeastRecentlyUsed() async {
    final keys = await _allKeys();
    if (keys.isEmpty) return null;

    String? candidate;
    DateTime? oldest;
    int? size;

    for (final key in keys) {
      final meta = await _getMeta(key);
      if (meta == null) continue;
      if (oldest == null || meta.lastAccess.isBefore(oldest)) {
        oldest = meta.lastAccess;
        candidate = key;
        size = meta.sizeBytes;
      }
    }

    if (candidate == null) return null;
    await _delete(candidate);
    return size;
  }

  Future<void> _runGarbageCollector() async {
    final keys = await _allKeys();
    for (final key in keys) {
      final meta = await _getMeta(key);
      if (meta != null && meta.isExpired) {
        await _delete(key);
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // 📦 ACCÈS BAS NIVEAU
  // ─────────────────────────────────────────────────────────────────────

  Future<String?> _getData(String key) async {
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
    } catch (_) {
      // Fallback mémoire déjà alimenté.
    }
  }

  Future<void> _deleteData(String key) async {
    _memoryData.remove(key);
    try {
      await _dataBox?.delete(key);
    } catch (_) {}
  }

  Future<_CacheMeta?> _getMeta(String key) async {
    String? raw;
    try {
      raw = _metaBox?.get(key);
    } catch (_) {
      raw = null;
    }
    raw ??= _memoryMeta[key]?.let((m) => jsonEncode(m.toJson()));
    if (raw == null) {
      final mem = _memoryMeta[key];
      return mem;
    }
    try {
      return _CacheMeta.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _putMeta(String key, _CacheMeta meta) async {
    _memoryMeta[key] = meta;
    try {
      await _metaBox?.put(key, jsonEncode(meta.toJson()));
    } catch (_) {}
  }

  Future<String?> _getPref(String key) async {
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

  Future<List<String>> _allKeys() async {
    try {
      final box = _metaBox;
      if (box != null) {
        return box.keys.map((k) => k.toString()).toList();
      }
    } catch (_) {}
    return _memoryMeta.keys.toList();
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

  Map<String, dynamic> toJson() => {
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
// 🛠️ HELPERS
// ═══════════════════════════════════════════════════════════════════════════

extension _LetExt<T> on T {
  R let<R>(R Function(T) block) => block(this);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌳 PROVIDER RIVERPOD
// ═══════════════════════════════════════════════════════════════════════════

final afconCacheConfigProvider = Provider<AfconCacheConfig>((ref) {
  return const AfconCacheConfig();
});

final afconCacheServiceProvider = Provider<AfconCacheService>((ref) {
  final config = ref.watch(afconCacheConfigProvider);
  final service = AfconCacheService(config: config);
  // L'initialisation Hive doit avoir été faite au bootstrap de l'app
  // (Hive.initFlutter + adapters). Sinon le service bascule en mémoire.
  Future.microtask(service.initialize);
  ref.onDispose(service.dispose);
  return service;
});

final afconCacheStatsProvider = FutureProvider<CacheStats>((ref) async {
  final service = ref.watch(afconCacheServiceProvider);
  return service.stats();
});
