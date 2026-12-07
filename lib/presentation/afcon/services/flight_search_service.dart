// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/services/flight_search_service.dart
// ✈️ RECHERCHE DE VOLS — CAN 2027
// ─ Offres live (Amadeus) + prix les plus bas par date (Travelpayouts/Aviasales)
// ─ Via Edge Function Supabase "flights" (clés API côté serveur uniquement)
// ─ Fallback sans clé : liens Google Flights / Skyscanner / Kayak
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:developer' as dev;

import 'package:supabase_flutter/supabase_flutter.dart';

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

class FlightSearchResult {
  const FlightSearchResult({required this.configured, required this.offers, this.error});
  final bool configured;
  final List<FlightOffer> offers;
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

  // ─── Edge Function ─────────────────────────────────────────────────────
  Future<FlightSearchResult> _call(Map<String, dynamic> body) async {
    try {
      final res = await supabase.functions.invoke('flights', body: body);
      dynamic d = res.data;
      if (d is String) d = jsonDecode(d);
      if (d is! Map) return const FlightSearchResult(configured: false, offers: []);
      final offers = d['offers'] is List
          ? (d['offers'] as List).map((e) => FlightOffer.fromJson(Map<String, dynamic>.from(e as Map))).toList()
          : <FlightOffer>[];
      return FlightSearchResult(configured: d['configured'] != false, offers: offers, error: d['error'] == null ? null : '${d['error']}');
    } catch (e) {
      dev.log('flights error: $e', name: 'afcon.flights');
      return FlightSearchResult(configured: false, offers: const [], error: e.toString());
    }
  }

  /// Offres live (Amadeus) pour des dates précises.
  Future<FlightSearchResult> searchLive({required String origin, required String destination, required DateTime depart, DateTime? ret, String currency = 'USD'}) {
    return _call({
      'action': 'search',
      'origin': origin.toUpperCase(),
      'destination': destination.toUpperCase(),
      'depart': ymd(depart),
      if (ret != null) 'return': ymd(ret),
      'currency': currency,
    });
  }

  /// Prix les plus bas autour de la période (Travelpayouts / Aviasales, données en cache).
  Future<FlightSearchResult> cheapestByDates({required String origin, required String destination, required DateTime depart, DateTime? ret, String currency = 'USD'}) {
    return _call({
      'action': 'cheapest',
      'origin': origin.toUpperCase(),
      'destination': destination.toUpperCase(),
      'depart': ymd(depart),
      if (ret != null) 'return': ymd(ret),
      'currency': currency,
    });
  }
}
