// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/providers/afcon_rules_provider.dart
// 📖 PROVIDER RÈGLES — Supabase direct (pattern fanzone) · gating admin strict
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:developer' as dev;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/afcon_rules_models.dart';

const kRulesTable = 'afcon_rules_sections';
const kRulesBucket = 'afcon-rules';

class AfconRulesState {
  final bool loading;
  final String? error;
  final List<AfconRuleSection> sections;
  final bool isAdmin;
  const AfconRulesState({this.loading = false, this.error, this.sections = const [], this.isAdmin = false});

  static const _unset = Object();
  AfconRulesState copyWith({bool? loading, Object? error = _unset, List<AfconRuleSection>? sections, bool? isAdmin}) => AfconRulesState(
        loading: loading ?? this.loading,
        error: identical(error, _unset) ? this.error : error as String?,
        sections: sections ?? this.sections,
        isAdmin: isAdmin ?? this.isAdmin,
      );

  List<AfconRuleSection> get ordered => [...sections]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  List<AfconRuleSection> get active => ordered.where((s) => s.isActive).toList();
}

class AfconRulesNotifier extends Notifier<AfconRulesState> {
  bool _booted = false;
  SupabaseClient? get _db {
    try { return Supabase.instance.client; } catch (_) { return null; }
  }

  @override
  AfconRulesState build() => const AfconRulesState();

  Future<void> ensureLoaded() async {
    if (_booted) return;
    _booted = true;
    await Future.wait([refresh(), checkAdmin()]);
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, error: null);
    final db = _db;
    if (db == null) { state = state.copyWith(loading: false, error: 'Backend indisponible'); return; }
    try {
      final rows = await db.from(kRulesTable).select().order('sort_order', ascending: true).timeout(const Duration(seconds: 20));
      final list = rows.map((r) => AfconRuleSection.fromMap(Map<String, dynamic>.from(r))).toList();
      state = state.copyWith(sections: list, loading: false);
    } catch (e) {
      dev.log('rules refresh: $e', name: 'afcon.rules');
      state = state.copyWith(loading: false, error: 'Table afcon_rules_sections absente : exécutez le SQL fourni.');
    }
  }

  Future<void> checkAdmin() async {
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db == null || uid == null) return;
    try {
      final row = await db.from('profiles').select('role, account_type').eq('id', uid).maybeSingle();
      final role = '${row?['role'] ?? row?['account_type'] ?? ''}'.toLowerCase().trim();
      final admin = role == 'admin' || role == 'supervisor';
      if (admin != state.isAdmin) state = state.copyWith(isAdmin: admin);
    } catch (e) {
      dev.log('rules admin: $e', name: 'afcon.rules');
    }
  }

  Future<void> save(AfconRuleSection s) async {
    final db = _db;
    if (db == null) throw StateError('Backend indisponible');
    final map = s.toMap();
    if (s.id.isEmpty) {
      map.remove('id');
      await db.from(kRulesTable).insert(map);
    } else {
      await db.from(kRulesTable).update(map).eq('id', s.id);
    }
    await refresh();
  }

  Future<void> remove(String id) async {
    final db = _db;
    if (db == null) return;
    await db.from(kRulesTable).delete().eq('id', id);
    await refresh();
  }

  /// Réordonne : échange le sort_order avec le voisin.
  Future<void> move(AfconRuleSection s, int delta) async {
    final list = state.ordered;
    final i = list.indexWhere((e) => e.id == s.id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= list.length) return;
    final other = list[j];
    final db = _db;
    if (db == null) return;
    await db.from(kRulesTable).update({'sort_order': other.sortOrder}).eq('id', s.id);
    await db.from(kRulesTable).update({'sort_order': s.sortOrder}).eq('id', other.id);
    await refresh();
  }

  Future<String> uploadMedia(Uint8List bytes, String ext) async {
    final db = _db;
    if (db == null) throw StateError('Backend indisponible');
    final e = ext.toLowerCase();
    final contentType = switch (e) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'mp4' => 'video/mp4',
      'webm' => 'video/webm',
      'mov' => 'video/quicktime',
      'm4v' => 'video/x-m4v',
      _ => 'image/jpeg',
    };
    final path = 'rule_${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.$e';
    await db.storage.from(kRulesBucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType)).timeout(const Duration(seconds: 120));
    return db.storage.from(kRulesBucket).getPublicUrl(path);
  }
}

final afconRulesProvider = NotifierProvider<AfconRulesNotifier, AfconRulesState>(AfconRulesNotifier.new);
