// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/core/visa_rules.dart
// 🛂 MOTEUR DE RÈGLES VISA CAN 2027 (Kenya · Tanzanie · Ouganda)
// ─ 4 modes : sans visa · à l'arrivée · en ligne (eTA / e-visa) · ambassade
// ─ Coûts officiels approximatifs (USD) · délais · documents · étapes
// ─ Les textes sont des CLÉS traduites par la page (5 langues)
// ─ Données indicatives : à vérifier sur les sites officiels (voir warnings)
// ═══════════════════════════════════════════════════════════════════════════

import '../models/visa_models.dart';

enum VisaMode { free, arrival, online, embassy }

extension VisaModeX on VisaMode {
  String get emoji {
    switch (this) {
      case VisaMode.free:
        return '🟢';
      case VisaMode.arrival:
        return '🛬';
      case VisaMode.online:
        return '💻';
      case VisaMode.embassy:
        return '🏛️';
    }
  }

  String get labelKey {
    switch (this) {
      case VisaMode.free:
        return 'mode_free';
      case VisaMode.arrival:
        return 'mode_arrival';
      case VisaMode.online:
        return 'mode_online';
      case VisaMode.embassy:
        return 'mode_embassy';
    }
  }
}

/// Visa commun CAN 2027 (configurable par l'admin via la table visa_config).
class CanCommonVisa {
  const CanCommonVisa({
    this.active = false,
    this.name = '',
    this.cost = '',
    this.url = '',
    this.countries = const [],
    this.note = '',
  });

  final bool active;
  final String name;
  final String cost;
  final String url;
  final List<String> countries;
  final String note;

  factory CanCommonVisa.fromJson(Map<String, dynamic> j) {
    return CanCommonVisa(
      active: j['active'] == true,
      name: '${j['name'] ?? ''}',
      cost: '${j['cost'] ?? ''}',
      url: '${j['url'] ?? ''}',
      countries: j['countries'] is List ? (j['countries'] as List).map((e) => '$e').toList() : const [],
      note: '${j['note'] ?? ''}',
    );
  }
}

/// Résultat pour UN pays hôte.
class VisaRuling {
  const VisaRuling({
    required this.destination,
    required this.mode,
    this.alternatives = const [],
    this.eligible = true,
    required this.costMin,
    required this.costMax,
    required this.delayMin,
    required this.delayMax,
    this.stayLimitDays = 90,
    required this.officialUrl,
    required this.portalHost,
    this.docKeys = const [],
    this.stepKeys = const [],
    this.warnKeys = const [],
    this.rawDocs = const [],
    this.rawSteps = const [],
    this.rawWarnings = const [],
    this.costText,
    this.delayText,
    this.confidence = 0.85,
    this.fromOverride = false,
  });

  final DestinationCountry destination;
  final VisaMode mode;
  final List<VisaMode> alternatives;
  final bool eligible;
  final double costMin;
  final double costMax;
  final int delayMin;
  final int delayMax;
  final int stayLimitDays;
  final String officialUrl;
  final String portalHost;
  final List<String> docKeys;
  final List<String> stepKeys;
  final List<String> warnKeys;
  final List<String> rawDocs;
  final List<String> rawSteps;
  final List<String> rawWarnings;
  final String? costText;
  final String? delayText;
  final double confidence;
  final bool fromOverride;

  VisaRuling copyWith({
    VisaMode? mode,
    List<VisaMode>? alternatives,
    bool? eligible,
    String? costText,
    String? delayText,
    int? stayLimitDays,
    String? officialUrl,
    List<String>? docKeys,
    List<String>? stepKeys,
    List<String>? warnKeys,
    List<String>? rawDocs,
    List<String>? rawSteps,
    List<String>? rawWarnings,
    double? confidence,
    bool? fromOverride,
  }) {
    return VisaRuling(
      destination: destination,
      mode: mode ?? this.mode,
      alternatives: alternatives ?? this.alternatives,
      eligible: eligible ?? this.eligible,
      costMin: costMin,
      costMax: costMax,
      delayMin: delayMin,
      delayMax: delayMax,
      stayLimitDays: stayLimitDays ?? this.stayLimitDays,
      officialUrl: officialUrl ?? this.officialUrl,
      portalHost: portalHost,
      docKeys: docKeys ?? this.docKeys,
      stepKeys: stepKeys ?? this.stepKeys,
      warnKeys: warnKeys ?? this.warnKeys,
      rawDocs: rawDocs ?? this.rawDocs,
      rawSteps: rawSteps ?? this.rawSteps,
      rawWarnings: rawWarnings ?? this.rawWarnings,
      costText: costText ?? this.costText,
      delayText: delayText ?? this.delayText,
      confidence: confidence ?? this.confidence,
      fromOverride: fromOverride ?? this.fromOverride,
    );
  }
}

