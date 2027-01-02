// lib/services/hub_external_apis_service.dart
// APIs externes gratuites (sans clé) + cache JSON brut avec stale-while-revalidate.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hub_external_data.dart';

/// Localisation IP enrichie (pays + fuseau IANA) — source unique pour tout le hub.
class HubGeoSpot {
  final double lat, lng;
  final String countryCode, country, city, timezone;
  const HubGeoSpot({
    required this.lat,
    required this.lng,
    required this.countryCode,
    required this.country,
    required this.city,
    required this.timezone,
  });
}

/// Compat ascendante : ancienne signature `fetchIpLocation()`.
class HubIpLocation {
  final double lat, lng;
  final String country, city;
  const HubIpLocation({
    required this.lat,
    required this.lng,
    required this.country,
    required this.city,
  });
}

class HubExternalApisService {
  HubExternalApisService({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  static const _userAgent = 'THIX-ID/3.6 (+https://thix-central.github.io)';
  static const _cachePrefix = 'hub_ext_';

  int get _dayOfYear =>
      DateTime.now().difference(DateTime(DateTime.now().year)).inDays;

  // ---------------------------------------------------------------------------
  // SPORT — TheSportsDB (clé gratuite 123) + fallback ESPN (sans clé, CORS ok)
  // ---------------------------------------------------------------------------
  Future<List<HubMatch>> fetchTodayMatches() async {
    final raw = await _cachedJson('matches_v2', const Duration(minutes: 30), () async {
      final now = DateTime.now();
      final d =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      try {
        final b = await _getJson(Uri.parse(
            'https://www.thesportsdb.com/api/v1/json/123/eventsday.php?d=$d&s=Soccer'));
        final ev = (b['events'] as List?) ?? [];
        if (ev.isNotEmpty) return {'src': 'tsdb', 'events': ev.take(14).toList()};
      } catch (e) {
        debugPrint('[Sport] TheSportsDB: $e');
      }
      // Fallback ESPN
      const leagues = {
        'eng.1': 'Premier League', 'fra.1': 'Ligue 1', 'esp.1': 'LaLiga',
        'ita.1': 'Serie A', 'ger.1': 'Bundesliga', 'uefa.champions': 'Ligue des Champions',
      };
      final out = <Map<String, dynamic>>[];
      await Future.wait(leagues.entries.map((l) async {
        try {
          final b = await _getJson(Uri.parse(
              'https://site.api.espn.com/apis/site/v2/sports/soccer/${l.key}/scoreboard'));
          for (final ev in (b['events'] as List? ?? [])) {
            final comps = (ev['competitions'] as List?) ?? [];
            if (comps.isEmpty) continue;
            final cs = (comps.first['competitors'] as List?) ?? [];
            if (cs.length < 2) continue;
            final h = cs.firstWhere((x) => x['homeAway'] == 'home', orElse: () => cs.first);
            final a = cs.firstWhere((x) => x['homeAway'] == 'away', orElse: () => cs.last);
            out.add({
              'id': '${ev['id']}', 'league': l.value,
              'home': '${h['team']?['displayName'] ?? ''}',
              'away': '${a['team']?['displayName'] ?? ''}',
              'homeLogo': h['team']?['logo'], 'awayLogo': a['team']?['logo'],
              'date': '${ev['date']}',
              'hs': h['score']?.toString(), 'as': a['score']?.toString(),
              'state': '${ev['status']?['type']?['state'] ?? 'pre'}',
            });
          }
        } catch (_) {}
      }));
      out.sort((x, y) => '${x['date']}'.compareTo('${y['date']}'));
      return {'src': 'espn', 'events': out.take(14).toList()};
    });
    if (raw == null) return <HubMatch>[];
    try {
      final ev = (raw['events'] as List?) ?? [];
      if (raw['src'] == 'tsdb') {
        return ev.map<HubMatch>((e) {
          final dt = DateTime.tryParse('${e['dateEvent']}T${e['strTime'] ?? '00:00:00'}');
          return HubMatch(
            id: '${e['idEvent']}',
            league: '${e['strLeague'] ?? 'Football'}',
            homeTeam: '${e['strHomeTeam']}', awayTeam: '${e['strAwayTeam']}',
            homeLogo: e['strHomeThumb']?.toString(), awayLogo: e['strAwayThumb']?.toString(),
            kickoff: dt ?? DateTime.now(),
            homeScore: e['intHomeScore']?.toString(), awayScore: e['intAwayScore']?.toString(),
            isLive: '${e['strStatus']}'.toLowerCase().contains('live'),
          );
        }).toList();
      }
      return ev.map<HubMatch>((e) => HubMatch(
            id: '${e['id']}', league: '${e['league']}',
            homeTeam: '${e['home']}', awayTeam: '${e['away']}',
            homeLogo: e['homeLogo']?.toString(), awayLogo: e['awayLogo']?.toString(),
            kickoff: DateTime.tryParse('${e['date']}')?.toLocal() ?? DateTime.now(),
            homeScore: e['hs']?.toString(), awayScore: e['as']?.toString(),
            isLive: '${e['state']}' == 'in',
          )).toList();
    } catch (e) {
      debugPrint('[Sport] parse: $e');
      return <HubMatch>[];
    }
  }

  // ---------------------------------------------------------------------------
  // FINANCE — Frankfurter → fawazahmed0 (jsDelivr)
  // ---------------------------------------------------------------------------
  Future<HubExchangeRate?> fetchExchange({String base = 'USD'}) async {
    final raw = await _cachedJson('fx_$base', const Duration(hours: 6), () async {
      try {
        final b = await _getJson(Uri.parse('https://api.frankfurter.dev/v1/latest?base=$base'),
            timeout: const Duration(seconds: 5));
        final rates = (b['rates'] as Map?) ?? {};
        if (rates.isNotEmpty) {
          return {
            'base': base,
            'rates': rates.map((k, v) => MapEntry('$k', (v as num).toDouble())),
            'date': '${b['date']}',
            'source': 'frankfurter',
          };
        }
      } catch (e) { debugPrint('[FX] Frankfurter: $e'); }
      try {
        final b = await _getJson(Uri.parse(
            'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/${base.toLowerCase()}.json'),
            timeout: const Duration(seconds: 5));
        final rates = (b[base.toLowerCase()] as Map?) ?? {};
        if (rates.isNotEmpty) {
          return {
            'base': base,
            'rates': rates.map((k, v) => MapEntry('$k'.toUpperCase(), (v as num).toDouble())),
            'date': '${b['date']}',
            'source': 'fawazahmed0',
          };
        }
      } catch (e) { debugPrint('[FX] fawazahmed0: $e'); }
      return null;
    });
    if (raw == null) return null;
    try {
      return HubExchangeRate(
        base: '${raw['base']}',
        rates: (raw['rates'] as Map).map((k, v) => MapEntry('$k', (v as num).toDouble())),
        date: DateTime.tryParse('${raw['date']}') ?? DateTime.now(),
        source: '${raw['source']}',
      );
    } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // SEISMES — USGS
  // ---------------------------------------------------------------------------
  Future<List<HubEarthquake>> fetchEarthquakes() async {
    final raw = await _cachedJson('quakes', const Duration(minutes: 15), () async {
      final b = await _getJson(Uri.parse(
          'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson'));
      final f = (b['features'] as List?) ?? [];
      return f.take(15).map((e) => {
            'id': '${e['id']}',
            'mag': (e['properties']?['mag'] as num?)?.toDouble() ?? 0,
            'place': '${e['properties']?['place'] ?? ''}',
            'time': (e['properties']?['time'] as num?)?.toInt() ?? 0,
            'url': e['properties']?['url']?.toString(),
            'coords': (e['geometry']?['coordinates'] as List?)?.take(3).toList() ?? [0, 0, 0],
          }).toList();
    });
    if (raw == null) return <HubEarthquake>[];
    try {
      return (raw as List).map<HubEarthquake>((e) {
        final c = (e['coords'] as List);
        return HubEarthquake(
          id: '${e['id']}', magnitude: (e['mag'] as num).toDouble(),
          longitude: (c[0] as num).toDouble(), latitude: (c[1] as num).toDouble(),
          depthKm: c.length > 2 ? (c[2] as num?)?.toDouble() ?? 0 : 0,
          place: '${e['place']}',
          time: DateTime.fromMillisecondsSinceEpoch((e['time'] as num).toInt()),
          url: e['url']?.toString(),
        );
      }).toList();
    } catch (_) { return <HubEarthquake>[]; }
  }

  // ---------------------------------------------------------------------------
  // ECONOMIE — Banque mondiale, mrnev=1 (dernière valeur NON VIDE → fin du 0.0 %)
  // ---------------------------------------------------------------------------
  Future<List<HubEconomyIndicator>> fetchEconomy(String countryCode) async {
    const indicators = {
      'NY.GDP.MKTP.CD': 'gdp', 'FP.CPI.TOTL.ZG': 'inflation', 'NY.GDP.MKTP.KD.ZG': 'growth',
    };
    final out = <HubEconomyIndicator>[];
    await Future.wait(indicators.entries.map((e) async {
      final row = await _cachedJson('econ2_${countryCode}_${e.key}', const Duration(days: 1), () async {
        final b = await _getJson(Uri.parse(
            'https://api.worldbank.org/v2/country/$countryCode/indicator/${e.key}?format=json&mrnev=1'));
        final data = (b['data'] as List?) ?? [];
        if (data.length < 2) return null;
        final values = (data[1] as List?) ?? [];
        if (values.isEmpty) return null;
        final r = values.first as Map;
        if (r['value'] == null) return null; // pas de donnée → on n'affiche pas 0.0
        return {
          'value': (r['value'] as num).toDouble(),
          'year': int.tryParse('${r['date']}') ?? 0,
          'country': '${(r['country'] as Map?)?['value'] ?? countryCode}',
        };
      });
      if (row != null) {
        out.add(HubEconomyIndicator(
          countryCode: countryCode, countryName: '${row['country']}',
          indicator: e.value, value: (row['value'] as num).toDouble(),
          year: (row['year'] as num).toInt(),
        ));
      }
    }));
    final order = indicators.values.toList();
    out.sort((a, b) => order.indexOf(a.indicator).compareTo(order.indexOf(b.indicator)));
    return out;
  }

  // ---------------------------------------------------------------------------
  // EPHEMERIDE — Wikimedia "on this day" (FR)
  // ---------------------------------------------------------------------------
  Future<HubEphemeris?> fetchEphemeris({int? month, int? day}) async {
    final now = DateTime.now();
    final m = (month ?? now.month).toString().padLeft(2, '0');
    final d = (day ?? now.day).toString().padLeft(2, '0');
    final raw = await _cachedJson('ephem2_$m$d', const Duration(hours: 12), () async {
      final b = await _getJson(
          Uri.parse('https://api.wikimedia.org/feed/v1/wikipedia/fr/onthisday/all/$m/$d'),
          headers: {'Accept': 'application/json'});
      Map<String, dynamic> norm(Map e) {
        final pages = (e['pages'] as List?) ?? [];
        final first = pages.isNotEmpty ? pages.first : null;
        return {
          'year': (e['year'] as num?)?.toInt() ?? 0,
          'title': '${e['text'] ?? ''}',
          'description': '${e['extract'] ?? ''}',
          'image': (first is Map) ? (first['thumbnail']?['source'])?.toString() : null,
          'pages': pages.take(2).map((p) =>
              'https://fr.wikipedia.org/wiki/${p['normalizedtitle'] ?? p['title']}').toList(),
        };
      }
      return {
        'events': ((b['events'] as List?) ?? []).whereType<Map>().take(3).map(norm).toList(),
        'births': ((b['births'] as List?) ?? []).whereType<Map>().take(2).map(norm).toList(),
      };
    });
    if (raw == null) return null;
    try {
      HubEphemerisEvent from(Map e) => HubEphemerisEvent(
            year: (e['year'] as num).toInt(), title: '${e['title']}',
            description: '${e['description']}', imageUrl: e['image']?.toString(),
            pages: (e['pages'] as List?)?.map((p) => '$p').toList() ?? const [],
          );
      return HubEphemeris(
        day: now.day, month: now.month,
        events: (raw['events'] as List).map((e) => from(e as Map)).toList(),
        births: (raw['births'] as List).map((e) => from(e as Map)).toList(),
      );
    } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // NASA APOD
  // ---------------------------------------------------------------------------
  Future<HubNasaApod?> fetchNasaApod() async {
    final raw = await _cachedJson('apod', const Duration(hours: 18), () async {
      final b = await _getJson(Uri.parse('https://api.nasa.gov/planetary/apod?api_key=DEMO_KEY'));
      return {'title': '${b['title'] ?? ''}', 'explanation': '${b['explanation'] ?? ''}',
              'url': b['url']?.toString(), 'hdurl': b['hdurl']?.toString(),
              'media_type': '${b['media_type'] ?? 'image'}', 'date': '${b['date']}'};
    });
    if (raw == null) return null;
    try {
      return HubNasaApod(
        title: '${raw['title']}', explanation: '${raw['explanation']}',
        url: raw['url']?.toString(), hdUrl: raw['hdurl']?.toString(),
        mediaType: '${raw['media_type']}',
        date: DateTime.tryParse('${raw['date']}') ?? DateTime.now(),
      );
    } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // SOLEIL — Open-Meteo (heure LOCALE du lieu, timezone=auto) → sunrise-sunset.org
  // ---------------------------------------------------------------------------
  Future<HubSunriseSunset?> fetchSunrise({required double lat, required double lng}) async {
    final key = 'sun2_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';
    final raw = await _cachedJson(key, const Duration(hours: 6), () async {
      try {
        final b = await _getJson(Uri.parse(
            'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lng'
            '&daily=sunrise,sunset&forecast_days=1&timezone=auto'));
        final d = b['daily'] as Map?;
        final sr = (d?['sunrise'] as List?)?.first;
        final ss = (d?['sunset'] as List?)?.first;
        if (sr != null && ss != null) return {'sr': '$sr', 'ss': '$ss', 'local': true};
      } catch (e) { debugPrint('[Sun] Open-Meteo: $e'); }
      final b = await _getJson(Uri.parse(
          'https://api.sunrise-sunset.org/json?lat=$lat&lng=$lng&formatted=0'));
      final r = b['results'] as Map?;
      if (r == null) return null;
      return {'sr': '${r['sunrise']}', 'ss': '${r['sunset']}', 'local': false};
    });
    if (raw == null) return null;
    try {
      var sr = DateTime.parse('${raw['sr']}');
      var ss = DateTime.parse('${raw['ss']}');
      if (raw['local'] != true) { sr = sr.toLocal(); ss = ss.toLocal(); }
      return HubSunriseSunset(sunrise: sr, sunset: ss, dayLength: ss.difference(sr));
    } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // MEDIA TRENDING — Jikan + OpenLibrary
  // ---------------------------------------------------------------------------
  Future<List<HubMediaItem>> fetchTrendingMedia() async {
    final raw = await _cachedJson('media_trend2', const Duration(hours: 3), () async {
      final out = <Map<String, dynamic>>[];
      try {
        final b = await _getJson(Uri.parse('https://api.jikan.moe/v4/top/anime?limit=5'),
            timeout: const Duration(seconds: 7));
        for (final e in (b['data'] as List?) ?? []) {
          out.add({'id': 'anime_${e['mal_id']}', 'kind': 'anime', 'title': '${e['title']}',
                   'image': e['images']?['jpg']?['image_url']?.toString(),
                   'subtitle': '${e['episodes'] ?? '?'} ép. · ${e['year'] ?? ''}',
                   'score': (e['score'] as num?)?.toDouble(), 'source': 'jikan'});
        }
      } catch (_) {}
      try {
        final b = await _getJson(Uri.parse(
            'https://openlibrary.org/search.json?subject:fiction&sort=rating&limit=4'),
            timeout: const Duration(seconds: 7));
        for (final e in (b['docs'] as List?) ?? []) {
          final key = '${e['cover_edition_key'] ?? (e['cover_i'] ?? '')}';
          out.add({'id': 'book_${e['key']}', 'kind': 'book', 'title': '${e['title']}',
                   'image': key.isNotEmpty ? 'https://covers.openlibrary.org/b/olid/$key-M.jpg' : null,
                   'subtitle': '${(e['author_name'] as List?)?.first ?? 'Auteur inconnu'}',
                   'score': null, 'source': 'openlibrary'});
        }
      } catch (_) {}
      return out.take(10).toList();
    });
    if (raw == null) return <HubMediaItem>[];
    try {
      return (raw as List).map<HubMediaItem>((e) => HubMediaItem(
            id: '${e['id']}',
            kind: '${e['kind']}' == 'anime' ? HubMediaKind.anime : HubMediaKind.book,
            title: '${e['title']}', imageUrl: e['image']?.toString(),
            subtitle: e['subtitle']?.toString(), score: (e['score'] as num?)?.toDouble(),
            source: '${e['source']}',
          )).toList();
    } catch (_) { return <HubMediaItem>[]; }
  }

  // ---------------------------------------------------------------------------
  // PRIERES — Aladhan (méthode + fuseau configurables, cache par DATE)
  // ---------------------------------------------------------------------------
  Future<HubPrayerTimes?> fetchPrayers({
    required double lat, required double lng, int method = 2, String? timezone,
  }) async {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
    final key = 'pray2_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}_${dateStr}_$method'
        '${timezone != null ? '_$timezone' : ''}';
    final raw = await _cachedJson(key, const Duration(hours: 6), () async {
      final tz = timezone != null ? '&timezone=${Uri.encodeQueryComponent(timezone)}' : '';
      final b = await _getJson(Uri.parse(
          'https://api.aladhan.com/v1/timings/$dateStr?latitude=$lat&longitude=$lng&method=$method$tz'));
      final t = (b['data'] as Map?)?['timings'] as Map?;
      if (t == null) return null;
      return {'Fajr': '${t['Fajr']}', 'Sunrise': '${t['Sunrise']}', 'Dhuhr': '${t['Dhuhr']}',
              'Asr': '${t['Asr']}', 'Maghrib': '${t['Maghrib']}', 'Isha': '${t['Isha']}'};
    });
    if (raw == null) return null;
    try {
      DateTime p(String s) {
        final parts = s.split(' ').first.split(':');
        return DateTime(now.year, now.month, now.day,
            int.tryParse(parts[0]) ?? 0, int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
      }
      return HubPrayerTimes(
        date: now, fajr: p('${raw['Fajr']}'), sunrise: p('${raw['Sunrise']}'),
        dhuhr: p('${raw['Dhuhr']}'), asr: p('${raw['Asr']}'),
        maghrib: p('${raw['Maghrib']}'), isha: p('${raw['Isha']}'),
      );
    } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // RECETTE DU JOUR — TheMealDB
  // ---------------------------------------------------------------------------
  Future<HubExternalCard?> fetchRecipeOfTheDay() async {
    final raw = await _cachedJson('meal_today2', const Duration(hours: 18), () async {
      final b = await _getJson(Uri.parse('https://www.themealdb.com/api/json/v1/1/random.php'));
      final meals = (b['meals'] as List?) ?? [];
      if (meals.isEmpty) return null;
      final m = meals.first as Map;
      return {'id': '${m['idMeal']}', 'name': '${m['strMeal']}',
              'area': '${m['strArea'] ?? ''}', 'cat': '${m['strCategory'] ?? ''}',
              'instructions': _safeDescription(m['strInstructions']?.toString()),
              'image': m['strMealThumb']?.toString(), 'youtube': m['strYoutube']?.toString()};
    });
    if (raw == null) return null;
    try {
      return HubExternalCard(
        id: '${raw['id']}', kind: HubExternalKind.food, title: '${raw['name']}',
        subtitle: '${raw['area']} · ${raw['cat']}', description: '${raw['instructions']}',
        imageUrl: raw['image']?.toString(), iconEmoji: '🍲',
        accentColor: const Color(0xFFE65100), ctaLabel: 'Voir la recette',
        ctaRoute: raw['youtube']?.toString(), source: 'TheMealDB', timestamp: DateTime.now(),
      );
    } catch (_) { return null; }
  }

  String _safeDescription(String? raw) {
    final s = (raw ?? '').trim();
    return s.length <= 200 ? s : '${s.substring(0, 200)}…';
  }

  // ---------------------------------------------------------------------------
  // OPENFOODFACTS
  // ---------------------------------------------------------------------------
  Future<HubFoodProduct?> lookupBarcode(String code) async {
    try {
      final b = await _getJson(
          Uri.parse('https://world.openfoodfacts.org/api/v2/product/$code.json'),
          timeout: const Duration(seconds: 8));
      if (b['status'] != 1) return null;
      final p = b['product'] as Map;
      return HubFoodProduct(
        barcode: code, name: '${p['product_name'] ?? p['generic_name'] ?? 'Produit'}',
        brand: p['brands']?.toString(), imageUrl: p['image_front_url']?.toString(),
        nutriScore: p['nutriscore_grade']?.toString().toUpperCase(),
        novaGroup: (p['nova_group'] as num?)?.toInt(),
      );
    } catch (e) {
      debugPrint('[OFF] lookup: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // GEO — ipwho.is → ipapi.co (pays + fuseau IANA en plus)
  // ---------------------------------------------------------------------------
  Future<HubGeoSpot?> fetchGeo() async {
    final raw = await _cachedJson('geo_v1', const Duration(hours: 6), () async {
      try {
        final b = await _getJson(Uri.parse('https://ipwho.is/'), timeout: const Duration(seconds: 5));
        if (b['success'] == true && b['latitude'] != null) {
          return {'lat': b['latitude'], 'lng': b['longitude'],
                  'cc': '${b['country_code'] ?? ''}', 'country': '${b['country'] ?? ''}',
                  'city': '${b['city'] ?? ''}', 'tz': '${(b['timezone'] as Map?)?['id'] ?? ''}'};
        }
      } catch (e) { debugPrint('[Geo] ipwho: $e'); }
      try {
        final b = await _getJson(Uri.parse('https://ipapi.co/json/'), timeout: const Duration(seconds: 5));
        if (b['latitude'] != null) {
          return {'lat': b['latitude'], 'lng': b['longitude'],
                  'cc': '${b['country_code'] ?? ''}', 'country': '${b['country_name'] ?? ''}',
                  'city': '${b['city'] ?? ''}', 'tz': '${b['timezone'] ?? ''}'};
        }
      } catch (e) { debugPrint('[Geo] ipapi: $e'); }
      return null;
    });
    if (raw == null) return null;
    try {
      return HubGeoSpot(
        lat: (raw['lat'] as num).toDouble(),
        lng: (raw['lng'] as num).toDouble(),
        countryCode: '${raw['cc']}',
        country: '${raw['country']}',
        city: '${raw['city']}',
        timezone: '${raw['tz']}',
      );
    } catch (_) { return null; }
  }

  /// Compat ascendante (ancienne signature).
  Future<HubIpLocation?> fetchIpLocation() async {
    final g = await fetchGeo();
    if (g == null) return null;
    return HubIpLocation(
      lat: g.lat,
      lng: g.lng,
      country: g.country,
      city: g.city,
    );
  }

  // ---------------------------------------------------------------------------
  // OPPORTUNITES — RÉELLES : Remotive → Jobicy → Arbeitnow (fin des mocks)
  // ---------------------------------------------------------------------------
  Future<List<HubRemoteJob>> fetchRemoteJobs() async {
    final raw = await _cachedJson('jobs_v1', const Duration(hours: 6), () async {
      try {
        final b = await _getJson(Uri.parse('https://remotive.com/api/remote-jobs?limit=15'),
            timeout: const Duration(seconds: 8));
        final l = ((b['jobs'] as List?) ?? []).map((m) => {
              'title': '${m['title']}', 'company': '${m['company_name']}',
              'location': '${m['candidate_required_location'] ?? 'Remote'}',
              'url': '${m['url']}', 'source': 'Remotive',
              'logo': m['company_logo']?.toString(), 'salary': m['salary']?.toString(),
            }).toList();
        if (l.isNotEmpty) return l;
      } catch (e) { debugPrint('[Jobs] Remotive: $e'); }
      try {
        final b = await _getJson(Uri.parse('https://jobicy.com/api/v2/remote-jobs?count=12'),
            timeout: const Duration(seconds: 8));
        final l = ((b['jobs'] as List?) ?? []).map((m) => {
              'title': '${m['jobTitle']}', 'company': '${m['companyName']}',
              'location': '${m['jobGeo'] ?? 'Remote'}', 'url': '${m['url']}',
              'source': 'Jobicy', 'logo': m['companyLogo']?.toString(), 'salary': null,
            }).toList();
        if (l.isNotEmpty) return l;
      } catch (e) { debugPrint('[Jobs] Jobicy: $e'); }
      try {
        final b = await _getJson(Uri.parse('https://www.arbeitnow.com/api/job-board-api'),
            timeout: const Duration(seconds: 8));
        return ((b['data'] as List?) ?? []).take(12).map((m) => {
              'title': '${m['title']}', 'company': '${m['company_name']}',
              'location': '${m['location'] ?? ''}', 'url': '${m['url']}',
              'source': 'Arbeitnow', 'logo': null, 'salary': null,
            }).toList();
      } catch (e) { debugPrint('[Jobs] Arbeitnow: $e'); }
      return null;
    });
    if (raw == null) return <HubRemoteJob>[];
    try {
      return (raw as List).map<HubRemoteJob>((e) => HubRemoteJob(
            title: '${e['title']}', company: '${e['company']}', location: '${e['location']}',
            url: '${e['url']}', source: '${e['source']}',
            logoUrl: e['logo']?.toString(), salary: e['salary']?.toString(),
          )).toList();
    } catch (_) { return <HubRemoteJob>[]; }
  }

  Future<List<HubOpportunity>> fetchOpportunities({String? country}) async {
    final jobs = await fetchRemoteJobs();
    return jobs.map((j) => HubOpportunity(
          id: 'job_${j.url.hashCode}',
          type: HubOpportunityType.job,
          source: HubOpportunitySource.tendersApi, // TODO: ajouter remotive/jobicy à l'enum
          title: j.title,
          description: j.salary?.isNotEmpty == true ? j.salary! : 'Poste remote — ${j.location}',
          organization: j.company, logoUrl: j.logoUrl,
          country: j.location, sector: 'Remote',
          publishedAt: DateTime.now(), url: j.url,
          metadata: {'provider': j.source},
        )).toList();
  }

  // ---------------------------------------------------------------------------
  // 🆕 CITATION — Kaamelott (FR) → DummyJSON (EN)
  // ---------------------------------------------------------------------------
  Future<HubQuote?> fetchQuote({int variant = 0}) async {
    final raw = await _cachedJson('quote_v$variant', const Duration(hours: 3), () async {
      try {
        final b = await _getJson(Uri.parse('https://kaamelott.chaudie.re/api/random'));
        final c = b['citation'];
        if (c is Map && c['citation'] != null) {
          return {'text': '${c['citation']}',
                  'author': '${c['infos']?['personnage'] ?? 'Kaamelott'}', 'source': 'Kaamelott'};
        }
      } catch (e) { debugPrint('[Quote] Kaamelott: $e'); }
      try {
        final b = await _getJson(Uri.parse('https://dummyjson.com/quotes/random'));
        if (b['quote'] != null) {
          return {'text': '${b['quote']}', 'author': '${b['author']}', 'source': 'DummyJSON'};
        }
      } catch (e) { debugPrint('[Quote] DummyJSON: $e'); }
      return null;
    });
    if (raw == null) return null;
    return HubQuote(text: '${raw['text']}', author: '${raw['author']}', source: '${raw['source']}');
  }

  // ---------------------------------------------------------------------------
  // 🆕 VERSET DU JOUR — Louis Segond FR (bible.helloao.org) → OurManna
  // ---------------------------------------------------------------------------
  static const _dailyVerses = [
    ['GEN', 1, 1], ['PSA', 23, 1], ['PSA', 91, 1], ['PRO', 3, 5], ['ISA', 40, 31],
    ['JER', 29, 11], ['MAT', 6, 33], ['MAT', 11, 28], ['JHN', 3, 16], ['JHN', 14, 27],
    ['ROM', 8, 28], ['PHP', 4, 13], ['PHP', 4, 6], ['GAL', 5, 22], ['EPH', 2, 8],
    ['HEB', 11, 1], ['JAS', 1, 5], ['1PE', 5, 7], ['1JN', 4, 19], ['REV', 21, 4],
    ['PSA', 121, 1], ['PSA', 46, 2], ['DEU', 31, 6], ['JOS', 1, 9], ['PSA', 37, 4],
    ['PRO', 16, 3], ['MIC', 6, 8], ['MAT', 28, 20], ['LUK', 1, 37], ['JHN', 16, 33],
    ['2TI', 1, 7],
  ];

  Future<HubVerse?> fetchVerseOfTheDay() async {
    final v = _dailyVerses[_dayOfYear % _dailyVerses.length];
    final raw = await _cachedJson('verse2_${v[0]}_${v[1]}_${v[2]}', const Duration(days: 30), () async {
      try {
        final b = await _getJson(Uri.parse(
            'https://bible.helloao.org/api/fra_lsg/${v[0]}/${v[1]}.json'),
            timeout: const Duration(seconds: 8));
        final txt = _findVerse(b, v[2] as int);
        if (txt != null && txt.trim().isNotEmpty) {
          return {'text': txt.trim(), 'ref': '${v[0]} ${v[1]}:${v[2]}', 'source': 'Louis Segond'};
        }
      } catch (e) { debugPrint('[Verse] helloao: $e'); }
      try {
        final b = await _getJson(Uri.parse(
            'https://beta.ourmanna.com/api/v1/get/?format=json&order=daily'));
        final d = b['verse']?['details'];
        if (d != null) {
          return {'text': '${d['text']}'.trim(), 'ref': '${d['reference']}', 'source': 'OurManna'};
        }
      } catch (e) { debugPrint('[Verse] OurManna: $e'); }
      return null;
    });
    if (raw == null) return null;
    return HubVerse(text: '${raw['text']}', reference: '${raw['ref']}', source: '${raw['source']}');
  }

  String? _findVerse(dynamic n, int num) {
    if (n is Map) {
      if (n['type'] == 'verse' && n['number'] == num) {
        final c = n['content'];
        if (c is String) return c;
        if (c is List) {
          return c.map((e) => e is String ? e : (e is Map ? '${e['text'] ?? ''}' : '')).join(' ');
        }
      }
      for (final x in n.values) { final r = _findVerse(x, num); if (r != null) return r; }
    } else if (n is List) {
      for (final x in n) { final r = _findVerse(x, num); if (r != null) return r; }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 🆕 CONTE / DÉCOUVERTE — Wikipédia FR (article aléatoire)
  // ---------------------------------------------------------------------------
  Future<HubStory?> fetchRandomStory({int variant = 0}) async {
    final raw = await _cachedJson('story_v$variant', const Duration(hours: 6), () async {
      final b = await _getJson(Uri.parse('https://fr.wikipedia.org/api/rest_v1/page/random/summary'));
      if (b['title'] == null) return null;
      return {'title': '${b['title']}', 'extract': '${b['extract'] ?? ''}',
              'url': '${b['content_urls']?['desktop']?['page'] ?? ''}',
              'image': b['thumbnail']?['source']?.toString()};
    });
    if (raw == null) return null;
    return HubStory(title: '${raw['title']}', extract: '${raw['extract']}',
        url: '${raw['url']}', imageUrl: raw['image']?.toString());
  }

  // ---------------------------------------------------------------------------
  // 🆕 PAYS — REST Countries v3.1 (`fields` obligatoire, réponse allégée en cache)
  // ---------------------------------------------------------------------------
  Future<List<HubCountryInfo>> fetchCountries() async {
    final raw = await _cachedJson('countries_v2', const Duration(days: 7), () async {
      final b = await _getJson(Uri.parse(
          'https://restcountries.com/v3.1/all?fields=name,cca2,flags,capital,population,region,languages,currencies,translations'),
          timeout: const Duration(seconds: 10));
      final list = (b['data'] as List?) ?? [];
      return list.map((m) {
        final capitalField = m['capital'];
        final capitalStr = (capitalField is List && capitalField.isNotEmpty)
            ? '${capitalField.first}'
            : '—';
        return {
          'cca2': '${m['cca2'] ?? ''}',
          'name': '${m['name']?['common'] ?? ''}',
          'fr': '${m['translations']?['fra']?['common'] ?? m['name']?['common'] ?? ''}',
          'flag': '${m['flags']?['png'] ?? ''}',
          'capital': capitalStr,
          'pop': (m['population'] as num?)?.toInt() ?? 0,
          'region': '${m['region'] ?? ''}',
          'langs': (m['languages'] as Map?)?.values.map((e) => '$e').take(3).toList() ?? <String>[],
          'curs': (m['currencies'] as Map?)?.values.map((e) => '${e['name']}').take(2).toList() ?? <String>[],
        };
      }).toList();
    });
    if (raw == null) return <HubCountryInfo>[];
    try {
      return (raw as List).map<HubCountryInfo>((e) => HubCountryInfo(
            cca2: '${e['cca2']}', name: '${e['name']}', nameFr: '${e['fr']}',
            flagUrl: '${e['flag']}', region: '${e['region']}', capital: '${e['capital']}',
            population: (e['pop'] as num).toInt(),
            languages: (e['langs'] as List).map((x) => '$x').toList(),
            currencies: (e['curs'] as List).map((x) => '$x').toList(),
          )).toList();
    } catch (_) { return <HubCountryInfo>[]; }
  }

  /// Pays du jour (rotation stable) — variant = décalage pour varier les cartes.
  Future<HubCountryInfo?> fetchCountryOfDay({int variant = 0}) async {
    final l = await fetchCountries();
    if (l.isEmpty) return null;
    return l[(_dayOfYear * 7 + variant * 13) % l.length];
  }

  // ---------------------------------------------------------------------------
  // 🆕 CULTURE — résumé Wikipédia FR d'un pays
  // ---------------------------------------------------------------------------
  Future<HubStory?> fetchCountryCulture(String countryNameFr) async {
    final raw = await _cachedJson('culture_$countryNameFr', const Duration(days: 3), () async {
      final b = await _getJson(Uri.parse(
          'https://fr.wikipedia.org/api/rest_v1/page/summary/${Uri.encodeComponent(countryNameFr)}'));
      if (b['extract'] == null || '${b['extract']}'.isEmpty) return null;
      return {'title': '${b['title']}', 'extract': '${b['extract']}',
              'url': '${b['content_urls']?['desktop']?['page'] ?? ''}',
              'image': b['thumbnail']?['source']?.toString()};
    });
    if (raw == null) return null;
    return HubStory(title: '${raw['title']}', extract: '${raw['extract']}',
        url: '${raw['url']}', imageUrl: raw['image']?.toString());
  }

  // ---------------------------------------------------------------------------
  // 🆕 STATISTIQUES PAYS — Banque mondiale (mrnev=1, 7 indicateurs en parallèle)
  // ---------------------------------------------------------------------------
  Future<List<HubCountryStat>> fetchCountryStats(String cca2) async {
    const ind = {
      'SP.POP.TOTL': 'Population', 'NY.GDP.MKTP.CD': 'PIB', 'NY.GDP.PCAP.CD': 'PIB/hab.',
      'FP.CPI.TOTL.ZG': 'Inflation', 'NY.GDP.MKTP.KD.ZG': 'Croissance',
      'SL.UEM.TOTL.ZS': 'Chômage', 'SP.DYN.LE00.IN': 'Espérance de vie',
    };
    final out = <HubCountryStat>[];
    await Future.wait(ind.entries.map((e) async {
      final row = await _cachedJson('stat_${cca2}_${e.key}', const Duration(days: 7), () async {
        final b = await _getJson(Uri.parse(
            'https://api.worldbank.org/v2/country/$cca2/indicator/${e.key}?format=json&mrnev=1'));
        final data = (b['data'] as List?) ?? [];
        if (data.length < 2) return null;
        final values = (data[1] as List?) ?? [];
        if (values.isEmpty || values.first['value'] == null) return null;
        return {'v': (values.first['value'] as num).toDouble(),
                'y': int.tryParse('${values.first['date']}') ?? 0};
      });
      if (row != null) {
        out.add(HubCountryStat(label: e.value,
            value: _fmtStat(e.key, (row['v'] as num).toDouble()),
            year: (row['y'] as num).toInt()));
      }
    }));
    final order = ind.values.toList();
    out.sort((a, b) => order.indexOf(a.label).compareTo(order.indexOf(b.label)));
    return out;
  }

  String _fmtStat(String k, double v) {
    if (k == 'NY.GDP.MKTP.CD') {
      return v >= 1e12 ? '${(v / 1e12).toStringAsFixed(1)} Bn \$' : '${(v / 1e9).toStringAsFixed(1)} Md \$';
    }
    if (k == 'SP.POP.TOTL') return v >= 1e6 ? '${(v / 1e6).toStringAsFixed(1)} M' : '${v.round()}';
    if (k == 'NY.GDP.PCAP.CD') return '${v.round()} \$';
    if (k == 'SP.DYN.LE00.IN') return '${v.toStringAsFixed(1)} ans';
    return '${v.toStringAsFixed(1)} %';
  }

  // ---------------------------------------------------------------------------
  // 🆕 HAUTES AUTORITÉS MONDE — Wikidata SPARQL (P6/P35 courants, nom du pays)
  // ---------------------------------------------------------------------------
  Future<List<HubWorldLeader>> fetchWorldLeaders() async {
    const q = '''
SELECT ?countryLabel ?flag ?personLabel ?role ?image WHERE {
  VALUES ?country { wd:Q974 wd:Q971 wd:Q1009 wd:Q1008 wd:Q912 wd:Q1033 wd:Q1036 wd:Q1037
                    wd:Q924 wd:Q1028 wd:Q258 wd:Q115 wd:Q1000 wd:Q945 wd:Q916 wd:Q1041
                    wd:Q142 wd:Q30 wd:Q145 wd:Q155 }
  { ?country wdt:P6 ?person. BIND("Chef du gouvernement" AS ?role) }
  UNION { ?country wdt:P35 ?person. BIND("Chef de l'État" AS ?role) }
  OPTIONAL { ?person wdt:P18 ?image. }
  OPTIONAL { ?country wdt:P41 ?flag. }
  SERVICE wikibase:label { bd:serviceParam wikibase:language "fr,en". }
}''';
    final raw = await _cachedJson('leaders_v1', const Duration(hours: 24), () async {
      final b = await _getJson(
          Uri.parse('https://query.wikidata.org/sparql?format=json&query=${Uri.encodeQueryComponent(q)}'),
          timeout: const Duration(seconds: 12),
          headers: {'Accept': 'application/sparql-results+json'});
      final rows = (b['results']?['bindings'] as List?) ?? [];
      final out = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (final r in rows) {
        final name = '${r['personLabel']?['value'] ?? ''}';
        final country = '${r['countryLabel']?['value'] ?? ''}';
        if (name.isEmpty || RegExp(r'^Q\d+$').hasMatch(name)) continue;
        final k = '$name|$country';
        if (!seen.add(k)) continue;
        out.add({'name': name, 'role': '${r['role']?['value'] ?? ''}', 'country': country,
                 'flag': r['flag']?['value']?.toString(),
                 'image': _thumb(r['image']?['value']?.toString(), 160)});
      }
      return out;
    });
    if (raw == null) return <HubWorldLeader>[];
    try {
      return (raw as List).map<HubWorldLeader>((e) => HubWorldLeader(
            name: '${e['name']}', role: '${e['role']}', country: '${e['country']}',
            flagUrl: e['flag']?.toString(), imageUrl: e['image']?.toString(),
          )).toList();
    } catch (_) { return <HubWorldLeader>[]; }
  }

  String? _thumb(String? url, int w) {
    if (url == null || url.isEmpty) return null;
    return url.contains('?') ? '$url&width=$w' : '$url?width=$w';
  }

  // ---------------------------------------------------------------------------
  // 🆕 MENU DU JOUR — TheMealDB randomselection (entrée / plat / dessert)
  // ---------------------------------------------------------------------------
  Future<List<HubExternalCard>> fetchMenuOfTheDay() async {
    // ⚠️ Sets déclarés comme constantes locales AVANT le closure → évite
    // le bug analyzer 3.4 sur les Set littéraux multi-lignes en argument.
    const starters = <String>{'Starter', 'Side'};
    const mains = <String>{
      'Beef', 'Chicken', 'Pork', 'Seafood', 'Lamb',
      'Pasta', 'Vegetarian', 'Vegan', 'Miscellaneous', 'Goat',
    };
    const desserts = <String>{'Dessert'};

    final raw = await _cachedJson('menu_v1', const Duration(hours: 12), () async {
      final b = await _getJson(Uri.parse(
          'https://www.themealdb.com/api/json/v1/1/randomselection.php'));
      final meals = ((b['meals'] as List?) ?? []).whereType<Map>().toList();

      Map? pick(Set<String> cats, Set<String> used) {
        for (final m in meals) {
          final id = '${m['idMeal']}';
          if (!used.contains(id) && cats.contains('${m['strCategory']}')) {
            used.add(id);
            return m;
          }
        }
        return null;
      }

      final used = <String>{};
      final candidates = <Map?>[
        pick(starters, used),
        pick(mains, used),
        pick(desserts, used),
      ];
      final picks = candidates.whereType<Map>().toList();

      return picks.map((m) => {
        'id': '${m['idMeal']}',
        'name': '${m['strMeal']}',
        'image': '${m['strMealThumb']}',
        'cat': '${m['strCategory'] ?? ''}',
        'area': '${m['strArea'] ?? ''}',
      }).toList();
    });
    if (raw == null) return <HubExternalCard>[];
    try {
      return (raw as List).map<HubExternalCard>((e) => HubExternalCard(
            id: '${e['id']}', kind: HubExternalKind.food, title: '${e['name']}',
            subtitle: '${e['area']} · ${e['cat']}', imageUrl: '${e['image']}',
            iconEmoji: '🍽️', accentColor: const Color(0xFFD84315),
            ctaLabel: 'Voir la recette', ctaRoute: 'https://www.themealdb.com/meal/${e['id']}',
            source: 'TheMealDB', timestamp: DateTime.now(),
          )).toList();
    } catch (_) { return <HubExternalCard>[]; }
  }

  // ---------------------------------------------------------------------------
  // 🆕 QUALITÉ DE L'AIR — Open-Meteo (sans clé)
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchAirQuality({required double lat, required double lng}) async {
    final raw = await _cachedJson(
        'air_${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}', const Duration(hours: 1), () async {
      final b = await _getJson(Uri.parse(
          'https://air-quality-api.open-meteo.com/v1/air-quality?latitude=$lat&longitude=$lng'
          '&current=european_aqi,pm2_5,pm10'));
      final c = b['current'] as Map?;
      if (c == null) return null;
      return {'aqi': c['european_aqi'], 'pm25': c['pm2_5'], 'pm10': c['pm10']};
    });
    return raw == null ? null : Map<String, dynamic>.from(raw as Map);
  }

  // ---------------------------------------------------------------------------
  // 🆕 JOURS FÉRIÉS — Nager.Date (pays → monde si non couvert)
  // ---------------------------------------------------------------------------
  Future<List<Map<String, dynamic>>> fetchNextHolidays(String cca2) async {
    final raw = await _cachedJson('holidays_$cca2', const Duration(hours: 24), () async {
      List norm(List l) => l.take(4).map((m) => {
            'date': '${m['date']}', 'name': '${m['name']}',
            'localName': '${m['localName'] ?? m['name']}', 'cc': '${m['countryCode'] ?? cca2}',
          }).toList();
      try {
        final b = await _getJson(Uri.parse('https://date.nager.at/api/v3/NextPublicHolidays/$cca2'));
        final l = (b['data'] as List?) ?? [];
        if (l.isNotEmpty) return norm(l);
      } catch (e) { debugPrint('[Holidays] $cca2: $e'); }
      try {
        final b = await _getJson(Uri.parse('https://date.nager.at/api/v3/NextPublicHolidaysWorldwide'));
        return norm((b['data'] as List?) ?? []);
      } catch (_) { return null; }
    });
    if (raw == null) return <Map<String, dynamic>>[];
    return (raw as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---------------------------------------------------------------------------
  // 🆕 QUIZ — OpenTDB (sans clé)
  // ---------------------------------------------------------------------------
  Future<HubQuiz?> fetchQuiz({int variant = 0}) async {
    final raw = await _cachedJson('quiz_v$variant', const Duration(minutes: 30), () async {
      final b = await _getJson(Uri.parse(
          'https://opentdb.com/api.php?amount=1&type=multiple&encode=url3986'));
      final results = (b['results'] as List?) ?? [];
      if (results.isEmpty) return null;
      final r = results.first as Map;
      String d(String s) => Uri.decodeComponent(s);
      final correct = d('${r['correct_answer']}');
      final answers = <String>[correct,
        ...((r['incorrect_answers'] as List?) ?? []).map((e) => d('$e'))];
      answers.shuffle(Random(_dayOfYear * 7 + variant));
      return {'q': d('${r['question']}'), 'correct': correct, 'answers': answers};
    });
    if (raw == null) return null;
    return HubQuiz(question: '${raw['q']}', correctAnswer: '${raw['correct']}',
        answers: (raw['answers'] as List).map((e) => '$e').toList());
  }

  // ---------------------------------------------------------------------------
  // 🆕 BLAGUE — JokeAPI (FR, safe)
  // ---------------------------------------------------------------------------
  Future<String?> fetchJoke({int variant = 0}) async {
    final raw = await _cachedJson('joke_v$variant', const Duration(hours: 2), () async {
      final b = await _getJson(Uri.parse(
          'https://v2.jokeapi.dev/joke/Any?lang=fr&blacklistFlags=nsfw,religious,political,racist,sexist,explicit'));
      if (b['error'] == true) return null;
      final text = b['type'] == 'twopart' ? '${b['setup']}\n${b['delivery']}' : '${b['joke']}';
      return {'text': text};
    });
    return raw == null ? null : '${raw['text']}';
  }

  // ---------------------------------------------------------------------------
  // 🆕 ISS EN DIRECT — wheretheiss.at
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchIssPosition() async {
    final raw = await _cachedJson('iss', const Duration(minutes: 5), () async {
      final b = await _getJson(Uri.parse('https://api.wheretheiss.at/v1/satellites/25544'));
      if (b['latitude'] == null) return null;
      return {'lat': b['latitude'], 'lng': b['longitude'],
              'alt': b['altitude'], 'vel': b['velocity']};
    });
    return raw == null ? null : Map<String, dynamic>.from(raw as Map);
  }

  // ---------------------------------------------------------------------------
  // 🆕 CRYPTO — CoinGecko (sans clé)
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchCryptoPrices() async {
    final raw = await _cachedJson('crypto', const Duration(minutes: 15), () async {
      final b = await _getJson(Uri.parse(
          'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana'
          '&vs_currencies=usd&include_24hr_change=true'));
      if (b['bitcoin'] == null) return null;
      return b;
    });
    return raw == null ? null : Map<String, dynamic>.from(raw as Map);
  }

  // ---------------------------------------------------------------------------
  // 🆕 TECH — Hacker News (top stories)
  // ---------------------------------------------------------------------------
  Future<List<Map<String, dynamic>>> fetchTechHeadlines() async {
    final raw = await _cachedJson('tech_v1', const Duration(hours: 1), () async {
      final b = await _getJson(Uri.parse('https://hacker-news.firebaseio.com/v0/topstories.json'));
      final ids = ((b['data'] as List?) ?? []).take(6).toList();
      final items = await Future.wait(ids.map((id) async {
        try {
          final it = await _getJson(Uri.parse('https://hacker-news.firebaseio.com/v0/item/$id.json'));
          if (it['title'] == null) return null;
          return {'title': '${it['title']}', 'url': it['url']?.toString(),
                  'score': (it['score'] as num?)?.toInt() ?? 0};
        } catch (_) { return null; }
      }));
      final out = items.whereType<Map<String, dynamic>>().toList();
      return out.isEmpty ? null : out;
    });
    if (raw == null) return <Map<String, dynamic>>[];
    return (raw as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---------------------------------------------------------------------------
  // SNAPSHOT GLOBAL (signature compatible + options prière)
  // ---------------------------------------------------------------------------
  Future<HubExternalSnapshot> fetchSnapshot({
    String currency = 'USD',
    String economyCountry = 'CD',
    required double userLat,
    required double userLng,
    int prayerMethod = 2,
    String? timezone,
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
      fetchPrayers(lat: userLat, lng: userLng, method: prayerMethod, timezone: timezone)
          .catchError((_) => null),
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
  // CACHE — JSON BRUT (sérialisable) + stale-while-revalidate.
  // Corrige l'ancien bug : `raw as T` échouait sur les modèles → cartes vides.
  // ---------------------------------------------------------------------------
  Future<dynamic> _cachedJson(String key, Duration ttl, Future<dynamic> Function() fetch) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ck = '$_cachePrefix$key';
      dynamic stale;
      final raw = prefs.getString(ck);
      if (raw != null) {
        try {
          final m = jsonDecode(raw) as Map;
          stale = m['data'];
          final ts = DateTime.tryParse('${m['ts']}');
          if (ts != null && DateTime.now().difference(ts) < ttl && stale != null) return stale;
        } catch (_) {}
      }
      try {
        final data = await fetch();
        if (data != null) {
          try {
            await prefs.setString(ck,
                jsonEncode({'ts': DateTime.now().toIso8601String(), 'data': data}));
          } catch (_) {}
        }
        return data;
      } catch (e) {
        debugPrint('[HubExt] $key: $e');
        if (stale != null) return stale; // offline / API down → dernière donnée connue
        return null;
      }
    } catch (e) {
      debugPrint('[HubExt] cache $key: $e');
      return null;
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
    if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode} ${uri.host}');
    final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded}; // listes top-level (WorldBank, REST Countries, HN…)
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith(_cachePrefix))) {
      await prefs.remove(k);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// MODÈLES LÉGERS des nouvelles cartes (même fichier → aucun fichier à créer)
// ═══════════════════════════════════════════════════════════════════════════
class HubQuote {
  final String text, author, source;
  const HubQuote({required this.text, required this.author, required this.source});
}

class HubVerse {
  final String text, reference, source;
  const HubVerse({required this.text, required this.reference, required this.source});
}

class HubStory {
  final String title, extract, url;
  final String? imageUrl;
  const HubStory({required this.title, required this.extract, required this.url, this.imageUrl});
}

class HubCountryInfo {
  final String cca2, name, nameFr, flagUrl, region, capital;
  final int population;
  final List<String> languages, currencies;
  const HubCountryInfo({
    required this.cca2, required this.name, required this.nameFr, required this.flagUrl,
    required this.region, required this.capital, required this.population,
    required this.languages, required this.currencies,
  });
}

class HubCountryStat {
  final String label, value;
  final int year;
  const HubCountryStat({required this.label, required this.value, required this.year});
}

class HubWorldLeader {
  final String name, role, country;
  final String? flagUrl, imageUrl;
  const HubWorldLeader({required this.name, required this.role, required this.country,
      this.flagUrl, this.imageUrl});
}

class HubRemoteJob {
  final String title, company, location, url, source;
  final String? logoUrl, salary;
  const HubRemoteJob({required this.title, required this.company, required this.location,
      required this.url, required this.source, this.logoUrl, this.salary});
}

class HubQuiz {
  final String question, correctAnswer;
  final List<String> answers;
  const HubQuiz({required this.question, required this.correctAnswer, required this.answers});
}
