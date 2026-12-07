// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/flight_search_service.dart
// ✈️ RECHERCHE DE VOLS — CAN 2027
// ─ Un seul appel "auto" à l'Edge Function "flights" :
//   Amadeus (offres live) + Travelpayouts (prix par date)
//   + estimation Tavily→Mistral si aucune offre
// ─ Estimation locale instantanée (affichée avant même la réponse serveur)
// ─ Liens comparateurs sans clé (Google Flights, Skyscanner, Kayak)
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/visa_rules.dart';

class FlightOffer {
  const FlightOffer({
    required this.price,
    required this.currency,
    required this.airlines,
    required this.stopsOut,
    required this.durationMin,
    this.departAt,
    this.arriveAt,
    this.returnAt,
    this.stopsBack,
    this.link,
    required this.source,
  });

  final double price;
  final String currency;
  final List<String> airlines;
  final int stopsOut;
  final int durationMin;
  final DateTime? departAt;
  final DateTime? arriveAt;
  final DateTime? returnAt;
  final int? stopsBack;
  final String? link;
  final String source;

  factory FlightOffer.fromJson(Map<String, dynamic> j) {
    DateTime? dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');
    int toInt(dynamic v) => v is num ? v.toInt() : (int.tryParse('$v') ?? 0);
    final price = j['price'] is num ? (j['price'] as num).toDouble() : (double.tryParse('${j['price']}') ?? 0);
    return FlightOffer(
      price: price,
      currency: '${j['currency'] ?? 'USD'}',
      airlines: j['airlines'] is List ? (j['airlines'] as List).map((e) => '$e').toList() : const [],
      stopsOut: toInt(j['stops_out']),
      durationMin: toInt(j['duration_min']),
      departAt: dt(j['depart_at']),
      arriveAt: dt(j['arrive_at']),
      returnAt: dt(j['return_at']),
      stopsBack: j['stops_back'] == null ? null : toInt(j['stops_back']),
      link: j['link'] == null ? null : '${j['link']}',
      source: '${j['source'] ?? ''}',
    );
  }
}

/// Fourchette de prix estimée (IA sur sources web, ou estimation locale).
class FlightEstimate {
  const FlightEstimate({
    required this.min,
    required this.max,
    this.currency = 'USD',
    this.note = '',
    this.sources = const [],
    required this.fromAi,
  });

  final double min;
  final double max;
  final String currency;
  final String note;
  final List<String> sources;
  final bool fromAi;

  static FlightEstimate? fromJson(dynamic j) {
    if (j is! Map) return null;
    final a = j['min'];
    final b = j['max'];
    if (a is! num || b is! num) return null;
    return FlightEstimate(
      min: a.toDouble(),
      max: b.toDouble(),
      currency: '${j['currency'] ?? 'USD'}',
      note: '${j['note'] ?? ''}',
      sources: j['sources'] is List ? (j['sources'] as List).map((e) => '$e').toList() : const [],
      fromAi: true,
    );
  }
}

class FlightBundle {
  const FlightBundle({required this.configured, required this.live, required this.cheapest, this.estimate, this.error});
  final bool configured;
  final List<FlightOffer> live;
  final List<FlightOffer> cheapest;
  final FlightEstimate? estimate;
  final String? error;
}

class FlightSearchService {
  FlightSearchService({required this.supabase});

  final SupabaseClient supabase;

  /// Fenêtre par défaut autour de la CAN 2027 (19 juin – 17 juillet 2027, à confirmer par la CAF).
  static final DateTime canDepart = DateTime(2027, 6, 17);
  static final DateTime canReturn = DateTime(2027, 7, 2);

  /// Aéroports des pays hôtes.
  static const Map<String, String> afconAirports = {
    'NBO': 'Nairobi',
    'DAR': 'Dar es Salaam',
    'EBB': 'Entebbe · Kampala',
    'JRO': 'Kilimanjaro · Arusha',
    'ZNZ': 'Zanzibar',
    'MBA': 'Mombasa',
  };

  /// Aéroport de départ suggéré par pays.
  static const Map<String, String> _originByCountry = {
    'CD': 'FIH', 'CG': 'BZV', 'CM': 'DLA', 'CI': 'ABJ', 'SN': 'DSS', 'GA': 'LBV', 'FR': 'CDG', 'BE': 'BRU',
    'CH': 'GVA', 'DE': 'FRA', 'GB': 'LHR', 'ES': 'MAD', 'PT': 'LIS', 'IT': 'FCO', 'NL': 'AMS', 'US': 'JFK',
    'CA': 'YUL', 'MA': 'CMN', 'DZ': 'ALG', 'TN': 'TUN', 'EG': 'CAI', 'NG': 'LOS', 'GH': 'ACC', 'ZA': 'JNB',
    'ET': 'ADD', 'RW': 'KGL', 'BI': 'BJM', 'ZM': 'LUN', 'AO': 'LAD', 'AE': 'DXB', 'TR': 'IST', 'QA': 'DOH',
    'CN': 'PEK', 'IN': 'DEL', 'BR': 'GRU',
  };

  static String originFor(String? iso2) => _originByCountry[(iso2 ?? '').toUpperCase()] ?? '';