/// Rapport complet (3 pays hôtes).
class VisaReport {
  const VisaReport({
    required this.nationality,
    required this.residence,
    required this.purpose,
    required this.stayDays,
    required this.checkedAt,
    required this.results,
    required this.eatvHint,
    required this.totalMin,
    required this.totalMax,
    required this.common,
  });

  final String nationality;
  final String residence;
  final String purpose;
  final int stayDays;
  final DateTime checkedAt;
  final List<VisaRuling> results;
  final bool eatvHint;
  final double totalMin;
  final double totalMax;
  final CanCommonVisa common;
}

class VisaRulesEngine {
  VisaRulesEngine._();

  // ─── Groupes de pays ───────────────────────────────────────────────────
  static const Set<String> _africa = {
    'DZ', 'AO', 'BJ', 'BW', 'BF', 'BI', 'CV', 'CM', 'CF', 'TD', 'KM', 'CG', 'CD', 'CI', 'DJ', 'EG', 'GQ', 'ER',
    'SZ', 'ET', 'GA', 'GM', 'GH', 'GN', 'GW', 'KE', 'LS', 'LR', 'LY', 'MG', 'MW', 'ML', 'MR', 'MU', 'MA', 'MZ',
    'NA', 'NE', 'NG', 'RW', 'ST', 'SN', 'SC', 'SL', 'SO', 'ZA', 'SS', 'SD', 'TZ', 'TG', 'TN', 'UG', 'ZM', 'ZW',
  };

  static const Set<String> _eac = {'KE', 'TZ', 'UG', 'RW', 'BI', 'SS', 'CD', 'SO'};

  /// Nationalités souvent soumises à un dépôt via ambassade / vérification renforcée.
  static const Set<String> _restricted = {'AF', 'IQ', 'IR', 'LY', 'PK', 'SO', 'SY', 'YE', 'PS', 'KP', 'BD'};

  /// Kenya : petits États exemptés d'eTA (Caraïbes / Pacifique).
  static const Set<String> _keOther = {
    'AG', 'BB', 'BS', 'DM', 'GD', 'JM', 'KN', 'LC', 'VC', 'TT', 'FJ', 'VU', 'WS', 'TO', 'TV', 'KI', 'SB', 'NR', 'MH', 'FM',
  };

  /// Tanzanie : exemptions de visa (EAC + SADC principaux).
  static const Set<String> _tzFree = {
    'KE', 'UG', 'RW', 'BI', 'BW', 'LS', 'MW', 'MZ', 'NA', 'ZA', 'SZ', 'ZM', 'ZW', 'MU', 'SC',
  };

  /// Ouganda : exemptions (EAC + quelques États).
  static const Set<String> _ugFree = {'KE', 'TZ', 'RW', 'BI', 'SS', 'CD', 'MU', 'SC'};

  /// Résidence en zone à risque fièvre jaune (Afrique + Amérique du Sud tropicale).
  static const Set<String> _yellowRisk = {'BR', 'CO', 'PE', 'VE', 'BO', 'EC', 'PY', 'GY', 'SR', 'GF', 'PA'};

  static String _url(String iso) {
    switch (iso) {
      case 'KE':
        return 'https://www.etakenya.go.ke';
      case 'TZ':
        return 'https://visa.immigration.go.tz';
      default:
        return 'https://visas.immigration.go.ug';
    }
  }

