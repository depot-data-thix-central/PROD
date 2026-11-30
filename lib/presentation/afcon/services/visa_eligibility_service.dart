// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/visa_eligibility_service.dart
// 🛂 SERVICE VISA — Edge Function Supabase + fallback local
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/visa_models.dart';
import 'supabase_edge_service.dart';

class VisaEligibilityService {
  VisaEligibilityService({required this.supabase})
      : _edgeService = SupabaseEdgeService(supabase: supabase);

  final SupabaseClient supabase;
  final SupabaseEdgeService _edgeService;

  static const String _hiveBoxName = 'afcon_visa';
  static const String _hiveCacheKey = 'visa_cache_v1';
  static const Duration _cacheTtl = Duration(hours: 6);

  // ═══════════════════════════════════════════════════════════════════════
  // 🧠 VÉRIFICATION D'ÉLIGIBILITÉ
  // ═══════════════════════════════════════════════════════════════════════

  Future<VisaEligibilityResponse> check({
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    required bool hasPassport,
  }) async {
    if (!hasPassport) throw Exception('Passeport valide requis.');
    if (stayDays < 1 || stayDays > 365) throw Exception('Durée invalide (1–365 jours).');

    try {
      // 1) Appel Edge Function
      final data = await _edgeService.checkVisa(
        nationality: nationality,
        residence: residence,
        purpose: purpose,
        stayDays: stayDays,
        hasPassport: hasPassport,
      );

      final results = (data['results'] as List)
          .map((e) => VisaResult.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      return VisaEligibilityResponse(
        summary: data['summary'] ?? '',
        results: results,
        checkedAt: DateTime.parse(data['checked_at']),
        eastAfricaVisaEligible: data['east_africa_visa_eligible'] ?? false,
      );
    } catch (e) {
      dev.log('edge check failed, using local: $e', name: 'afcon.visa');
      // 2) Fallback local
      return _computeLocalResponse(nationality, residence, stayDays);
    }
  }

  VisaEligibilityResponse _computeLocalResponse(
      String nationality, String residence, int stayDays) {
    final results = <VisaResult>[];
    var eatvEligible = false;

    for (final dest in DestinationCountry.values) {
      final rule = _computeLocalRule(dest, nationality, residence, stayDays);
      results.add(rule);
      if (dest == DestinationCountry.kenya && _isEATVEligible(nationality)) {
        eatvEligible = true;
      }
    }

    if (eatvEligible) {
      for (var i = 0; i < results.length; i++) {
        final r = results[i];
        results[i] = VisaResult(
          destination: r.destination,
          countryName: r.countryName,
          nationality: r.nationality,
          residence: r.residence,
          visaType: r.visaType,
          eligible: r.eligible,
          processingTime: r.processingTime,
          cost: r.cost,
          stayLimitDays: r.stayLimitDays,
          requiredDocuments: r.requiredDocuments,
          steps: r.steps,
          officialUrl: r.officialUrl,
          warnings: r.warnings,
          confidence: r.confidence,
          isEastAfricaVisa: true,
          groupVisaInfo: '💡 East Africa Tourist Visa (EATV) : 100 USD → KE + TZ + UG + RW + BI',
        );
      }
    }

    return VisaEligibilityResponse(
      summary: _buildSummary(results, stayDays, eatvEligible),
      results: results,
      checkedAt: DateTime.now(),
      eastAfricaVisaEligible: eatvEligible,
    );
  }

  bool _isEATVEligible(String nationality) {
    const eatvCountries = {
      'US', 'CA', 'GB', 'IE', 'FR', 'DE', 'IT', 'ES', 'PT', 'NL', 'BE', 'LU',
      'AT', 'CH', 'SE', 'NO', 'DK', 'FI', 'IS', 'PL', 'CZ', 'SK', 'HU', 'RO',
      'BG', 'HR', 'SI', 'EE', 'LV', 'LT', 'MT', 'CY', 'GR', 'AU', 'NZ', 'JP',
      'KR', 'SG', 'MY', 'TH', 'IN', 'CN', 'HK', 'TW', 'ZA', 'BR', 'MX', 'AR',
      'CL', 'CO', 'PE', 'AE', 'SA', 'QA', 'KW', 'BH', 'OM', 'UA', 'RU', 'IL',
      'TR', 'EG', 'MA', 'TN', 'DZ', 'NG', 'GH', 'SN', 'CI', 'CM',
    };
    return eatvCountries.contains(nationality);
  }

  VisaResult _computeLocalRule(DestinationCountry dest, String nationality,
      String residence, int stayDays) {
    final docs = <String>[
      'Passeport valide 6 mois après la date de retour',
      'Billet retour ou de continuation',
      'Preuve d\'hébergement ou réservation',
      'Billet de match CAN 2027 (si applicable)',
      'Preuve de moyens financiers (relevé bancaire)',
    ];
    final warnings = <String>[
      'Informations indicatives — vérifiez toujours le site officiel.',
      'Vaccination fièvre jaune obligatoire selon votre pays de résidence.',
    ];
    final steps = <String>[];

    VisaType type;
    String cost;
    String processingTime;
    int? stayLimit;
    bool eligible = true;
    String url;

    if (dest == DestinationCountry.kenya) {
      url = 'https://www.etakenya.go.ke';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'SG', 'AE', 'ZA'].contains(nationality)) {
        type = VisaType.eta;
        cost = '~34 USD';
        processingTime = '3 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Créer un compte sur etakenya.go.ke',
          'Remplir le formulaire eTA (photo + justificatifs)',
          'Payer par carte (~34 USD)',
          'Recevoir l\'eTA par email sous 72 h',
        ]);
      } else {
        type = VisaType.evisa;
        cost = '~51 USD';
        processingTime = '5–7 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Créer un compte sur evisa.go.ke',
          'Télécharger photo passeport + photo d\'identité',
          'Payer en ligne (~51 USD pour entrée unique)',
          'Imprimer l\'eVisa approuvé',
        ]);
      }
    } else if (dest == DestinationCountry.tanzania) {
      url = 'https://visa.immigration.go.tz';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'AE', 'ZA'].contains(nationality)) {
        type = VisaType.visaOnArrival;
        cost = '~50 USD';
        processingTime = 'À l\'aéroport';
        stayLimit = 90;
        steps.addAll([
          'Préparer 50 USD en espèces (billets récents)',
          'Remplir le formulaire d\'arrivée',
          'Présenter passeport + billet + hébergement',
        ]);
      } else {
        type = VisaType.evisa;
        cost = '~50 USD';
        processingTime = '10–15 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visa.immigration.go.tz',
          'Télécharger les pièces requises',
          'Payer en ligne et attendre l\'approbation',
          'Imprimer le visa approuvé',
        ]);
      }
    } else {
      url = 'https://visas.immigration.go.ug';
      if (CountryInfo.eastAfricaCommunity.contains(nationality)) {
        type = VisaType.visaFree;
        cost = 'Gratuit (EAC)';
        processingTime = 'Immédiat';
        stayLimit = 90;
      } else if (['US', 'CA', 'GB', 'AU', 'NZ', 'JP', 'AE', 'ZA'].contains(nationality)) {
        type = VisaType.evisa;
        cost = '~50 USD';
        processingTime = '3–5 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visas.immigration.go.ug',
          'Télécharger passeport + photo + billet',
          'Payer en ligne (~50 USD)',
          'Imprimer la lettre d\'autorisation',
        ]);
      } else {
        type = VisaType.evisa;
        cost = '~50 USD';
        processingTime = '5–7 jours ouvrés';
        stayLimit = 90;
        steps.addAll([
          'Postuler sur visas.immigration.go.ug',
          'Fournir les documents requis',
          'Payer en ligne',
          'Présenter l\'autorisation imprimée à l\'arrivée',
        ]);
      }
    }

    if (stayDays > (stayLimit ?? 999)) {
      eligible = false;
      warnings.add('Durée demandée ($stayDays j) supérieure au séjour max autorisé (${stayLimit ?? 90} j).');
    }

    return VisaResult(
      destination: dest,
      countryName: dest.label,
      nationality: nationality,
      residence: residence,
      visaType: type,
      eligible: eligible,
      processingTime: processingTime,
      cost: cost,
      stayLimitDays: stayLimit,
      requiredDocuments: docs,
      steps: steps,
      officialUrl: url,
      warnings: warnings,
      confidence: 0.85,
    );
  }

  String _buildSummary(List<VisaResult> results, int stayDays, bool eatv) {
    final allFree = results.every((r) => r.visaType == VisaType.visaFree);
    final allEligible = results.every((r) => r.eligible);
    final anyEvisa = results.any((r) => r.visaType == VisaType.evisa);

    if (!allEligible) return '⚠️ Certains pays nécessitent un visa spécifique pour $stayDays jours de séjour.';
    if (allFree) return '✅ Aucun visa requis pour votre nationalité dans les 3 pays hôtes.';
    if (eatv && anyEvisa) return '💡 East Africa Tourist Visa recommandé : 1 visa pour les 3 pays + Rwanda + Burundi.';
    if (anyEvisa) return '📱 e-Visa requis pour au moins un pays. Postulez en ligne au moins 7 jours avant le départ.';
    return '✅ Vous êtes éligible aux 3 pays hôtes. Vérifiez les documents requis.';
  }
