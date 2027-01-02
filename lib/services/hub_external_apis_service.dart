// lib/services/hub_external_apis_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hub_external_data.dart';
// ❌ NE PAS importer hub_opportunity.dart ici : conflit avec hub_external_data.dart
// import '../models/hub_opportunity.dart';

class HubExternalApisService {
  HubExternalApisService({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  static const _userAgent = 'THIX-ID/2.15 (+https://thix.id)';
  static const _cachePrefix = 'hub_ext_';

  // ---------------------------------------------------------------------------
  // SPORT
  // ---------------------------------------------------------------------------
  Future<List<HubMatch>> fetchTodayMatches() async {
    return _cached<List<HubMatch>>(
      'matches_today',
      const Duration(hours: 1),
      () async {
        final now = DateTime.now();
        final m = now.month.toString().padLeft(2, '0');
        final d = now.day.toString().padLeft(2, '0');
        final today = '${now.year}-$m-$d';
        final url = Uri.parse(
          'https://www.thesportsdb.com/api/v1/json/3/eventsday.php?d=$today&s=Soccer',
        );
        final body = await _getJson(url, timeout: const Duration(seconds: 6));
        final events = (body['events'] as List?) ?? [];
        return events.take(8).map<HubMatch>((e) {
          final dt = DateTime.tryParse(
              '${e['dateEvent']}T${e['strTime'] ?? '00:00:00'}');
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
      },
      fallback: <HubMatch>[],
    );
  }

  // ---------------------------------------------------------------------------
  // FINANCE
  // ---------------------------------------------------------------------------
  Future<HubExchangeRate?> fetchExchange({String base = 'USD'}) async {
    return _cached<HubExchangeRate?>(
      'fx_$base',
      const Duration(hours: 6),
      () async {
        try {
          final uri = Uri.parse('https://api.frankfurter.dev/v1/latest?base=$base');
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
        } catch (e) {
          debugPrint('[FX] Frankfurter failed: $e');
        }
        try {
          final uri = Uri.parse(
            'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/${base.toLowerCase()}.json',
          );
          final body = await _getJson(uri, timeout: const Duration(seconds: 5));
          final rates =
              (body[base.toLowerCase()] as Map?)?.cast<String, dynamic>();
          if (rates != null) {
            return HubExchangeRate(
              base: base,
              rates: rates
                  .map((k, v) => MapEntry(k.toUpperCase(), (v as num).toDouble())),
              date: DateTime.tryParse('${body['date']}') ?? DateTime.now(),
              source: 'fawazahmed0',
            );
          }
        } catch (e) {
          debugPrint('[FX] fawazahmed0 failed: $e');
        }
        return null;
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // SEISMES
  // ---------------------------------------------------------------------------
  Future<List<HubEarthquake>> fetchEarthquakes() async {
    return _cached<List<HubEarthquake>>(
      'quakes',
      const Duration(minutes: 15),
      () async {
        final uri = Uri.parse(
          'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson',
        );
        final body = await _getJson(uri, timeout: const Duration(seconds: 6));
        final features = (body['features'] as List?) ?? [];
        return features.take(15).map<HubEarthquake>((f) {
          final p = f['properties'] as Map;
          final g = f['geometry'] as Map;
          final coords = g['coordinates'] as List;
          return HubEarthquake(
            id: '${f['id']}',
            magnitude: (p['mag'] as num?)?.toDouble() ?? 0,
            longitude: (coords[0] as num).toDouble(),
            latitude: (coords[1] as num).toDouble(),
            depthKm: (coords[2] as num?)?.toDouble() ?? 0,
            place: '${p['place'] ?? ''}',
            time: DateTime.fromMillisecondsSinceEpoch(
                (p['time'] as num).toInt()),
            url: p['url']?.toString(),
          );
        }).toList();
      },
      fallback: <HubEarthquake>[],
    );
  }

  // ---------------------------------------------------------------------------
  // ECONOMIE
  // ---------------------------------------------------------------------------
  Future<List<HubEconomyIndicator>> fetchEconomy(String countryCode) async {
    return _cached<List<HubEconomyIndicator>>(
      'econ_$countryCode',
      const Duration(days: 1),
      () async {
        const indicators = <String, String>{
          'NY.GDP.MKTP.CD': 'gdp',
          'FP.CPI.TOTL.ZG': 'inflation',
          'NY.GDP.MKTP.KD.ZG': 'growth',
        };
        final results = <HubEconomyIndicator>[];
        for (final entry in indicators.entries) {
          try {
            final uri = Uri.parse(
              'https://api.worldbank.org/v2/country/$countryCode/indicator/${entry.key}?format=json&per_page=2',
            );
            final resp =
                await _http.get(uri).timeout(const Duration(seconds: 6));
            if (resp.statusCode != 200) continue;
            final data = jsonDecode(resp.body) as List;
            if (data.length < 2) continue;
            final values = data[1] as List;
            if (values.isEmpty) continue;
            final latest = values.firstWhere(
              (e) => e['value'] != null,
              orElse: () => values.first,
            ) as Map;
            final countryMap = latest['country'] as Map?;
            final countryName = '${countryMap?['value'] ?? countryCode}';
            final valueNum = (latest['value'] as num?)?.toDouble() ?? 0;
            final yearInt =
                int.tryParse('${latest['date']}') ?? DateTime.now().year;
            results.add(HubEconomyIndicator(
              countryCode: countryCode,
              countryName: countryName,
              indicator: entry.value,
              value: valueNum,
              year: yearInt,
            ));
          } catch (_) {}
        }
        return results;
      },
      fallback: <HubEconomyIndicator>[],
    );
  }

  // ---------------------------------------------------------------------------
  // EPHEMERIDE
  // ---------------------------------------------------------------------------
  Future<HubEphemeris?> fetchEphemeris({int? month, int? day}) async {
    final now = DateTime.now();
    final m = (month ?? now.month).toString().padLeft(2, '0');
    final d = (day ?? now.day).toString().padLeft(2, '0');
    return _cached<HubEphemeris?>(
      'ephem_$m$d',
      const Duration(hours: 12),
      () async {
        final uri = Uri.parse(
          'https://api.wikimedia.org/feed/v1/wikipedia/fr/onthisday/all/$m/$d',
        );
        final body = await _getJson(
          uri,
          timeout: const Duration(seconds: 6),
          headers: {'Accept': 'application/json'},
        );

        HubEphemerisEvent from(Map e) {
          final pagesList = (e['pages'] as List?) ?? [];
          final pages = pagesList
              .map<String>((p) =>
                  'https://fr.wikipedia.org/wiki/${p['normalizedtitle'] ?? p['title']}')
              .toList();

          String? thumb;
          if (pagesList.isNotEmpty) {
            final first = pagesList.first;
            if (first is Map) {
              final th = first['thumbnail'];
              if (th is Map) {
                thumb = th['source']?.toString();
              }
            }
          }

          return HubEphemerisEvent(
            year: (e['year'] as num?)?.toInt() ?? 0,
            title: '${e['text'] ?? ''}',
            description: (e['extract'] ?? '').toString(),
            imageUrl: thumb,
            pages: pages,
          );
        }

        final eventsRaw = (body['events'] as List?) ?? [];
        final birthsRaw = (body['births'] as List?) ?? [];
        return HubEphemeris(
          day: now.day,
          month: now.month,
          events:
              eventsRaw.take(3).whereType<Map>().map(from).toList(),
          births:
              birthsRaw.take(2).whereType<Map>().map(from).toList(),
        );
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // NASA APOD
  // ---------------------------------------------------------------------------
  Future<HubNasaApod?> fetchNasaApod() async {
    return _cached<HubNasaApod?>(
      'apod',
      const Duration(hours: 18),
      () async {
        final uri =
            Uri.parse('https://api.nasa.gov/planetary/apod?api_key=DEMO_KEY');
        final body = await _getJson(uri, timeout: const Duration(seconds: 6));
        return HubNasaApod(
          title: '${body['title'] ?? ''}',
          explanation: '${body['explanation'] ?? ''}',
          url: body['url']?.toString(),
          hdUrl: body['hdurl']?.toString(),
          mediaType: '${body['media_type'] ?? 'image'}',
          date: DateTime.tryParse('${body['date']}') ?? DateTime.now(),
        );
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // SUNRISE / SUNSET
  // ---------------------------------------------------------------------------
  Future<HubSunriseSunset?> fetchSunrise(
      {required double lat, required double lng}) async {
    final key = 'sun_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';
    return _cached<HubSunriseSunset?>(
      key,
      const Duration(hours: 6),
      () async {
        final uri = Uri.parse(
            'https://api.sunrise-sunset.org/json?lat=$lat&lng=$lng&formatted=0');
        final body = await _getJson(uri, timeout: const Duration(seconds: 5));
        final r = body['results'] as Map?;
        if (r == null) return null;
        final sr = DateTime.tryParse('${r['sunrise']}');
        final ss = DateTime.tryParse('${r['sunset']}');
        if (sr == null || ss == null) return null;
        return HubSunriseSunset(
          sunrise: sr.toLocal(),
          sunset: ss.toLocal(),
          dayLength: ss.difference(sr),
        );
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // MEDIA TRENDING
  // ---------------------------------------------------------------------------
  Future<List<HubMediaItem>> fetchTrendingMedia() async {
    return _cached<List<HubMediaItem>>(
      'media_trend',
      const Duration(hours: 3),
      () async {
        final results = <HubMediaItem>[];

        try {
          final uri = Uri.parse('https://api.jikan.moe/v4/top/anime?limit=5');
          final body = await _getJson(uri, timeout: const Duration(seconds: 7));
          for (final e in (body['data'] as List?) ?? []) {
            results.add(HubMediaItem(
              id: 'anime_${e['mal_id']}',
              kind: HubMediaKind.anime,
              title: '${e['title']}',
              imageUrl: e['images']?['jpg']?['image_url']?.toString(),
              subtitle: '${e['episodes'] ?? '?'} ép. · ${e['year'] ?? ''}',
              score: (e['score'] as num?)?.toDouble(),
              source: 'jikan',
            ));
          }
        } catch (_) {}

        try {
          final uri = Uri.parse(
              'https://openlibrary.org/search.json?subject:fiction&sort=rating&limit=4');
          final body = await _getJson(uri, timeout: const Duration(seconds: 7));
          for (final e in (body['docs'] as List?) ?? []) {
            final key = '${e['key'] ?? ''}'.replaceAll('/works/', '');
            results.add(HubMediaItem(
              id: 'book_$key',
              kind: HubMediaKind.book,
              title: '${e['title']}',
              imageUrl: 'https://covers.openlibrary.org/b/olid/$key-M.jpg',
              subtitle:
                  '${(e['author_name'] as List?)?.first ?? 'Auteur inconnu'}',
              source: 'openlibrary',
            ));
          }
        } catch (_) {}

        return results.take(10).toList();
      },
      fallback: <HubMediaItem>[],
    );
  }

  // ---------------------------------------------------------------------------
  // PRAYER TIMES
  // ---------------------------------------------------------------------------
  Future<HubPrayerTimes?> fetchPrayers(
      {required double lat, required double lng}) async {
    final key = 'pray_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';
    return _cached<HubPrayerTimes?>(
      key,
      const Duration(hours: 6),
      () async {
        final now = DateTime.now();
        final m = now.month.toString().padLeft(2, '0');
        final d = now.day.toString().padLeft(2, '0');
        final dateStr = '${now.year}-$m-$d';
        final uri = Uri.parse(
          'https://api.aladhan.com/v1/timings/$dateStr?latitude=$lat&longitude=$lng&method=2',
        );
        final body = await _getJson(uri, timeout: const Duration(seconds: 6));
        final data = body['data'] as Map?;
        final t = data?['timings'] as Map?;
        if (t == null) return null;

        DateTime parse(String s) {
          final parts = s.split(' ').first.split(':');
          final h = int.tryParse(parts[0]) ?? 0;
          final mi = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
          return DateTime(now.year, now.month, now.day, h, mi);
        }

        return HubPrayerTimes(
          date: now,
          fajr: parse('${t['Fajr']}'),
          sunrise: parse('${t['Sunrise']}'),
          dhuhr: parse('${t['Dhuhr']}'),
          asr: parse('${t['Asr']}'),
          maghrib: parse('${t['Maghrib']}'),
          isha: parse('${t['Isha']}'),
        );
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // RECETTE DU JOUR
  // ---------------------------------------------------------------------------
  Future<HubExternalCard?> fetchRecipeOfTheDay() async {
    return _cached<HubExternalCard?>(
      'meal_today',
      const Duration(hours: 18),
      () async {
        final uri =
            Uri.parse('https://www.themealdb.com/api/json/v1/1/random.php');
        final body = await _getJson(uri, timeout: const Duration(seconds: 6));
        final meals = body['meals'] as List?;
        if (meals == null || meals.isEmpty) return null;
        final m = meals.first as Map;
        return HubExternalCard(
          id: '${m['idMeal']}',
          kind: HubExternalKind.food,
          title: '${m['strMeal']}',
          subtitle: '${m['strArea'] ?? ''} · ${m['strCategory'] ?? ''}',
          description: _safeDescription(m['strInstructions']?.toString()),
          imageUrl: m['strMealThumb']?.toString(),
          iconEmoji: '🍲',
          accentColor: const Color(0xFFE65100),
          ctaLabel: 'Voir la recette',
          ctaRoute: m['strYoutube']?.toString(),
          source: 'TheMealDB',
          timestamp: DateTime.now(),
        );
      },
      fallback: null,
    );
  }

  String _safeDescription(String? raw) {
    final s = (raw ?? '').trim();
    if (s.length <= 200) return s;
    return '${s.substring(0, 200)}…';
  }

  // ---------------------------------------------------------------------------
  // OPENFOODFACTS
  // ---------------------------------------------------------------------------
  Future<HubFoodProduct?> lookupBarcode(String code) async {
    try {
      final uri = Uri.parse(
          'https://world.openfoodfacts.org/api/v2/product/$code.json');
      final body = await _getJson(
        uri,
        timeout: const Duration(seconds: 8),
        headers: {'User-Agent': _userAgent},
      );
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
    } catch (e) {
      debugPrint('[OFF] lookup: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // IP LOCATION
  // ---------------------------------------------------------------------------
  Future<({double lat, double lng, String country, String city})?>
      fetchIpLocation() async {
    return _cached<({double lat, double lng, String country, String city})?>(
      'iploc',
      const Duration(hours: 6),
      () async {
        final uri = Uri.parse('https://ipwho.is/');
        final body = await _getJson(uri, timeout: const Duration(seconds: 5));
        if (body['success'] != true) return null;
        return (
          lat: (body['latitude'] as num).toDouble(),
          lng: (body['longitude'] as num).toDouble(),
          country: '${body['country'] ?? ''}',
          city: '${body['city'] ?? ''}',
        );
      },
      fallback: null,
    );
  }

  // ---------------------------------------------------------------------------
  // OPPORTUNITIES
  // ---------------------------------------------------------------------------
  Future<List<HubOpportunity>> fetchOpportunities({String? country}) async {
    return _cached<List<HubOpportunity>>(
      'opps_${country ?? 'all'}',
      const Duration(hours: 2),
      () async {
        final now = DateTime.now();
        return <HubOpportunity>[
          HubOpportunity(
            id: 'tender_1',
            type: HubOpportunityType.tender,
            source: HubOpportunitySource.tendersApi,
            title: 'Fourniture matériel informatique - Ministère Éducation',
            description:
                'Appel d\'offres pour 500 ordinateurs portables et équipements réseau.',
            organization: 'Ministère de l\'Éducation',
            country: country ?? 'CD',
            sector: 'Technologie',
            amount: 250000,
            currency: 'USD',
            deadline: now.add(const Duration(days: 5)),
            publishedAt: now.subtract(const Duration(days: 2)),
            url: 'https://tendersapi.com/tender/1',
          ),
          HubOpportunity(
            id: 'grant_1',
            type: HubOpportunityType.grant,
            source: HubOpportunitySource.grantsGov,
            title: 'Global Health Research Initiative',
            description:
                'Financement recherche maladies tropicales en Afrique subsaharienne.',
            organization: 'NIH',
            country: 'International',
            sector: 'Santé',
            amount: 500000,
            currency: 'USD',
            deadline: now.add(const Duration(days: 15)),
            publishedAt: now.subtract(const Duration(days: 10)),
            url: 'https://grants.gov/opp/1',
          ),
          HubOpportunity(
            id: 'sam_1',
            type: HubOpportunityType.contract,
            source: HubOpportunitySource.samGov,
            title: 'IT Consulting - Embassy Kinshasa',
            description: 'Services cybersécurité Ambassade US à Kinshasa.',
            organization: 'U.S. Dept. of State',
            country: 'CD',
            sector: 'Technologie',
            amount: 300000,
            currency: 'USD',
            deadline: now.add(const Duration(days: 3)),
            publishedAt: now.subtract(const Duration(days: 7)),
            url: 'https://sam.gov/opp/1',
          ),
        ];
      },
      fallback: <HubOpportunity>[],
    );
  }

  // ---------------------------------------------------------------------------
  // SNAPSHOT GLOBAL
  // ---------------------------------------------------------------------------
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
      fetchedAt: DateTime.now(),
    );
  }

  // ---------------------------------------------------------------------------
  // CACHE HELPERS
  // ---------------------------------------------------------------------------
  Future<T> _cached<T>(
    String key,
    Duration ttl,
    Future<T> Function() fetch, {
    required T fallback,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = '$_cachePrefix$key';
      final raw = prefs.getString(cacheKey);
      if (raw != null) {
        try {
          final decoded = jsonDecode(raw) as Map;
          final ts = DateTime.tryParse('${decoded['ts']}');
          if (ts != null && DateTime.now().difference(ts) < ttl) {
            final data = decoded['data'];
            if (data != null) {
              return _fromCacheJson<T>(data);
            }
          }
        } catch (_) {}
      }
      final value = await fetch();
      try {
        await prefs.setString(
          cacheKey,
          jsonEncode({
            'ts': DateTime.now().toIso8601String(),
            'data': _toCacheJson(value),
          }),
        );
      } catch (_) {}
      return value;
    } catch (e) {
      debugPrint('[HubExt] cache error $key: $e');
      return fallback;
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

  T _fromCacheJson<T>(dynamic raw) {
    try {
      return raw as T;
    } catch (_) {
      throw Exception('Cache cast error');
    }
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 6),
    Map<String, String>? headers,
  }) async {
    final resp = await _http
        .get(uri, headers: {'User-Agent': _userAgent, ...?headers})
        .timeout(timeout);
    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode} ${uri.host}');
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith(_cachePrefix))) {
      await prefs.remove(k);
    }
  }
}
