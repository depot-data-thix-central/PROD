// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/visa_eligibility_service.dart
// 🛂 SERVICE VISA — moteur de règles local + overrides admin + historique
// ─ Éligibilité calculée par VisaRulesEngine (visa_rules.dart)
// ─ Overrides admin (table visa_overrides) appliqués par-dessus
// ─ Visa commun CAN 2027 (table visa_config)
// ─ Historique / assistance / IA via l'Edge Function "visa" (inchangée)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:developer' as dev;

import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/visa_rules.dart';
import '../models/visa_models.dart';
import 'supabase_edge_service.dart';

class VisaEligibilityService {
  VisaEligibilityService({required this.supabase}) : _edgeService = SupabaseEdgeService(supabase: supabase);

  final SupabaseClient supabase;
  final SupabaseEdgeService _edgeService;

  static const String _hiveBoxName = 'afcon_visa';

  // ═══════════════════════════════════════════════════════════════════════
  // 🧠 VÉRIFICATION D'ÉLIGIBILITÉ
  // ═══════════════════════════════════════════════════════════════════════

  Future<VisaReport> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    if (!hasPassport) throw Exception('Passeport valide requis.');
    if (stayDays < 1 || stayDays > 365) throw Exception('Durée invalide (1–365 jours).');

    final nat = nationality.toUpperCase();
    final res = residence.toUpperCase();

    final overrides = await _overridesFor(nat);
    final results = <VisaRuling>[];
    for (final dest in DestinationCountry.values) {
      var r = VisaRulesEngine.evaluate(dest: dest, nationality: nat, residence: res, purpose: purpose, stayDays: stayDays);
      final o = overrides['${dest.iso2}:$nat'];
      if (o != null) r = VisaRulesEngine.applyOverride(r, o, stayDays);
      results.add(r);
    }

    var totalMin = 0.0;
    var totalMax = 0.0;
    for (final r in results) {
      totalMin += r.costMin;
      totalMax += r.costMax;
    }

    final common = await loadCommonVisa();

    final report = VisaReport(
      nationality: nat,
      residence: res,
      purpose: purpose,
      stayDays: stayDays,
      checkedAt: DateTime.now(),
      results: results,
      eatvHint: VisaRulesEngine.eatvHint(results),
      totalMin: totalMin,
      totalMax: totalMax,
      common: common,
    );

    // Historique serveur (best effort, n'impacte jamais le résultat)
    unawaited(_logHistory(nat, res, purpose, stayDays, hasPassport));
    return report;
  }

  Future<Map<String, Map<String, dynamic>>> _overridesFor(String nationality) async {
    try {
      final rows = await supabase.from('visa_overrides').select('*').eq('nationality_iso2', nationality);
      final map = <String, Map<String, dynamic>>{};
      for (final r in (rows as List)) {
        final m = Map<String, dynamic>.from(r as Map);
        map['${m['destination_iso2']}:${m['nationality_iso2']}'] = m;
      }
      return map;
    } catch (e) {
      dev.log('overrides read: $e', name: 'afcon.visa');
      return {};
    }
  }

  Future<void> _logHistory(String nat, String res, String purpose, int stayDays, bool hasPassport) async {
    try {
      await _edgeService.checkVisa(nationality: nat, residence: res, purpose: purpose, stayDays: stayDays, hasPassport: hasPassport);
    } catch (e) {
      dev.log('history log failed: $e', name: 'afcon.visa');
    }
  }

  /// Visa commun CAN 2027 : inactif par défaut, activable par l'admin (table visa_config).
  Future<CanCommonVisa> loadCommonVisa() async {
    try {
      final row = await supabase.from('visa_config').select('value').eq('key', 'can_common_visa').maybeSingle();
      if (row != null && row['value'] is Map) {
        return CanCommonVisa.fromJson(Map<String, dynamic>.from(row['value'] as Map));
      }
    } catch (e) {
      dev.log('common visa read: $e', name: 'afcon.visa');
    }
    return const CanCommonVisa();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // ⚙️ ADMIN : overrides (via Supabase directement)
  // ═══════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> listOverrides() async {
    try {
      final res = await supabase.from('visa_overrides').select('*').order('updated_at', ascending: false);
      return List<Map<String, dynamic>>.from((res as List).map((e) => Map<String, dynamic>.from(e as Map)));
    } catch (e) {
      dev.log('list overrides: $e', name: 'afcon.visa');
      return [];
    }
  }

  Future<void> upsertOverride({
    required DestinationCountry destination,
    required String nationality,
    required VisaType visaType,
    required bool eligible,
    String? processingTime,
    String? cost,
    int? stayLimitDays,
    List<String> requiredDocs = const [],
    List<String> steps = const [],
    String? officialUrl,
    List<String> warnings = const [],
  }) async {
    await supabase.from('visa_overrides').upsert({
      'destination_iso2': destination.iso2,
      'nationality_iso2': nationality,
      'visa_type': visaType.name,
      'eligible': eligible,
      'processing_time': processingTime,
      'cost': cost,
      'stay_limit_days': stayLimitDays,
      'required_docs': requiredDocs,
      'steps': steps,
      'official_url': officialUrl,
      'warnings': warnings,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'destination_iso2,nationality_iso2');
  }

  Future<void> deleteOverride(DestinationCountry destination, String nationality) async {
    await supabase.from('visa_overrides').delete().eq('destination_iso2', destination.iso2).eq('nationality_iso2', nationality);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 📨 ASSISTANCE AVEC IA
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> submitAssistanceRequest({
    required String message,
    required String nationality,
    required String email,
    required String phone,
  }) async {
    if (message.trim().length < 10) throw Exception('Message trop court.');
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) throw Exception('Email invalide.');
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 8) throw Exception('Numéro invalide.');

    try {
      final data = await _edgeService.submitAssistance(nationality: nationality, email: email, phone: phone, message: message);

      try {
        await _edgeService.getAiAnswer(
          nationality: nationality,
          destination: 'Kenya, Tanzania, Uganda',
          message: message,
          requestId: data['request_id'],
        );
      } catch (e) {
        dev.log('ai enrichment failed: $e', name: 'afcon.visa');
      }
    } catch (e) {
      dev.log('assistance error: $e', name: 'afcon.visa');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAssistanceRequests({String? status}) async {
    try {
      final res = await supabase.from('assistance_requests').select('*').order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      dev.log('get requests error: $e', name: 'afcon.visa');
      return [];
    }
  }

  Future<void> answerAssistance(String id, String response) async {
    await supabase.from('assistance_requests').update({'status': 'answered', 'response': response, 'answered_at': DateTime.now().toIso8601String()}).eq('id', id);
  }

  Future<void> closeAssistance(String id) async {
    await supabase.from('assistance_requests').update({'status': 'closed'}).eq('id', id);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 💾 HISTORIQUE
  // ═══════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getHistory() async {
    try {
      return await _edgeService.getHistory();
    } catch (e) {
      dev.log('history error: $e', name: 'afcon.visa');
      return [];
    }
  }

  Future<void> clearHistory() async {
    try {
      final box = await _box();
      await box.delete('local_history');
    } catch (_) {}
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🧰 HELPERS
  // ═══════════════════════════════════════════════════════════════════════

  Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(_hiveBoxName)) return Hive.box<String>(_hiveBoxName);
    return Hive.openBox<String>(_hiveBoxName);
  }

  void dispose() {}
}
