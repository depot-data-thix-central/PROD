// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/visa_eligibility_service.dart
// 🛂 SERVICE VISA
// ─ check()  : moteur local + overrides admin (instantané, hors-ligne)
// ─ verify() : Edge Function "visa" → Tavily (sources web) puis Mistral
//             (analyse JSON validée) → fusion dans le rapport local
// ─ checkLegacy() : compatibilité avec visa_eligibility_sheet.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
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
  // 🧠 ÉTAPE 1 — RÉSULTAT LOCAL IMMÉDIAT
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

    final common = await loadCommonVisa();
    return _assemble(nat: nat, res: res, purpose: purpose, stayDays: stayDays, results: results, common: common);
  }

  VisaReport _assemble({
    required String nat,
    required String res,
    required String purpose,
    required int stayDays,
    required List<VisaRuling> results,
    required CanCommonVisa common,
    DateTime? checkedAt,
    bool aiChecked = false,
  }) {
    var totalMin = 0.0;
    var totalMax = 0.0;
    DateTime? latest;
    for (final r in results) {
      totalMin += r.costMin;
      totalMax += r.costMax;
      if (r.verifiedAt != null && (latest == null || r.verifiedAt!.isAfter(latest))) latest = r.verifiedAt;
    }
    return VisaReport(
      nationality: nat,
      residence: res,
      purpose: purpose,
      stayDays: stayDays,
      checkedAt: checkedAt ?? DateTime.now(),
      results: results,
      eatvHint: VisaRulesEngine.eatvHint(results),
      totalMin: totalMin,
      totalMax: totalMax,
      common: common,
      aiChecked: aiChecked,
      verifiedAt: latest,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // 🌐 ÉTAPE 2 — VÉRIFICATION (Tavily → Mistral) PAR L'EDGE FUNCTION
  // ═══════════════════════════════════════════════════════════════════════

  /// Renvoie le rapport enrichi ; en cas d'échec réseau/serveur, renvoie le rapport local inchangé.
  Future<VisaReport> verify(VisaReport base, {String lang = 'fr'}) async {
    try {
      final res = await supabase.functions.invoke('visa', body: {
        'action': 'check',
        'nationality': base.nationality,
        'residence': base.residence,
        'purpose': base.purpose,
        'stay_days': base.stayDays,
        'has_passport': true,
        'lang': lang,
      }).timeout(const Duration(seconds: 45));

      dynamic d = res.data;
      if (d is String) d = jsonDecode(d);
      if (d is! Map || d['results'] is! List) return base;

      final remote = <String, Map<String, dynamic>>{};
      for (final e in (d['results'] as List)) {
        final m = Map<String, dynamic>.from(e as Map);
        remote['${m['destination']}'] = m;
      }

      var any = false;
      final results = <VisaRuling>[];
      for (final r in base.results) {
        final v = remote[r.destination.iso2];
        if (v == null) {
          results.add(r);
          continue;
        }
        final out = VisaRulesEngine.applyVerified(r, v, nationality: base.nationality, residence: base.residence, purpose: base.purpose, stayDays: base.stayDays);
        if (out.verified) any = true;
        results.add(out);
      }

      return _assemble(
        nat: base.nationality,
        res: base.residence,
        purpose: base.purpose,
        stayDays: base.stayDays,
        results: results,
        common: base.common,
        checkedAt: base.checkedAt,
        aiChecked: any,
      );
    } catch (e) {
      dev.log('verify failed (local result kept): $e', name: 'afcon.visa');
      return base;
    }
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
  // 🔁 COMPATIBILITÉ : ancien format pour visa_eligibility_sheet.dart
  // ═══════════════════════════════════════════════════════════════════════

  Future<VisaEligibilityResponse> checkLegacy({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    var report = await check(nationality: nationality, residence: residence, purpose: purpose, stayDays: stayDays, hasPassport: hasPassport);
    report = await verify(report, lang: 'fr');

    const fr = <String, String>{
      'dc_passport': 'Passeport valide 6 mois après le retour (2 pages vierges)',
      'dc_return': 'Billet retour ou de continuation',
      'dc_lodging': "Réservation d'hébergement",
      'dc_match': 'Billet de match CAN 2027',
      'dc_funds': 'Preuve de moyens financiers',
      'dc_photo': "Photo d'identité numérique",
      'dc_yellow': 'Certificat de vaccination fièvre jaune',
      'dc_form': 'Formulaire de demande de visa complété',
      'dc_fee_receipt': 'Reçu de paiement des frais',
      'st_free_1': 'Présentez votre passeport valide à la frontière.',
      'st_free_2': 'Gardez billet retour, hébergement et billet de match à portée.',
      'st_arr_1': 'Préparez les frais en USD ou par carte.',
      'st_arr_2': "Remplissez le formulaire d'arrivée à l'aéroport.",
      'st_arr_3': 'Présentez passeport, billet retour et hébergement.',
      'st_on_1': 'Créez un compte sur le portail officiel.',
      'st_on_2': 'Téléversez passeport, photo et itinéraire.',
      'st_on_3': 'Payez les frais officiels en ligne.',
      'st_on_4': "Imprimez l'autorisation et gardez-la avec vous.",
      'st_emb_1': "Contactez l'ambassade ou le consulat dans votre pays de résidence.",
      'st_emb_2': 'Prenez rendez-vous et déposez le dossier complet.',
      'st_emb_3': 'Payez les frais consulaires et attendez le traitement.',
      'st_emb_4': 'Récupérez le visa et vérifiez les dates avant de réserver vos vols.',
      'w_indicative': 'Informations indicatives : confirmez sur le site officiel avant de voyager.',
      'w_yellow_all': "Ouganda : certificat de fièvre jaune exigé à l'entrée.",
      'w_yellow_cond': 'Fièvre jaune : exigée si vous venez ou transitez par un pays à risque.',
      'w_eta_before': "Kenya : l'eTA doit être obtenue AVANT le départ.",
      'w_ug_no_voa': "Ouganda : visa à l'arrivée non garanti, obtenez l'e-visa avant de partir.",
      'w_restricted': 'Nationalité soumise à vérification renforcée : demande via ambassade.',
      'w_africa_kenya': "Kenya : exemption d'eTA des Africains annoncée en 2025, à confirmer.",
      'w_cd_confirm': "RDC : les exemptions régionales (EAC) évoluent, confirmez auprès de l'immigration.",
      'w_eac_free': "Citoyens de l'EAC : entrée sans visa avec un passeport valide.",
      'w_stay': 'Durée de séjour demandée supérieure au maximum autorisé.',
      'w_official_only': 'Ne payez que sur les sites gouvernementaux officiels.',
    };
    List<String> tr(List<String> keys) => [for (final k in keys) fr[k] ?? k];

    VisaType typeOf(VisaMode m) {
      switch (m) {
        case VisaMode.free:
          return VisaType.visaFree;
        case VisaMode.arrival:
          return VisaType.visaOnArrival;
        case VisaMode.online:
        case VisaMode.embassy:
          return VisaType.evisa;
      }
    }

    String costOf(VisaRuling r) {
      if (r.costText != null && r.costText!.isNotEmpty) return r.costText!;
      if (r.costMax == 0) return 'Gratuit';
      if (r.costMin == r.costMax) return '≈ ${r.costMax.toStringAsFixed(0)} USD';
      return '≈ ${r.costMin.toStringAsFixed(0)}–${r.costMax.toStringAsFixed(0)} USD';
    }

    String delayOf(VisaRuling r) {
      if (r.delayText != null && r.delayText!.isNotEmpty) return r.delayText!;
      if (r.delayMax == 0) return 'Immédiat';
      return '${r.delayMin}–${r.delayMax} jours';
    }

    final results = [
      for (final r in report.results)
        VisaResult(
          destination: r.destination,
          countryName: r.destination.label,
          nationality: report.nationality,
          residence: report.residence,
          visaType: typeOf(r.mode),
          eligible: r.eligible,
          processingTime: delayOf(r),
          cost: costOf(r),
          stayLimitDays: r.stayLimitDays,
          requiredDocuments: [...tr(r.docKeys), ...r.rawDocs],
          steps: [...tr(r.stepKeys), ...r.rawSteps],
          officialUrl: r.officialUrl,
          warnings: [...tr(r.warnKeys), ...r.rawWarnings],
          confidence: r.confidence,
          isEastAfricaVisa: report.eatvHint,
          groupVisaInfo: report.eatvHint ? '💡 East Africa Tourist Visa (EATV) : ~100 USD → KE + UG + RW (Tanzanie non incluse)' : null,
        ),
    ];

    final fees = report.totalMax == 0 ? 'aucun frais' : '≈ ${report.totalMax.toStringAsFixed(0)} USD';
    return VisaEligibilityResponse(
      summary: report.eatvHint
          ? 'Autorisations en ligne requises. Le East Africa Tourist Visa (KE + UG + RW) peut être étudié.'
          : 'Frais officiels estimés pour les 3 pays hôtes : $fees.',
      results: results,
      checkedAt: report.checkedAt,
      eastAfricaVisaEligible: report.eatvHint,
    );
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