  /// Compagnies : vérifier / gérer une réservation avec le code PNR.
  static const List<(String, String)> airlines = [
    ('Kenya Airways', 'https://www.kenya-airways.com'),
    ('RwandAir', 'https://www.rwandair.com'),
    ('Air Tanzania', 'https://www.airtanzania.co.tz'),
    ('Uganda Airlines', 'https://www.ugandaairlines.com'),
    ('Ethiopian Airlines', 'https://www.ethiopianairlines.com'),
    ('Turkish Airlines', 'https://www.turkishairlines.com'),
    ('Qatar Airways', 'https://www.qatarairways.com'),
    ('Emirates', 'https://www.emirates.com'),
    ('Air France', 'https://www.airfrance.com'),
  ];

  // ─── Estimation locale (très approximative, instantanée) ───────────────
  static const Set<String> _centralEastAfrica = {'CD', 'CG', 'CM', 'GA', 'RW', 'BI', 'ET', 'ZM', 'AO', 'KE', 'TZ', 'UG', 'SS', 'MW', 'MZ', 'ZW', 'TD', 'CF'};
  static const Set<String> _europe = {
    'FR', 'BE', 'CH', 'DE', 'GB', 'ES', 'PT', 'IT', 'NL', 'LU', 'AT', 'SE', 'NO', 'DK', 'FI', 'IE', 'PL', 'CZ', 'GR', 'RO', 'HU', 'BG', 'HR',
  };
  static const Set<String> _northAmerica = {'US', 'CA', 'MX'};
  static const Set<String> _middleEast = {'AE', 'SA', 'QA', 'KW', 'BH', 'OM', 'TR', 'IL', 'JO', 'LB'};

  /// Fourchette aller-retour économique (USD) selon la région de départ.
  /// Indicatif : les prix montent à l'approche du tournoi.
  static FlightEstimate localEstimate(String? iso2, {bool round = true}) {
    final c = (iso2 ?? '').toUpperCase();
    double a;
    double b;
    if (_centralEastAfrica.contains(c)) {
      a = 300;
      b = 850;
    } else if (VisaRulesEngine.isAfrican(c)) {
      a = 450;
      b = 1100;
    } else if (_europe.contains(c)) {
      a = 600;
      b = 1300;
    } else if (_northAmerica.contains(c)) {
      a = 950;
      b = 1900;
    } else if (_middleEast.contains(c)) {
      a = 500;
      b = 1200;
    } else {
      a = 750;
      b = 1800;
    }
    if (!round) {
      a = (a * 0.55 / 10).round() * 10.0;
      b = (b * 0.6 / 10).round() * 10.0;
    }
    return FlightEstimate(min: a, max: b, fromAi: false);
  }

  // ─── Helpers dates ─────────────────────────────────────────────────────
  static String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _yymmdd(DateTime d) => '${(d.year % 100).toString().padLeft(2, '0')}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  // ─── Liens comparateurs (aucune clé requise) ──────────────────────────
  Map<String, String> deepLinks({required String origin, required String destination, required DateTime depart, DateTime? ret}) {
    final o = origin.toUpperCase();
    final d = destination.toUpperCase();
    final q = 'Flights from $o to $d on ${ymd(depart)}${ret != null ? ' through ${ymd(ret)}' : ''}';
    return {
      'Google Flights': 'https://www.google.com/travel/flights?q=${Uri.encodeComponent(q)}',
      'Skyscanner': 'https://www.skyscanner.net/transport/flights/${o.toLowerCase()}/${d.toLowerCase()}/${_yymmdd(depart)}/${ret != null ? '${_yymmdd(ret)}/' : ''}',
      'Kayak': 'https://www.kayak.com/flights/$o-$d/${ymd(depart)}${ret != null ? '/${ymd(ret)}' : ''}',
    };
  }

  // ─── Recherche automatique (Edge Function "flights", action "auto") ────
  Future<FlightBundle> searchAll({
    required String origin,
    required String destination,
    required DateTime depart,
    DateTime? ret,
    String currency = 'USD',
    String lang = 'fr',
  }) async {
    try {
      final res = await supabase.functions.invoke('flights', body: {
        'action': 'auto',
        'origin': origin.toUpperCase(),
        'destination': destination.toUpperCase(),
        'depart': ymd(depart),
        if (ret != null) 'return': ymd(ret),
        'currency': currency,
        'lang': lang,
      }).timeout(const Duration(seconds: 40));

      dynamic d = res.data;
      if (d is String) d = jsonDecode(d);
      if (d is! Map) return const FlightBundle(configured: false, live: [], cheapest: []);

      List<FlightOffer> offers(dynamic v) => v is List ? v.map((e) => FlightOffer.fromJson(Map<String, dynamic>.from(e as Map))).toList() : <FlightOffer>[];

      return FlightBundle(
        configured: d['configured'] != false,
        live: offers(d['offers']),
        cheapest: offers(d['cheapest']),
        estimate: FlightEstimate.fromJson(d['estimate']),
        error: d['error'] == null ? null : '${d['error']}',
      );
    } catch (e) {
      dev.log('flights error: $e', name: 'afcon.flights');
      return FlightBundle(configured: false, live: const [], cheapest: const [], error: e.toString());
    }
  }
}
