// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/services/afcon_timezone_service.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🌍 FUSEAUX & HORLOGE CAN 2027
// ─ EAT = UTC+3 fixe (Nairobi / Kampala / Dar es Salaam — jamais de DST)
// ─ 3 modes : heure du stade (EAT), heure locale appareil, double affichage
// ─ Format 12 h / 24 h, persistance Hive (fallback mémoire si échec)
// ─ Clés de jour "UTC neutres" → groupements calendrier immunisés contre le DST
// ─ Providers Riverpod : prefs + horloge 30 s + horloge précise 1 s (autoDispose)
// ─ Aucune dépendance supplémentaire (intl + hive + riverpod déjà présents)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🕐 MODE D'AFFICHAGE
// ═══════════════════════════════════════════════════════════════════════════

enum AfconClockMode {
  eat('EAT', 'Heure du stade'),
  device('LOCAL', 'Heure locale'),
  dual('DUAL', 'Double affichage');

  const AfconClockMode(this.code, this.label);
  final String code;
  final String label;

  static AfconClockMode parse(String? raw) => values.firstWhere(
        (m) => m.code == raw,
        orElse: () => AfconClockMode.dual,
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚙️ PRÉFÉRENCES (immuables, sérialisables, défensives)
// ═══════════════════════════════════════════════════════════════════════════

class AfconTimezonePrefs {
  const AfconTimezonePrefs({
    this.mode = AfconClockMode.dual,
    this.use24h = true,
  });

  final AfconClockMode mode;
  final bool use24h;

  AfconTimezonePrefs copyWith({AfconClockMode? mode, bool? use24h}) =>
      AfconTimezonePrefs(
        mode: mode ?? this.mode,
        use24h: use24h ?? this.use24h,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mode': mode.code,
        'use24h': use24h,
      };

  /// Parsing défensif : toute donnée corrompue → valeurs par défaut.
  static AfconTimezonePrefs fromJson(Object? json) {
    if (json is! Map) return const AfconTimezonePrefs();
    return AfconTimezonePrefs(
      mode: AfconClockMode.parse(json['mode'] as String?),
      use24h: json['use24h'] is bool ? json['use24h'] as bool : true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AfconTimezonePrefs &&
      other.mode == mode &&
      other.use24h == use24h;

  @override
  int get hashCode => Object.hash(mode, use24h);
}

// ═══════════════════════════════════════════════════════════════════════════
// 🌍 SERVICE (statique, testable, sans état mutable hors cache locale)
// ═══════════════════════════════════════════════════════════════════════════

abstract final class AfconTimezoneService {
  /// EAT : UTC+3, sans changement d'heure saisonnier → offset fixe correct.
  static const Duration eatOffset = Duration(hours: 3);
  static const String eatLabel = 'EAT';

  static const String _boxName = 'afcon_prefs';
  static const String _prefsKey = 'afcon_timezone_v1';
  static const String _locale = 'fr_FR';

  static bool _localeReady = false;

  /// Idempotent. Appelée au chargement ; les formateurs ont un fallback
  /// locale par défaut si l'initialisation n'est pas encore passée.
  static Future<void> ensureInitialized() async {
    if (_localeReady) return;
    _localeReady = true;
    try {
      await initializeDateFormatting(_locale, null);
    } catch (_) {
      // Fallback : DateFormat(pattern) sans locale (voir _fmt).
    }
  }

  // ─── Conversions ───

  /// Instant → heure murale EAT (DateTime "naïf", champs lus tels quels).
  static DateTime toEat(DateTime t) => t.toUtc().add(eatOffset);

  /// Instant → heure murale de l'appareil (DST géré par le SDK).
  static DateTime toDevice(DateTime t) => t.toLocal();

  /// Vrai si l'appareil est déjà sur le fuseau du stade (pas de double label).
  static bool isDeviceOnEat(DateTime t) =>
      toDevice(t).timeZoneOffset == eatOffset;

  /// Clé de jour (minuit UTC neutre) dans le fuseau choisi.
  /// `dual` groupe par jour EAT : un match reste sur sa "journée stade",
  /// quel que soit le fuseau du supporter. Immunité DST via DateTime.utc.
  static DateTime dayKey(DateTime t, AfconClockMode mode) {
    final wall = mode == AfconClockMode.device ? toDevice(t) : toEat(t);
    return DateTime.utc(wall.year, wall.month, wall.day);
  }

  static bool isSameDay(DateTime a, DateTime b, AfconClockMode mode) =>
      dayKey(a, mode) == dayKey(b, mode);

  static bool isToday(DateTime t, AfconClockMode mode) =>
      isSameDay(t, DateTime.now(), mode);

  /// Jour de tournoi (J1, J2…) relatif au match d'ouverture, en EAT.
  static int tournamentDay(DateTime t, DateTime tournamentStart) =>
      dayKey(t, AfconClockMode.eat)
          .difference(dayKey(tournamentStart, AfconClockMode.eat))
          .inDays +
      1;

  // ─── Formatage ───

  static DateFormat _fmt(String pattern) {
    try {
      return DateFormat(pattern, _locale);
    } catch (_) {
      return DateFormat(pattern);
    }
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _hour(DateTime wall, bool use24h) =>
      use24h ? _fmt('HH:mm').format(wall) : _fmt('h:mm a').format(wall);

  /// Exemples : `18:00 EAT` · `16:00 CET` · `18:00 EAT · 16:00 CET`.
  /// Si l'appareil est déjà en EAT, le mode dual ne duplique pas l'heure.
  static String hourLabel(DateTime t, AfconTimezonePrefs prefs) {
    final eat = toEat(t);
    final device = toDevice(t);
    final eatStr = '${_hour(eat, prefs.use24h)} $eatLabel';
    final deviceStr = '${_hour(device, prefs.use24h)} ${device.timeZoneName}';

    switch (prefs.mode) {
      case AfconClockMode.eat:
        return eatStr;
      case AfconClockMode.device:
        return deviceStr;
      case AfconClockMode.dual:
        return isDeviceOnEat(t) ? eatStr : '$eatStr · $deviceStr';
    }
  }

  /// Libellé coup d'envoi complet : `Sam 12 juin · 18:00 EAT · 16:00 CET`.
  static String kickoffLabel(
    DateTime t,
    AfconTimezonePrefs prefs, {
    bool withDate = true,
  }) {
    final hour = hourLabel(t, prefs);
    if (!withDate) return hour;
    final date = _capitalize(_fmt('EEE d MMM').format(toEat(t)));
    return '$date · $hour';
  }

  /// En-tête de section calendrier : `Samedi 12 juin 2027`.
  static String dayHeader(DateTime day, AfconTimezonePrefs prefs) =>
      _capitalize(
        _fmt('EEEE d MMMM yyyy').format(dayKey(day, prefs.mode)),
      );

  /// Libellé court pour strip de dates : `Sam 12`.
  static String shortDay(DateTime day, AfconTimezonePrefs prefs) =>
      _capitalize(_fmt('EEE d').format(dayKey(day, prefs.mode)));

  /// Bornes de semaine : `9 – 15 juin 2027`.
  static String weekRange(DateTime first, DateTime last) {
    final a = toEat(first);
    final b = toEat(last);
    if (a.month == b.month) {
      return '${a.day} – ${_fmt('d MMM yyyy').format(b)}';
    }
    return '${_fmt('d MMM').format(a)} – ${_fmt('d MMM yyyy').format(b)}';
  }

  // ─── Compte à rebours ───

  /// Label humain : `J−12`, `Dans 2 h 05`, `Dans 45 min`, `Imminent`.
  static String countdown(DateTime kickoff, DateTime now) {
    final diff = kickoff.difference(now);
    if (diff.isNegative) return 'Imminent';
    final days = dayKey(kickoff, AfconClockMode.eat)
        .difference(dayKey(now, AfconClockMode.eat))
        .inDays;
    if (days >= 1) return 'J−$days';
    if (diff.inHours >= 1) {
      final m = diff.inMinutes % 60;
      return 'Dans ${diff.inHours} h ${m.toString().padLeft(2, '0')}';
    }
    if (diff.inMinutes >= 1) return 'Dans ${diff.inMinutes} min';
    return 'Imminent';
  }

  /// Compte à rebours précis `HH:MM:SS` (héros, horloge 1 s).
  static String preciseCountdown(DateTime kickoff, DateTime now) {
    final diff = kickoff.difference(now);
    if (diff.isNegative) return '00:00:00';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(diff.inHours)}:'
        '${two(diff.inMinutes % 60)}:'
        '${two(diff.inSeconds % 60)}';
  }

  // ─── Persistance Hive (défensive, web-safe) ───

  static Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box<String>(_boxName);
    return Hive.openBox<String>(_boxName);
  }

  static Future<AfconTimezonePrefs> load() async {
    try {
      await ensureInitialized();
      final box = await _box();
      final raw = box.get(_prefsKey);
      if (raw == null) return const AfconTimezonePrefs();
      return AfconTimezonePrefs.fromJson(jsonDecode(raw));
    } catch (e) {
      dev.log('load prefs: $e', name: 'afcon.timezone');
      return const AfconTimezonePrefs();
    }
  }

  static Future<void> save(AfconTimezonePrefs prefs) async {
    try {
      final box = await _box();
      await box.put(_prefsKey, jsonEncode(prefs.toJson()));
    } catch (e) {
      dev.log('save prefs: $e', name: 'afcon.timezone');
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧭 PROVIDERS RIVERPOD
// ═══════════════════════════════════════════════════════════════════════════

class AfconTimezoneNotifier extends StateNotifier<AfconTimezonePrefs> {
  AfconTimezoneNotifier() : super(const AfconTimezonePrefs()) {
    _init();
  }

  Future<void> _init() async {
    final loaded = await AfconTimezoneService.load();
    if (!mounted) return;
    state = loaded;
  }

  Future<void> setMode(AfconClockMode mode) async {
    if (state.mode == mode) return;
    state = state.copyWith(mode: mode);
    await AfconTimezoneService.save(state);
  }

  Future<void> setUse24h(bool value) async {
    if (state.use24h == value) return;
    state = state.copyWith(use24h: value);
    await AfconTimezoneService.save(state);
  }

  /// Cycle dual → EAT → local (bouton de bascule rapide dans l'app bar).
  Future<void> cycleMode() async {
    const order = [
      AfconClockMode.dual,
      AfconClockMode.eat,
      AfconClockMode.device,
    ];
    final next = order[(order.indexOf(state.mode) + 1) % order.length];
    await setMode(next);
  }
}

/// Préférences de fuseau (persistées). Défaut : double affichage, 24 h.
final afconTimezoneProvider =
    StateNotifierProvider<AfconTimezoneNotifier, AfconTimezonePrefs>(
  (ref) => AfconTimezoneNotifier(),
);

/// Horloge économique (30 s) : countdowns des cartes, strips de dates.
/// autoDispose → aucun timer ne survit aux écrans qui ne l'utilisent plus.
final afconClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(
    const Duration(seconds: 30),
    (_) => DateTime.now(),
  );
});

/// Horloge précise (1 s) : héros de match, compte à rebours HH:MM:SS.
final afconPreciseClockProvider =
    StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  );
});

/// Raccourci synchrone : `ref.watch(afconNowProvider)`.
final afconNowProvider = Provider.autoDispose<DateTime>(
  (ref) => ref.watch(afconClockProvider).value ?? DateTime.now(),
);
