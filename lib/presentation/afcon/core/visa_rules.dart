// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/core/visa_rules.dart
// 🛂 MOTEUR DE RÈGLES VISA CAN 2027 (Kenya · Tanzanie · Ouganda)
// ─ 4 modes : sans visa · à l'arrivée · en ligne (eTA / e-visa) · ambassade
// ─ Membres EAC (dont RDC) : sans visa dans les 3 pays hôtes
// ─ Base locale instantanée + fusion du verdict vérifié (Tavily → Mistral)
// ─ Les textes sont des CLÉS traduites par la page (5 langues)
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
    this.verified = false,
    this.aiNote,
    this.sources = const [],
    this.verifiedAt,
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

  /// Vérifié par Tavily (sources web) puis analysé par Mistral.
  final bool verified;
  final String? aiNote;
  final List<String> sources;
  final DateTime? verifiedAt;

  VisaRuling copyWith({
    VisaMode? mode,
    List<VisaMode>? alternatives,
    bool? eligible,
    double? costMin,
    double? costMax,
    int? delayMin,
    int? delayMax,
    int? stayLimitDays,
    String? officialUrl,
    List<String>? docKeys,
    List<String>? stepKeys,
    List<String>? warnKeys,
    List<String>? rawDocs,
    List<String>? rawSteps,
    List<String>? rawWarnings,
    String? costText,
    String? delayText,
    double? confidence,
    bool? fromOverride,
    bool? verified,
    String? aiNote,
    List<String>? sources,
    DateTime? verifiedAt,
  }) {
    return VisaRuling(
      destination: destination,
      mode: mode ?? this.mode,
      alternatives: alternatives ?? this.alternatives,
      eligible: eligible ?? this.eligible,
      costMin: costMin ?? this.costMin,
      costMax: costMax ?? this.costMax,
      delayMin: delayMin ?? this.delayMin,
      delayMax: delayMax ?? this.delayMax,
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
      verified: verified ?? this.verified,
      aiNote: aiNote ?? this.aiNote,
      sources: sources ?? this.sources,
      verifiedAt: verifiedAt ?? this.verifiedAt,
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
    this.aiChecked = false,
    this.verifiedAt,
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
  final bool aiChecked;
  final DateTime? verifiedAt;
}

class VisaRulesEngine {
  VisaRulesEngine._();

  // ─── Groupes de pays ───────────────────────────────────────────────────
  static const Set<String> _africa = {
    'DZ', 'AO', 'BJ', 'BW', 'BF', 'BI', 'CV', 'CM', 'CF', 'TD', 'KM', 'CG', 'CD', 'CI', 'DJ', 'EG', 'GQ', 'ER',
    'SZ', 'ET', 'GA', 'GM', 'GH', 'GN', 'GW', 'KE', 'LS', 'LR', 'LY', 'MG', 'MW', 'ML', 'MR', 'MU', 'MA', 'MZ',
    'NA', 'NE', 'NG', 'RW', 'ST', 'SN', 'SC', 'SL', 'SO', 'ZA', 'SS', 'SD', 'TZ', 'TG', 'TN', 'UG', 'ZM', 'ZW',
  };

  /// Communauté d'Afrique de l'Est (EAC) : Burundi, RDC, Kenya, Rwanda, Soudan du Sud, Somalie, Tanzanie, Ouganda.
  static const Set<String> _eac = {'KE', 'TZ', 'UG', 'RW', 'BI', 'SS', 'CD', 'SO'};

  /// Nationalités souvent soumises à un dépôt via ambassade / vérification renforcée.
  static const Set<String> _restricted = {'AF', 'IQ', 'IR', 'LY', 'PK', 'SO', 'SY', 'YE', 'PS', 'KP', 'BD'};

  /// Kenya : petits États exemptés d'eTA (Caraïbes / Pacifique).
  static const Set<String> _keOther = {
    'AG', 'BB', 'BS', 'DM', 'GD', 'JM', 'KN', 'LC', 'VC', 'TT', 'FJ', 'VU', 'WS', 'TO', 'TV', 'KI', 'SB', 'NR', 'MH', 'FM',
  };

  /// Tanzanie : exemptions hors EAC (SADC principaux).
  static const Set<String> _tzFree = {'BW', 'LS', 'MW', 'MZ', 'NA', 'ZA', 'SZ', 'ZM', 'ZW', 'MU', 'SC'};

  /// Ouganda : exemptions hors EAC.
  static const Set<String> _ugFree = {'MU', 'SC'};

  /// Résidence en zone à risque fièvre jaune (Afrique + Amérique du Sud tropicale).
  static const Set<String> _yellowRisk = {'BR', 'CO', 'PE', 'VE', 'BO', 'EC', 'PY', 'GY', 'SR', 'GF', 'PA'};

  static bool isAfrican(String iso2) => _africa.contains(iso2.toUpperCase());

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

  static bool _isFree(String iso, String nat) {
    if (_restricted.contains(nat)) return false;
    if (_eac.contains(nat)) return true; // EAC : sans visa dans les 3 pays
    switch (iso) {
      case 'KE':
        return _keOther.contains(nat) || (_africa.contains(nat) && nat != 'LY' && nat != 'SO');
      case 'TZ':
        return _tzFree.contains(nat);
      default:
        return _ugFree.contains(nat);
    }
  }

  static (double, double, int, int) _defaults(String iso, VisaMode mode, String nat, bool business) {
    switch (mode) {
      case VisaMode.free:
        return (0.0, 0.0, 0, 0);
      case VisaMode.arrival:
        return (50.0, 50.0, 0, 0);
      case VisaMode.embassy:
        return (50.0, 150.0, 14, 30);
      case VisaMode.online:
        switch (iso) {
          case 'KE':
            return (30.0, 35.0, 1, 3);
          case 'TZ':
            final c = nat == 'US' ? 100.0 : (business ? 250.0 : 50.0);
            return (c, c, 3, 10);
          default:
            return (50.0, 50.0, 2, 7);
        }
    }
  }

  // ─── ÉVALUATION D'UN PAYS ─────────────────────────────────────────────
  static VisaRuling evaluate({
    required DestinationCountry dest,
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
    VisaMode? forceMode,
  }) {
    final iso = dest.iso2;
    final nat = nationality.toUpperCase();
    final res = residence.toUpperCase();
    final business = purpose == 'Business';
    final endemicResidence = _africa.contains(res) || _yellowRisk.contains(res);
    final restricted = _restricted.contains(nat);
    final url = _url(iso);
    final host = url.replaceFirst('https://', '').replaceFirst('www.', '');

    final VisaMode baseMode = restricted ? VisaMode.embassy : (_isFree(iso, nat) ? VisaMode.free : VisaMode.online);
    final mode = forceMode ?? baseMode;
    final d = _defaults(iso, mode, nat, business);

    List<VisaMode> alts = const [];
    if (mode == VisaMode.online) {
      alts = iso == 'TZ' ? [VisaMode.arrival, VisaMode.embassy] : [VisaMode.embassy];
    }

    final kenyaAfrica = iso == 'KE' && _africa.contains(nat) && !_eac.contains(nat);
    double conf;
    if (forceMode != null && forceMode != baseMode) {
      conf = 0.7;
    } else if (restricted) {
      conf = 0.6;
    } else if (mode == VisaMode.free) {
      conf = kenyaAfrica ? 0.75 : 0.9;
    } else {
      conf = 0.85;
    }

    final warn = <String>['w_indicative'];
    if (mode == VisaMode.embassy && restricted) warn.add('w_restricted');
    if (mode == VisaMode.free && _eac.contains(nat)) warn.add('w_eac_free');
    if (mode == VisaMode.free && kenyaAfrica) warn.add('w_africa_kenya');
    if (mode == VisaMode.online && iso == 'KE') warn.add('w_eta_before');
    if (mode == VisaMode.online && iso == 'UG') warn.add('w_ug_no_voa');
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
      costMin: d.$1,
      costMax: d.$2,
      delayMin: d.$3,
      delayMax: d.$4,
      stayLimitDays: limit,
      officialUrl: url,
      portalHost: host,
      docKeys: docs,
      stepKeys: steps,
      warnKeys: warn,
      confidence: conf,
    );
  }

  // ─── MODES depuis un texte (admin / serveur) ───────────────────────────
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

  // ─── OVERRIDES ADMIN (table visa_overrides) ───────────────────────────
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

  // ─── VERDICT VÉRIFIÉ (Tavily → Mistral, via l'Edge Function "visa") ────
  static VisaRuling applyVerified(
    VisaRuling r,
    Map<String, dynamic> v, {
    required String nationality,
    required String residence,
    required String purpose,
    required int stayDays,
  }) {
    if (r.fromOverride || v['verified'] != true) return r;

    final mode = _modeFrom('${v['visa_type'] ?? ''}', r.mode);
    var out = r;
    if (mode != r.mode) {
      out = evaluate(dest: r.destination, nationality: nationality, residence: residence, purpose: purpose, stayDays: stayDays, forceMode: mode);
    }

    double dbl(dynamic x, double f) => x is num ? x.toDouble() : f;
    int integer(dynamic x, int f) => x is num ? x.toInt() : f;

    final free = mode == VisaMode.free;
    final stay = integer(v['stay_limit_days'], out.stayLimitDays);
    final srcs = _list(v['sources']);
    final aiWarns = _list(v['ai_warnings']);
    final note = '${v['ai_note'] ?? ''}'.trim();

    return out.copyWith(
      costMin: free ? 0.0 : dbl(v['cost_min_usd'], out.costMin),
      costMax: free ? 0.0 : dbl(v['cost_max_usd'], out.costMax),
      delayMin: free ? 0 : integer(v['delay_min_days'], out.delayMin),
      delayMax: free ? 0 : integer(v['delay_max_days'], out.delayMax),
      stayLimitDays: stay,
      eligible: stayDays <= stay,
      rawWarnings: [...out.rawWarnings, ...aiWarns],
      confidence: dbl(v['confidence'], 0.9).clamp(0.0, 1.0).toDouble(),
      verified: true,
      aiNote: note.isEmpty ? null : note,
      sources: srcs,
      verifiedAt: DateTime.tryParse('${v['verified_at'] ?? ''}') ?? DateTime.now(),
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
