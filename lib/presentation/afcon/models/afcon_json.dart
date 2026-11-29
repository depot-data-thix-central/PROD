// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/models/afcon_json.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🔧 PARSEURS JSON TOLÉRANTS + ÉGALITÉ STRUCTURELLE
// ─ Aucune dépendance externe : Dart pur, testable hors Flutter
// ─ Tolère null / String / num / bool renvoyés par les API tierces
// ─ Dates normalisées en heure locale (regroupement calendaire correct)
// ─ Sentinel kAfconUnset : copyWith peut remettre un champ nullable à null
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';

/// Sentinel permettant `copyWith(champ: null)` sur les champs nullables.
const Object kAfconUnset = Object();

// ═══════════════════════════════════════════════════════════════════════════
// 📥 DÉCODAGE
// ═══════════════════════════════════════════════════════════════════════════

/// Accepte une Map déjà décodée ou une chaîne JSON brute.
Map<String, dynamic> afconMap(Object? value) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  if (value is String && value.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) return afconMap(decoded);
    } catch (_) {
      return const {};
    }
  }
  return const {};
}

/// Extrait une liste d'objets depuis une réponse (`data`, `items`, liste brute).
List<Map<String, dynamic>> afconMapList(Object? value) {
  Object? source = value;
  if (source is Map) {
    source = source['data'] ?? source['items'] ?? source['results'] ?? const [];
  }
  if (source is! List) return const [];
  return source
      .whereType<Map>()
      .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
      .toList(growable: false);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔤 SCALAIRES
// ═══════════════════════════════════════════════════════════════════════════

String afconString(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  return fallback;
}

/// `null` si absent, vide ou blanc — évite les champs texte fantômes.
String? afconStringOrNull(Object? value) {
  final s = afconString(value).trim();
  return s.isEmpty ? null : s;
}

int afconInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.isFinite ? value.round() : fallback;
  if (value is bool) return value ? 1 : 0;
  if (value is String) {
    final s = value.trim();
    return int.tryParse(s) ?? double.tryParse(s)?.round() ?? fallback;
  }
  return fallback;
}

int? afconIntOrNull(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.isFinite ? value.round() : null;
  if (value is String) {
    final s = value.trim();
    if (s.isEmpty) return null;
    return int.tryParse(s) ?? double.tryParse(s)?.round();
  }
  return null;
}

double? afconDoubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is double) return value.isFinite ? value : null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool afconBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final s = value.trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes' || s == 'oui') return true;
    if (s == 'false' || s == '0' || s == 'no' || s == 'non') return false;
  }
  return fallback;
}

// ═══════════════════════════════════════════════════════════════════════════
// 📅 DATES
// ═══════════════════════════════════════════════════════════════════════════

/// Accepte ISO 8601, epoch secondes, epoch millisecondes, DateTime.
/// Toujours converti en heure locale pour un regroupement calendaire juste.
DateTime? afconDateOrNull(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  if (value is int) return _fromEpoch(value);
  if (value is num) return value.isFinite ? _fromEpoch(value.toInt()) : null;
  if (value is String) {
    final s = value.trim();
    if (s.isEmpty) return null;
    final parsed = DateTime.tryParse(s);
    if (parsed != null) return parsed.toLocal();
    final epoch = int.tryParse(s);
    if (epoch != null) return _fromEpoch(epoch);
  }
  return null;
}

DateTime afconDate(Object? value, {DateTime? fallback}) =>
    afconDateOrNull(value) ?? fallback ?? DateTime.now();

DateTime _fromEpoch(int raw) {
  // < 1e11 ⇒ secondes ; au-delà ⇒ millisecondes.
  final millis = raw.abs() < 100000000000 ? raw * 1000 : raw;
  return DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
}

String? afconDateToJson(DateTime? value) => value?.toUtc().toIso8601String();

// ═══════════════════════════════════════════════════════════════════════════
// 📚 COLLECTIONS
// ═══════════════════════════════════════════════════════════════════════════

List<String> afconStringList(Object? value) {
  if (value is List) {
    return value
        .map((e) => afconString(e).trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }
  if (value is String && value.trim().isNotEmpty) {
    return value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }
  return const [];
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚖️ ÉGALITÉ STRUCTURELLE (sans package:collection)
// ═══════════════════════════════════════════════════════════════════════════

bool afconListEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

int afconListHash<T>(List<T> list) => Object.hashAll(list);

/// Retire une valeur nullable du sentinel copyWith.
T? afconResolve<T>(Object? incoming, T? current) =>
    identical(incoming, kAfconUnset) ? current : incoming as T?;
