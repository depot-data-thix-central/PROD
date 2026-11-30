// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/core/afcon_hero_settings.dart
// 🖼️ Réglages du hero banner CAN 2027 (photos auto-scroll, éditables ADMIN)
// Table : afcon_hero_settings (1 ligne, id = 1) · Bucket : afcon_hero
// Lecture : tout le monde · Écriture : rôle admin (RLS serveur).
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String kAfconHeroBucket = 'afcon_hero';
const String kAfconHeroTable = 'afcon_hero_settings';
const int kAfconHeroMaxImages = 10;

@immutable
class AfconHeroSettings {
  final List<String> images;
  final int intervalSeconds;
  final bool fitContain; // true = photo entière (sans recadrage)

  const AfconHeroSettings({
    required this.images,
    required this.intervalSeconds,
    required this.fitContain,
  });

  static const AfconHeroSettings defaults = AfconHeroSettings(
    images: <String>[],
    intervalSeconds: 5,
    fitContain: false,
  );

  AfconHeroSettings copyWith({
    List<String>? images,
    int? intervalSeconds,
    bool? fitContain,
  }) {
    return AfconHeroSettings(
      images: images ?? this.images,
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      fitContain: fitContain ?? this.fitContain,
    );
  }

  factory AfconHeroSettings.fromMap(Map<String, dynamic> m) {
    final raw = m['images'];
    final images = raw is List
        ? raw
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.startsWith('https://'))
            .toList()
        : <String>[];
    final interval =
        ((m['interval_seconds'] as num?)?.toInt() ?? defaults.intervalSeconds)
            .clamp(3, 15)
            .toInt();
    return AfconHeroSettings(
      images: images,
      intervalSeconds: interval,
      fitContain: (m['fit_contain'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': 1,
        'images': images,
        'interval_seconds': intervalSeconds,
        'fit_contain': fitContain,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
}

class AfconHeroController extends ChangeNotifier {
  AfconHeroSettings _saved = AfconHeroSettings.defaults;
  AfconHeroSettings? _preview;
  bool _isAdmin = false;

  SupabaseClient get _db => Supabase.instance.client;

  /// Réglages affichés (aperçu en direct pendant l'édition admin).
  AfconHeroSettings get settings => _preview ?? _saved;
  AfconHeroSettings get saved => _saved;
  bool get isAdmin => _isAdmin;

  Future<void> loadSettings() async {
    try {
      final row = await _db
          .from(kAfconHeroTable)
          .select()
          .eq('id', 1)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));
      if (row != null) {
        _saved = AfconHeroSettings.fromMap(Map<String, dynamic>.from(row));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AfconHero] ⚠️ load failed (non-critical): $e');
    }
  }

  /// Admin strict : role (ou account_type) == 'admin'.
  Future<void> refreshAdmin() async {
    final user = _db.auth.currentUser;
    var next = false;
    if (user != null) {
      try {
        final data = await _db
            .from('profiles')
            .select('role, account_type')
            .eq('id', user.id)
            .maybeSingle()
            .timeout(const Duration(seconds: 15));
        if (data != null) {
          final role = (data['role'] ?? data['account_type'] ?? '')
              .toString()
              .toLowerCase()
              .trim();
          next = role == 'admin';
        }
      } catch (e) {
        debugPrint('[AfconHero] ⚠️ admin check failed (non-critical): $e');
      }
    }
    if (next != _isAdmin) {
      _isAdmin = next;
      notifyListeners();
    }
  }

  void setPreview(AfconHeroSettings s) {
    _preview = s;
    notifyListeners();
  }

  void clearPreview() {
    if (_preview == null) return;
    _preview = null;
    notifyListeners();
  }

  Future<String> uploadImage(Uint8List bytes, String ext) async {
    final e = ext.toLowerCase();
    final contentType = e == 'png'
        ? 'image/png'
        : e == 'webp'
            ? 'image/webp'
            : 'image/jpeg';
    final path = 'hero_${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.$e';
    await _db.storage
        .from(kAfconHeroBucket)
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType))
        .timeout(const Duration(seconds: 60));
    return _db.storage.from(kAfconHeroBucket).getPublicUrl(path);
  }

  Future<void> save(AfconHeroSettings next) async {
    await _db
        .from(kAfconHeroTable)
        .upsert(next.toMap())
        .timeout(const Duration(seconds: 20));

    final removed = _saved.images.where((u) => !next.images.contains(u)).toList();
    _saved = next;
    _preview = null;
    notifyListeners();

    final paths = removed.map(_storagePath).whereType<String>().toList();
    if (paths.isNotEmpty) {
      try {
        await _db.storage.from(kAfconHeroBucket).remove(paths);
      } catch (e) {
        debugPrint('[AfconHero] ⚠️ storage cleanup failed (non-critical): $e');
      }
    }
  }

  String? _storagePath(String url) {
    const marker = '/$kAfconHeroBucket/';
    final i = url.indexOf(marker);
    if (i < 0) return null;
    final p = url.substring(i + marker.length).split('?').first;
    return Uri.decodeComponent(p);
  }
}
