// lib/services/hub_external_apis_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hub_external_data.dart';
import 'package:flutter/material.dart';

/// Service unifié pour toutes les APIs externes gratuites.
/// - Cache SharedPreferences avec TTL par source.
/// - Double-source fallback (Frankfurter ↔ fawazahmed0).
/// - Timeouts courts (5–8s) pour ne jamais bloquer le feed.
/// - User-Agent respectueux (politesses Open Food Facts).
class HubExternalApisService {
  HubExternalApisService({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  static const _userAgent = 'THIX-ID/2.15 (+https://thix.id)';
  static const _cachePrefix = 'hub_ext_';

  // ═══════════════════════════════════════════════════════════
  // 1. SPORTS — TheSportsDB (matchs du jour)
  // ═══════════════════════════════════════════════════════════
  Future<List<HubMatch>> fetchTodayMatches() async {
    return _cached('matches_today', const Duration(hours: 1), () async {
      final today = _ymd(DateTime.now());
      // Clé test gratuite = '1'. Pour prod, obtenir une clé API.
      final url = Uri.parse(
        'https://www.thesportsdb.com/api/v1/json/1/eventsday.php?d=$today&s=Soccer');
      final body = await _getJson(url, timeout: const Duration(seconds: 6));
      final events = (body['events'] as List?) ?? [];
      return events.take(8).map<HubMatch>((e) {
        final dt = DateTime.tryParse('${e['dateEvent']}T${e['strTime'] ?? '00:00:00'}');
        return HubMatch(
          id: '${e['idEvent']}',
          league: '${e['strLeague'] ?? 'League'}',
          homeTeam: '${e['strHomeTeam']}',
          awayTeam: '${e['strAwayTeam']}',
          homeLogo: e['strHomeThumb']?.toString(),
          awayLogo: e['strAwayThumb']?.toString(),
          kickoff: dt ?? DateTime.now(),
          homeScore: e['intHomeScore']?.toString(),
          awayScore: e['intAwayScore']?.toString(),
          isLive: '${e['strStatus']}'.toLowerCase().contains('live'),
        );
      }).toList();
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 2. DEVISES — Frankfurter v2 + fallback fawazahmed0
  // ═══════════════════════════════════════════════════════════
  Future<HubExchangeRate?> fetchExchange({String base = 'USD'}) async {
    return _cached('fx_$base', const Duration(hours: 6), () async {
      // A) Frankfurter v2 — couvre 219 devises incluant CDF.
      try {
        final uri = Uri.parse(
          'https://api.frankfurter.dev/v1/latest?base=$base');
        final body = await _getJson(uri, timeout: const Duration(seconds: 5));
        final rates = (body['rates'] as Map?)?.cast<String, dynamic>();
        if (rates != null && rates.isNotEmpty) {
          return HubExchangeRate(
            base: base,
            rates: rates.map((k, v) => MapEntry(k, (v as num).toDouble())),
            date: DateTime.tryParse('${body['date']}') ?? DateTime.now(),
            source: 'frankfurter',
          );
        }
      } catch (e) { debugPrint('[FX] Frankfurter failed: $e'); }

      // B) Fallback : fawazahmed0 CDN (aucune limite, servi par jsDelivr).
      try {
        final uri = Uri.parse(
          'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/${base.toLowerCase()}.json');
        final body = await _getJson(uri, timeout: const Duration(seconds: 5));
        final rates = (body[base.toLowerCase()] as Map?)?.cast<String, dynamic>();
        if (rates != null) {
          return HubExchangeRate(
            base: base,
            rates: rates.map((k, v) => MapEntry(k.toUpperCase(), (v as num).toDouble())),
            date: DateTime.tryParse('${body['date']}') ?? DateTime.now(),
            source: 'fawazahmed0',
          );
        }
      } catch (e) { debugPrint('[FX] fawazahmed0 failed: $e'); }
      return null;
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 3. SÉISMES — USGS GeoJSON (Rift Est-Africain)
  // ═══════════════════════════════════════════════════════════
  Future<List<HubEarthquake>> fetchEarthquakes() async {
    return _cached('quakes', const Duration(minutes: 15), () async {
      final uri = Uri.parse(
        'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson');
      final body = await _getJson(uri, timeout: const Duration(seconds: 6));
      final features = (body['features'] as List?) ?? [];
      return features.take(15).map<HubEarthquake>((f) {
        final p = f['properties'] as Map;
        final g = f['geometry'] as Map;
        final coords = (g['coordinates'] as List);
        return HubEarthquake(
          id: '${f['id']}',
          magnitude: (p['mag'] as num?)?.toDouble() ?? 0,
          longitude: (coords[0] as num).toDouble(),
          latitude: (coords[1] as num).toDouble(),
          depthKm: (coords[2] as num?)?.toDouble() ?? 0,
          place: '${p['place'] ?? ''}',
          time: DateTime.fromMillisecondsSinceEpoch((p['time'] as num).toInt()),
          url: p['url']?.toString(),
        );
      }).toList();
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 4. ÉCONOMIE — World Bank Open Data
  // ═══════════════════════════════════════════════════════════
  Future<List<HubEconomyIndicator>> fetchEconomy(String countryCode) async {
    return _cached('econ_$countryCode', const Duration(days: 1), () async {
      // Indicateurs : PIB courant, inflation, croissance, population.
      const indicators = {
        'NY.GDP.MKTP.CD': 'gdp',
        'FP.CPI.TOTL.ZG': 'inflation',
        'NY.GDP.MKTP.KD.ZG': 'growth',
      };
      final results = <HubEconomyIndicator>[];
      for (final entry in indicators.entries) {
        try {
          final uri = Uri.parse(
            'https://api.worldbank.org/v2/country/$countryCode/indicator/${entry.key}?format=json&per_page=2');
          final resp = await _http.get(uri).timeout(const Duration(seconds: 6));
          if (resp.statusCode != 200) continue;
          final data = jsonDecode(resp.body) as List;
          if (data.length < 2) continue;
          final values = data[1] as List;
          if (values.isEmpty) continue;
          final latest = values.firstWhere(
            (e) => e['value'] != null,
            orElse: () => values.first,
          ) as Map;
          results.add(HubEconomyIndicator(
            countryCode: countryCode,
            countryName: '${latest['country']['value']}',
            indicator: entry.value,
            value: (latest['value'] as num).toDouble(),
            year: int.parse('${latest['date']}'),
          ));
        } catch (_) {}
      }
      return results;
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 5. ÉPHÉMÉRIDE — Wikimedia "On this day" (français)
  // ═══════════════════════════════════════════════════════════
  Future<HubEphemeris?> fetchEphemeris({int? month, int? day}) async {
    final now = DateTime.now();
    final m = (month ?? now.month).toString().padLeft(2, '0');
    final d = (day ?? now.day).toString().padLeft(2, '0');
    return _cached('ephem_$m$d', const Duration(hours: 12), () async {
      final uri = Uri.parse(
        'https://api.wikimedia.org/feed/v1/wikipedia/fr/onthisday/all/$m/$d');
      final body = await _getJson(uri,
        timeout: const Duration(seconds: 6),
        headers: {'Accept': 'application/json'});
      HubEphemerisEvent from(Map e) {
        final pages = (e['pages'] as List? ?? [])
            .map<String>((p) => 'https://fr.wikipedia.org/wiki/${p['normalizedtitle'] ?? p['title']}')
            .toList();
        final thumb = (e['pages'] as List?)?.isNotEmpty == true
            ? e['pages'].first['thumbnail']?['source']?.toString()
            : null;
        return HubEphemerisEvent(
          year: (e['year'] as num?)?.toInt() ?? 0,
          title: '${e['text'] ?? ''}',
          description: (e['extract'] ?? '').toString(),
          imageUrl: thumb,
          pages: pages,
        );
      }
      return HubEphemeris(
        day: now.day, month: now.month,
        events: ((body['events'] as List?) ?? []).take(3).map(from).toList(),
        births: ((body['births'] as List?) ?? []).take(2).map(from).toList(),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 6. NASA APOD — Image du jour
  // ═══════════════════════════════════════════════════════════
  Future<HubNasaApod?> fetchNasaApod() async {
    return _cached('apod', const Duration(hours: 18), () async {
      final uri = Uri.parse('https://api.nasa.gov/planetary/apod?api_key=DEMO_KEY');
      final body = await _getJson(uri, timeout: const Duration(seconds: 6));
      return HubNasaApod(
        title: '${body['title']}',
        explanation: '${body['explanation']}',
        url: body['url']?.toString(),
        hdUrl: body['hdurl']?.toString(),
        mediaType: '${body['media_type'] ?? 'image'}',
        date: DateTime.tryParse('${body['date']}') ?? DateTime.now(),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 7. LEVER / COUCHER DU SOLEIL — Sunrise-Sunset.org
  // ═══════════════════════════════════════════════════════════
  Future<HubSunriseSunset?> fetchSunrise({required double lat, required double lng}) async {
    final key = 'sun_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';
    return _cached(key, const Duration(hours: 6), () async {
      final uri = Uri.parse(
        'https://api.sunrise-sunset.org/json?lat=$lat&lng=$lng&formatted=0');
      final body = await _getJson(uri, timeout: const Duration(seconds: 5));
      final r = body['results'] as Map?;
      if (r == null) return null;
      final sr = DateTime.tryParse('${r['sunrise']}');
      final ss = DateTime.tryParse('${r['sunset']}');
      if (sr == null || ss == null) return null;
      return HubSunriseSunset(sunrise: sr.toLocal(), sunset: ss.toLocal(),
        dayLength: ss.difference(sr));
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 8. MÉDIAS — Jikan (anime), Open Library (livres), TVmaze
  // ═══════════════════════════════════════════════════════════
  Future<List<HubMediaItem>> fetchTrendingMedia() async {
    return _cached('media_trend', const Duration(hours: 3), () async {
      final results = <HubMediaItem>[];
      // Anime
      try {
        final uri = Uri.parse('https://api.jikan.moe/v4/top/anime?limit=5');
        final body = await _getJson(uri, timeout: const Duration(seconds: 7));
        for (final e in (body['data'] as List?) ?? []) {
          results.add(HubMediaItem(
            id: 'anime_${e['mal_id']}', kind: HubMediaKind.anime,
            title: '${e['title']}',
            imageUrl: e['images']?['jpg']?['image_url']?.toString(),
            subtitle: '${e['episodes'] ?? '?'} ép. · ${e['year'] ?? ''}',
            score: (e['score'] as num?)?.toDouble(),
            source: 'jikan',
          ));
        }
      } catch (_) {}
      // Livres
      try {
        final uri = Uri.parse(
          'https://openlibrary.org/search.json?subject:fiction&sort=rating&limit=4');
        final body = await _getJson(uri, timeout: const Duration(seconds: 7));
        for (final e in (body['docs'] as List?) ?? []) {
          final key = e['key'];
          results.add(HubMediaItem(
            id: 'book_$key', kind: HubMediaKind.book,
            title: '${e['title']}',
            imageUrl: 'https://covers.openlibrary.org/b/olid/$key-M.jpg',
            subtitle: '${(e['author_name'] as List?)?.first ?? 'Auteur inconnu'}',
            source: 'openlibrary',
          ));
        }
      } catch (_) {}
      return results.take(10).toList();
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 9. PRIÈRE — Aladhan
  // ═══════════════════════════════════════════════════════════
  Future<HubPrayerTimes?> fetchPrayers({required double lat, required double lng}) async {
    final key = 'pray_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';
    return _cached(key, const Duration(hours: 6), () async {
      final now = DateTime.now();
      final uri = Uri.parse(
        'https://api.aladhan.com/v1/timings/${_ymd(now)}?latitude=$lat&longitude=$lng&method=2');
      final body = await _getJson(uri, timeout: const Duration(seconds: 6));
      final t = body['data']?['timings'] as Map?;
      if (t == null) return null;
      DateTime parse(String s) {
        final parts = s.split(' ').first.split(':');
        return DateTime(now.year, now.month, now.day,
            int.parse(parts[0]), int.parse(parts[1]));
      }
      return HubPrayerTimes(
        date: now, fajr: parse('${t['Fajr']}'), sunrise: parse('${t['Sunrise']}'),
        dhuhr: parse('${t['Dhuhr']}'), asr: parse('${t['Asr']}'),
        maghrib: parse('${t['Maghrib']}'), isha: parse('${t['Isha']}'),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 10. RECETTE DU JOUR — TheMealDB
  // ═══════════════════════════════════════════════════════════
  Future<HubExternalCard?> fetchRecipeOfTheDay() async {
    return _cached('meal_today', const Duration(hours: 18), () async {
      final uri = Uri.parse('https://www.themealdb.com/api/json/v1/1/random.php');
      final body = await _getJson(uri, timeout: const Duration(seconds: 6));
      final meals = body['meals'] as List?;
      if (meals == null || meals.isEmpty) return null;
      final m = meals.first as Map;
      return HubExternalCard(
        id: '${m['idMeal']}', kind: HubExternalKind.food,
        title: '${m['strMeal']}',
        subtitle: '${m['strArea'] ?? ''} · ${m['strCategory'] ?? ''}',
        description: (m['strInstructions'] ?? '').toString().substring(0, (m['strInstructions']?.toString().length ?? 0).clamp(0, 200)),
        imageUrl: m['strMealThumb']?.toString(),
        iconEmoji: '🍲', accentColor: const Color(0xFFE65100),
        ctaLabel: 'Voir la recette',
        ctaRoute: m['strYoutube']?.toString(),
        source: 'TheMealDB', timestamp: DateTime.now(),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 11. NUTRITION (scan) — Open Food Facts
  // ═══════════════════════════════════════════════════════════
  Future<HubFoodProduct?> lookupBarcode(String code) async {
    try {
      final uri = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$code.json');
      final body = await _getJson(uri,
        timeout: const Duration(seconds: 8),
        headers: {'User-Agent': _userAgent});
      if (body['status'] != 1) return null;
      final p = body['product'] as Map;
      return HubFoodProduct(
        barcode: code,
        name: '${p['product_name'] ?? p['generic_name'] ?? 'Produit'}',
        brand: p['brands']?.toString(),
        imageUrl: p['image_front_url']?.toString(),
        nutriScore: p['nutriscore_grade']?.toString().toUpperCase(),
        novaGroup: (p['nova_group'] as num?)?.toInt(),
      );
    } catch (e) { debugPrint('[OFF] lookup: $e'); return null; }
  }

  // ═══════════════════════════════════════════════════════════
  // 12. GÉOLOCALISATION IP — ipwho.is (HTTPS gratuit)
  // ═══════════════════════════════════════════════════════════
  Future<({double lat, double lng, String country, String city})?> fetchIpLocation() async {
    return _cached('iploc', const Duration(hours: 6), () async {
      final uri = Uri.parse('https://ipwho.is/');
      final body = await _getJson(uri, timeout: const Duration(seconds: 5));
      if (body['success'] != true) return null;
      return (
        lat: (body['latitude'] as num).toDouble(),
        lng: (body['longitude'] as num).toDouble(),
        country: '${body['country'] ?? ''}',
        city: '${body['city'] ?? ''}',
      );
    });
  }

  // ═══════════════════════════════════════════════════════════
  // 13. OPPORTUNITÉS B2B — agrège les sources (avec cache long)
  // ═══════════════════════════════════════════════════════════
  /// Note : TendersAPI, Grants.gov, SAM.gov, TED nécessitent soit une clé,
  /// soit un parsing spécifique. Implémente ici un mock réaliste qui peut
  /// être remplacé par les vrais appels quand les clés seront disponibles.
  Future<List<HubOpportunity>> fetchOpportunities({String? country}) async {
    return _cached('opps_${country ?? 'all'}', const Duration(hours: 2), () async {
      // TODO: brancher ici les appels réels :
      // - TendersAPI : POST https://api.tendersapi.com/v1/tenders (1000 crédits gratuits)
      // - Grants.gov : https://apply07.grants.gov/grantsws/rest/v3/opps/search
      // - SAM.gov : https://sam.gov/api/prod/pspalgs/v1/
      // - TED : https://api.ted.europa.eu/v3/
      // En attendant, on peut consommer des flux RSS publics de bailleurs.
      return <HubOpportunity>[];
    });
  }

  // ═══════════════════════════════════════════════════════════
  // SNAPSHOT GLOBAL (pour le Mix)
  // ═══════════════════════════════════════════════════════════
  Future<HubExternalSnapshot> fetchSnapshot({
    String currency = 'USD',
    String economyCountry = 'CD',
    required double userLat,
    required double userLng,
  }) async {
    final results = await Future.wait([
      fetchTodayMatches().catchError((_) => <HubMatch>[]),
      fetchExchange(base: currency).catchError((_) => null),
      fetchEarthquakes().catchError((_) => <HubEarthquake>[]),
      fetchEconomy(economyCountry).catchError((_) => <HubEconomyIndicator>[]),
      fetchEphemeris().catchError((_) => null),
      fetchNasaApod().catchError((_) => null),
      fetchSunrise(lat: userLat, lng: userLng).catchError((_) => null),
      fetchTrendingMedia().catchError((_) => <HubMediaItem>[]),
      fetchPrayers(lat: userLat, lng: userLng).catchError((_) => null),
      fetchOpportunities().catchError((_) => <HubOpportunity>[]),
    ]);
    return HubExternalSnapshot(
      matches: results[0] as List<HubMatch>,
      exchange: results[1] as HubExchangeRate?,
      earthquakes: results[2] as List<HubEarthquake>,
      economy: results[3] as List<HubEconomyIndicator>,
      ephemeris: results[4] as HubEphemeris?,
      apod: results[5] as HubNasaApod?,
      sunrise: results[6] as HubSunriseSunset?,
      media: results[7] as List<HubMediaItem>,
      prayers: results[8] as HubPrayerTimes?,
      opportunities: results[9] as List<HubOpportunity>,
      fetchedAt: DateTime.now(),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HELPERS — cache + HTTP
  // ═══════════════════════════════════════════════════════════
  Future<T?> _cached<T>(
    String key, Duration ttl, Future<T?> Function() fetch) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = '$_cachePrefix$key';
      final raw = prefs.getString(cacheKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map;
        final ts = DateTime.tryParse('${decoded['ts']}');
        if (ts != null && DateTime.now().difference(ts) < ttl) {
          return _fromCacheJson<T>(decoded['data']);
        }
      }
      final value = await fetch();
      if (value != null) {
        await prefs.setString(cacheKey, jsonEncode({
          'ts': DateTime.now().toIso8601String(),
          'data': _toCacheJson(value),
        }));
      }
      return value;
    } catch (e) {
      debugPrint('[HubExt] cache error $key: $e');
      return null;
    }
  }

  dynamic _toCacheJson(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map(_toCacheJson).toList();
    if (v is Map) return v.map((k, val) => MapEntry('$k', _toCacheJson(val)));
    if (v is DateTime) return v.toIso8601String();
    if (v is Duration) return v.inSeconds;
    return v;
  }

  T? _fromCacheJson<T>(dynamic raw) {
    // Conversion minimale — chaque type est reconstruit via son constructeur.
    // Pour la V1 on renvoie tel quel ; le code appelant fait le mapping.
    return raw as T?;
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {Duration timeout = const Duration(seconds: 6),
    Map<String, String>? headers}) async {
    final resp = await _http.get(uri,
      headers: {'User-Agent': _userAgent, ...?headers}).timeout(timeout);
    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode} ${uri.host}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith(_cachePrefix))) {
      await prefs.remove(k);
    }
  }
}