// ═══════════════════════════════════════════════════════════════════════
  // ⚙️ ADMIN : overrides (via Supabase directement)
  // ═══════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> listOverrides() async {
    try {
      final res = await supabase
          .from('visa_overrides')
          .select('*')
          .order('updated_at', ascending: false);
      return List<Map<String, dynamic>>.from(
          (res as List).map((e) => Map<String, dynamic>.from(e as Map)));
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

  Future<void> deleteOverride(
      DestinationCountry destination, String nationality) async {
    await supabase
        .from('visa_overrides')
        .delete()
        .eq('destination_iso2', destination.iso2)
        .eq('nationality_iso2', nationality);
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
      final data = await _edgeService.submitAssistance(
        nationality: nationality,
        email: email,
        phone: phone,
        message: message,
      );

      // 2) Appel IA pour enrichir la réponse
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
      final res = await supabase
          .from('assistance_requests')
          .select('*')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      dev.log('get requests error: $e', name: 'afcon.visa');
      return [];
    }
  }

  Future<void> answerAssistance(String id, String response) async {
    await supabase
        .from('assistance_requests')
        .update({'status': 'answered', 'response': response, 'answered_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  }

  Future<void> closeAssistance(String id) async {
    await supabase
        .from('assistance_requests')
        .update({'status': 'closed'})
        .eq('id', id);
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
    // Suppression côté client uniquement (historique serveur conservé)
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