  // ─── ÉVALUATION D'UN PAYS ─────────────────────────────────────────────
  static VisaRuling evaluate({
    required DestinationCountry dest,
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
  }) {
    final iso = dest.iso2;
    final nat = nationality.toUpperCase();
    final res = residence.toUpperCase();
    final business = purpose == 'Business';
    final endemicResidence = _africa.contains(res) || _yellowRisk.contains(res);
    final restricted = _restricted.contains(nat);
    final url = _url(iso);
    final host = url.replaceFirst('https://', '').replaceFirst('www.', '');

    bool free;
    switch (iso) {
      case 'KE':
        free = !restricted && (_keOther.contains(nat) || (_africa.contains(nat) && nat != 'LY' && nat != 'SO'));
        break;
      case 'TZ':
        free = !restricted && _tzFree.contains(nat);
        break;
      default:
        free = !restricted && _ugFree.contains(nat);
    }

    VisaMode mode;
    var alts = <VisaMode>[];
    double cMin = 0, cMax = 0;
    var dMin = 0, dMax = 0;
    var conf = 0.85;
    final warn = <String>['w_indicative'];

    if (restricted) {
      mode = VisaMode.embassy;
      cMin = 50;
      cMax = 150;
      dMin = 14;
      dMax = 30;
      conf = 0.6;
      warn.add('w_restricted');
    } else if (free) {
      mode = VisaMode.free;
      final kenyaAfrica = iso == 'KE' && _africa.contains(nat) && !_eac.contains(nat);
      conf = kenyaAfrica ? 0.75 : 0.9;
      if (kenyaAfrica) warn.add('w_africa_kenya');
    } else {
      mode = VisaMode.online;
      switch (iso) {
        case 'KE':
          cMin = 30;
          cMax = 35;
          dMin = 1;
          dMax = 3;
          alts = [VisaMode.embassy];
          warn.add('w_eta_before');
          break;
        case 'TZ':
          cMin = cMax = nat == 'US' ? 100 : (business ? 250 : 50);
          dMin = 3;
          dMax = 10;
          alts = [VisaMode.arrival, VisaMode.embassy];
          break;
        default:
          cMin = cMax = 50;
          dMin = 2;
          dMax = 7;
          alts = [VisaMode.embassy];
          warn.add('w_ug_no_voa');
      }
    }

    warn.add(iso == 'UG' ? 'w_yellow_all' : 'w_yellow_cond');
    if (nat == 'CD') warn.add('w_cd_confirm');

    const limit = 90;
    var eligible = true;
    if (stayDays > limit) {
      eligible = false;
      warn.add('w_stay');
    }
    if (mode != VisaMode.free) warn.add('w_official_only');

    // Documents
    final docs = <String>[];
    if (mode == VisaMode.embassy) {
      docs.addAll(['dc_form', 'dc_passport', 'dc_photo', 'dc_return', 'dc_lodging', 'dc_match', 'dc_funds', 'dc_fee_receipt']);
    } else {
      docs.addAll(['dc_passport', 'dc_return', 'dc_lodging', 'dc_match', 'dc_funds']);
      if (mode != VisaMode.free) docs.add('dc_photo');
    }
    if (iso == 'UG' || endemicResidence) docs.add('dc_yellow');

    // Étapes
    List<String> steps;
    switch (mode) {
      case VisaMode.free:
        steps = ['st_free_1', 'st_free_2'];
        break;
      case VisaMode.arrival:
        steps = ['st_arr_1', 'st_arr_2', 'st_arr_3'];
        break;
      case VisaMode.online:
        steps = ['st_on_1', 'st_on_2', 'st_on_3', 'st_on_4'];
        break;
      case VisaMode.embassy:
        steps = ['st_emb_1', 'st_emb_2', 'st_emb_3', 'st_emb_4'];
        break;
    }

    return VisaRuling(
      destination: dest,
      mode: mode,
      alternatives: alts,
      eligible: eligible,
      costMin: cMin,
      costMax: cMax,
      delayMin: dMin,
      delayMax: dMax,
      stayLimitDays: limit,
      officialUrl: url,
      portalHost: host,
      docKeys: docs,
      stepKeys: steps,
      warnKeys: warn,
      confidence: conf,
    );
  }

  // ─── OVERRIDES ADMIN (table visa_overrides) ───────────────────────────
  static VisaMode _modeFrom(String t, VisaMode fallback) {
    final s = t.toLowerCase();
    if (s.contains('free')) return VisaMode.free;
    if (s.contains('arrival')) return VisaMode.arrival;
    if (s.contains('embassy') || s.contains('consul')) return VisaMode.embassy;
    if (s.contains('eta') || s.contains('evisa') || s.contains('online')) return VisaMode.online;
    return fallback;
  }

  static List<String> _list(dynamic v) {
    if (v is! List) return const [];
    return v.map((e) => '$e').where((s) => s.trim().isNotEmpty).toList();
  }

  static VisaRuling applyOverride(VisaRuling r, Map<String, dynamic> o, int stayDays) {
    final mode = _modeFrom('${o['visa_type'] ?? ''}', r.mode);
    final docs = _list(o['required_docs']);
    final steps = _list(o['steps']);
    final warns = _list(o['warnings']);
    final stay = o['stay_limit_days'] is num ? (o['stay_limit_days'] as num).toInt() : r.stayLimitDays;
    final cost = '${o['cost'] ?? ''}'.trim();
    final delay = '${o['processing_time'] ?? ''}'.trim();
    final url = '${o['official_url'] ?? ''}'.trim();
    return r.copyWith(
      mode: mode,
      alternatives: r.alternatives.where((m) => m != mode).toList(),
      eligible: o['eligible'] != false && stayDays <= stay,
      stayLimitDays: stay,
      costText: cost.isEmpty ? null : cost,
      delayText: delay.isEmpty ? null : delay,
      officialUrl: url.isEmpty ? null : url,
      docKeys: docs.isEmpty ? null : const <String>[],
      rawDocs: docs.isEmpty ? null : docs,
      stepKeys: steps.isEmpty ? null : const <String>[],
      rawSteps: steps.isEmpty ? null : steps,
      rawWarnings: warns,
      confidence: 1.0,
      fromOverride: true,
    );
  }

  /// EATV (KE + UG + RW) : pertinent si Kenya ET Ouganda demandent une autorisation en ligne.
  static bool eatvHint(List<VisaRuling> results) {
    final ke = results.where((r) => r.destination.iso2 == 'KE').toList();
    final ug = results.where((r) => r.destination.iso2 == 'UG').toList();
    if (ke.isEmpty || ug.isEmpty) return false;
    return ke.first.mode == VisaMode.online && ug.first.mode == VisaMode.online;
  }
}
