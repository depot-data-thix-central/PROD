// lib/services/hub_discovery_service.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DiscQuote {
  final String text, author;
  const DiscQuote(this.text, this.author);
}

class DiscVerse {
  final String text, ref;
  const DiscVerse(this.text, this.ref);
}

class DiscStory {
  final String title, extract, url;
  final String? image;
  const DiscStory(this.title, this.extract, this.url, [this.image]);
}

class DiscCountry {
  final String cca2, name, nameFr, flag, region, capital;
  final int population;
  final List<String> languages, currencies;
  const DiscCountry(this.cca2, this.name, this.nameFr, this.flag, this.region,
      this.capital, this.population, this.languages, this.currencies);
}

class DiscStat {
  final String label, value;
  final int year;
  const DiscStat(this.label, this.value, this.year);
}

class DiscAuthority {
  final String name, role, country;
  final String? flag, image;
  const DiscAuthority(this.name, this.role, this.country, this.flag, this.image);
}

class DiscJob {
  final String title, company, location, url, source;
  final String? logo;
  const DiscJob(this.title, this.company, this.location, this.url, this.source,
      [this.logo]);
}

class DiscQuiz {
  final String question, correct;
  final List<String> answers;
  const DiscQuiz(this.question, this.correct, this.answers);
}

class HubDiscoveryService {
  final http.Client _http;
  HubDiscoveryService({http.Client? client}) : _http = client ?? http.Client();
  static const _ua = 'THIX-ID/3.6 (+https://thix-central.github.io)';

  // ── Cache JSON brut + stale-while-revalidate ──
  Future<dynamic> _json(
    String key,
    Duration ttl,
    Uri uri, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('disc_$key');
    dynamic stale;
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        stale = j['data'];
        final ts = j['ts'];
        if (ts is int &&
            DateTime.now().millisecondsSinceEpoch - ts < ttl.inMilliseconds) {
          return stale;
        }
      } catch (_) {}
    }
    try {
      final res =
          await _http.get(uri, headers: {'User-Agent': _ua}).timeout(timeout);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode} ${uri.host}');
      }
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      await sp.setString(
        'disc_$key',
        jsonEncode({
          'ts': DateTime.now().millisecondsSinceEpoch,
          'data': data,
        }),
      );
      return data;
    } catch (e) {
      debugPrint('[Discovery] $key: $e');
      if (stale != null) return stale; // offline / erreur → ancienne donnée
      rethrow;
    }
  }

  int get _day =>
      DateTime.now().difference(DateTime(DateTime.now().year)).inDays;

  // 1) CITATION (FR Kaamelott + EN DummyJSON)
  Future<DiscQuote?> quote(int nth) async {
    try {
      final j = await _json('quote_$nth', const Duration(hours: 3),
          Uri.parse('https://kaamelott.chaudie.re/api/random'));
      final c = j is Map ? j['citation'] : null;
      if (c is Map && c['citation'] != null) {
        final infos = c['infos'];
        final personnage = infos is Map ? infos['personnage'] : null;
        return DiscQuote('${c['citation']}', '${personnage ?? 'Kaamelott'}');
      }
    } catch (_) {}
    try {
      final j = await _json('quote_en_$nth', const Duration(hours: 3),
          Uri.parse('https://dummyjson.com/quotes/random'));
      if (j is Map && j['quote'] != null) {
        return DiscQuote('${j['quote']}', '${j['author'] ?? ''}');
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // 2) VERSET DU JOUR (FR Louis Segond via helloao fra_lsg, fallback OurManna)
  static const _verses = [
    ['GEN', 1, 1], ['PSA', 23, 1], ['PSA', 91, 1], ['PRO', 3, 5], ['ISA', 40, 31],
    ['JER', 29, 11], ['MAT', 6, 33], ['MAT', 11, 28], ['JHN', 3, 16],
    ['JHN', 14, 27], ['ROM', 8, 28], ['PHP', 4, 13], ['PHP', 4, 6],
    ['GAL', 5, 22], ['EPH', 2, 8], ['HEB', 11, 1], ['JAS', 1, 5], ['1PE', 5, 7],
    ['1JN', 4, 19], ['REV', 21, 4], ['PSA', 121, 1], ['PSA', 46, 2],
    ['MAT', 5, 14], ['JHN', 8, 12], ['ROM', 12, 2], ['2TI', 1, 7], ['DEU', 31, 6],
    ['JOS', 1, 9], ['PSA', 37, 4], ['PRO', 16, 3], ['ECC', 3, 1], ['MIC', 6, 8],
    ['ZEP', 3, 17], ['MAT', 28, 20], ['MRK', 10, 27], ['LUK', 1, 37],
    ['JHN', 16, 33], ['ACT', 1, 8], ['ROM', 5, 8], ['2CO', 5, 7], ['GAL', 6, 9],
    ['EPH', 3, 20], ['COL', 3, 23], ['1TH', 5, 16], ['HEB', 13, 5],
    ['JAS', 1, 17], ['1JN', 1, 9], ['REV', 3, 20],
  ];

  Future<DiscVerse?> verse() async {
    final v = _verses[_day % _verses.length];
    try {
      final j = await _json(
        'verse_${v[0]}_${v[1]}_${v[2]}',
        const Duration(days: 30),
        Uri.parse(
            'https://bible.helloao.org/api/fra_lsg/${v[0]}/${v[1]}.json'),
      );
      final txt = _findVerse(j, v[2] as int);
      if (txt != null && txt.isNotEmpty) {
        return DiscVerse(txt, '${v[0]} ${v[1]}:${v[2]}');
      }
    } catch (_) {}
    try {
      final j = await _json(
        'verse_manna',
        const Duration(hours: 12),
        Uri.parse(
            'https://beta.ourmanna.com/api/v1/get/?format=json&order=daily'),
      );
      if (j is Map) {
        final verseObj = j['verse'];
        if (verseObj is Map) {
          final d = verseObj['details'];
          if (d is Map && d['text'] != null) {
            return DiscVerse('${d['text']}', '${d['reference'] ?? ''}');
          }
        }
      }
    } catch (_) {}
    return null;
  }

  String? _findVerse(dynamic n, int num) {
    if (n is Map) {
      if (n['type'] == 'verse' && n['number'] == num) {
        final c = n['content'];
        if (c is String) return c;
        if (c is List) {
          return c
              .map((e) => e is String
                  ? e
                  : (e is Map ? '${e['text'] ?? ''}' : ''))
              .join(' ');
        }
      }
      for (final x in n.values) {
        final r = _findVerse(x, num);
        if (r != null) return r;
      }
    } else if (n is List) {
      for (final x in n) {
        final r = _findVerse(x, num);
        if (r != null) return r;
      }
    }
    return null;
  }

  // 3) CONTE / DÉCOUVERTE (Wikipédia FR aléatoire)
  Future<DiscStory?> story(int nth) async {
    try {
      final j = await _json(
        'story_$nth',
        const Duration(hours: 6),
        Uri.parse(
            'https://fr.wikipedia.org/api/rest_v1/page/random/summary'),
      );
      if (j is! Map) return null;
      return DiscStory(
        '${j['title'] ?? ''}',
        '${j['extract'] ?? ''}',
        '${j['content_urls']?['desktop']?['page'] ?? ''}',
        j['thumbnail']?['source']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  // 4) DÉCOUVRIR UN PAYS (REST Countries v3.1 — `fields` obligatoire)
  Future<List<DiscCountry>> countries() async {
    try {
      final j = await _json(
        'countries',
        const Duration(days: 7),
        Uri.parse(
            'https://restcountries.com/v3.1/all?fields=name,cca2,flags,capital,population,region,languages,currencies,translations'),
      );
      if (j is! List) return [];
      return j.map<DiscCountry>((m) {
        final langs = (m['languages'] as Map?)
                ?.values
                .map((e) => '$e')
                .toList() ??
            <String>[];
        final curs = (m['currencies'] as Map?)
                ?.values
                .map((e) => '${(e as Map)['name'] ?? ''}')
                .toList() ??
            <String>[];

        // ⚠️ FIX : cast explicite (évite `Expected an identifier` sur analyzer 3.4)
        final capitalRaw = m['capital'];
        final capital = (capitalRaw is List && capitalRaw.isNotEmpty)
            ? '${capitalRaw.first}'
            : '—';

        final population = (m['population'] is num)
            ? (m['population'] as num).toInt()
            : 0;

        return DiscCountry(
          '${m['cca2'] ?? ''}',
          '${m['name']?['common'] ?? ''}',
          '${m['translations']?['fra']?['common'] ?? m['name']?['common'] ?? ''}',
          '${m['flags']?['png'] ?? ''}',
          '${m['region'] ?? ''}',
          capital,
          population,
          langs,
          curs,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  DiscCountry? pickCountry(List<DiscCountry> l, int nth) =>
      l.isEmpty ? null : l[(_day * 7 + nth * 13) % l.length];

  // 5) CULTURE (résumé Wikipédia du pays)
  Future<DiscStory?> culture(String nameFr) async {
    try {
      final j = await _json(
        'culture_$nameFr',
        const Duration(days: 2),
        Uri.parse(
            'https://fr.wikipedia.org/api/rest_v1/page/summary/${Uri.encodeComponent(nameFr)}'),
      );
      if (j is! Map) return null;
      return DiscStory(
        '${j['title'] ?? ''}',
        '${j['extract'] ?? ''}',
        '${j['content_urls']?['desktop']?['page'] ?? ''}',
        j['thumbnail']?['source']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  // 6) STATISTIQUES PAYS (Banque mondiale, mrnev=1 → corrige le 0.0 %)
  Future<List<DiscStat>> stats(String cca2) async {
    const ind = {
      'SP.POP.TOTL': 'Population',
      'NY.GDP.MKTP.CD': 'PIB',
      'NY.GDP.PCAP.CD': 'PIB/habitant',
      'FP.CPI.TOTL.ZG': 'Inflation',
      'NY.GDP.MKTP.KD.ZG': 'Croissance',
      'SL.UEM.TOTL.ZS': 'Chômage',
      'SP.DYN.LE00.IN': 'Espérance de vie',
    };
    final out = <DiscStat>[];
    await Future.wait(ind.entries.map((e) async {
      try {
        final j = await _json(
          'stat_${cca2}_${e.key}',
          const Duration(days: 7),
          Uri.parse(
              'https://api.worldbank.org/v2/country/$cca2/indicator/${e.key}?format=json&mrnev=1'),
        );
        if (j is! List || j.length < 2) return;
        final values = j[1];
        if (values is! List || values.isEmpty) return;
        final row = values.first;
        if (row is! Map) return;
        final value = row['value'];
        if (value is! num) return;
        out.add(DiscStat(
          e.value,
          _fmtStat(e.key, value.toDouble()),
          int.tryParse('${row['date']}') ?? 0,
        ));
      } catch (_) {}
    }));
    return out;
  }

  String _fmtStat(String k, double v) {
    if (k == 'NY.GDP.MKTP.CD') {
      return v >= 1e12
          ? '${(v / 1e12).toStringAsFixed(1)} Bn \$'
          : '${(v / 1e9).toStringAsFixed(1)} Md \$';
    }
    if (k == 'SP.POP.TOTL') {
      return v >= 1e6 ? '${(v / 1e6).toStringAsFixed(1)} M' : '${v.round()}';
    }
    if (k == 'NY.GDP.PCAP.CD') return '${v.round()} \$';
    if (k == 'SP.DYN.LE00.IN') return '${v.toStringAsFixed(1)} ans';
    return '${v.toStringAsFixed(1)} %';
  }

  // 7) HAUTES AUTORITÉS MONDE (Wikidata SPARQL, CORS OK, P6/P35 courants)
  Future<List<DiscAuthority>> authorities() async {
    const q = '''
SELECT ?countryLabel ?flag ?personLabel ?role ?image WHERE {
  VALUES ?country { wd:Q974 wd:Q971 wd:Q1009 wd:Q1008 wd:Q912 wd:Q1033 wd:Q1036 wd:Q1037
                    wd:Q924 wd:Q1028 wd:Q258 wd:Q115 wd:Q1000 wd:Q945 wd:Q916 wd:Q1044 }
  { ?country wdt:P6 ?person. BIND("Chef du gouvernement" AS ?role) }
  UNION { ?country wdt:P35 ?person. BIND("Chef de l'État" AS ?role) }
  OPTIONAL { ?person wdt:P18 ?image. } OPTIONAL { ?country wdt:P41 ?flag. }
  SERVICE wikibase:label { bd:serviceParam wikibase:language "fr,en". }
}''';
    try {
      final j = await _json(
        'authorities_world',
        const Duration(hours: 24),
        Uri.parse(
            'https://query.wikidata.org/sparql?format=json&query=${Uri.encodeQueryComponent(q)}'),
        timeout: const Duration(seconds: 12),
      );
      if (j is! Map) return [];
      final results = j['results'];
      if (results is! Map) return [];
      final bindings = results['bindings'];
      if (bindings is! List) return [];
      return bindings.map<DiscAuthority>((b) {
        final bb = b as Map;
        return DiscAuthority(
          '${bb['personLabel']?['value'] ?? ''}',
          '${bb['role']?['value'] ?? ''}',
          '${bb['countryLabel']?['value'] ?? ''}',
          bb['flag']?['value']?.toString(),
          bb['image']?['value']?.toString(),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // 8) OPPORTUNITÉS RÉELLES (Remotive + Jobicy + Arbeitnow)
  Future<List<DiscJob>> jobs() async {
    try {
      final j = await _json('jobs_remotive', const Duration(hours: 6),
          Uri.parse('https://remotive.com/api/remote-jobs?limit=12'));
      if (j is Map && j['jobs'] is List) {
        final l = (j['jobs'] as List).map<DiscJob>((m) => DiscJob(
              '${m['title'] ?? ''}',
              '${m['company_name'] ?? ''}',
              '${m['candidate_required_location'] ?? 'Remote'}',
              '${m['url'] ?? ''}',
              'Remotive',
              m['company_logo']?.toString(),
            )).toList();
        if (l.isNotEmpty) return l;
      }
    } catch (_) {}
    try {
      final j = await _json('jobs_jobicy', const Duration(hours: 6),
          Uri.parse('https://jobicy.com/api/v2/remote-jobs?count=10'));
      if (j is Map && j['jobs'] is List) {
        final l = (j['jobs'] as List).map<DiscJob>((m) => DiscJob(
              '${m['jobTitle'] ?? ''}',
              '${m['companyName'] ?? ''}',
              '${m['jobGeo'] ?? 'Remote'}',
              '${m['url'] ?? ''}',
              'Jobicy',
              m['companyLogo']?.toString(),
            )).toList();
        if (l.isNotEmpty) return l;
      }
    } catch (_) {}
    try {
      final j = await _json('jobs_arbeit', const Duration(hours: 6),
          Uri.parse('https://www.arbeitnow.com/api/job-board-api'));
      if (j is Map && j['data'] is List) {
        return (j['data'] as List).take(10).map<DiscJob>((m) => DiscJob(
              '${m['title'] ?? ''}',
              '${m['company_name'] ?? ''}',
              '${m['location'] ?? ''}',
              '${m['url'] ?? ''}',
              'Arbeitnow',
            )).toList();
      }
    } catch (_) {}
    return [];
  }

  // 9) MENU DU JOUR (TheMealDB randomselection → entrée/plat/dessert)
  Future<List<Map<String, String>>> menu() async {
    try {
      final j = await _json(
        'menu',
        const Duration(hours: 12),
        Uri.parse(
            'https://www.themealdb.com/api/json/v1/1/randomselection.php'),
      );
      if (j is! Map) return [];
      final meals = (j['meals'] as List?) ?? [];
      if (meals.isEmpty) return [];

      // ⚠️ FIX : `firstWhere` avec `orElse: () => null` ne compile pas
      // car `meals` est List<dynamic> non-nullable → on itère manuellement
      Map? pick(Set<String> cats) {
        for (final m in meals) {
          if (m is Map && cats.contains('${m['strCategory']}')) return m;
        }
        return null;
      }

      final candidates = <Map?>[
        pick({'Starter', 'Side'}),
        pick({
          'Beef', 'Chicken', 'Pork', 'Seafood', 'Lamb',
          'Pasta', 'Vegetarian', 'Vegan', 'Miscellaneous', 'Goat',
        }),
        pick({'Dessert'}),
      ];

      return candidates.whereType<Map>().map((m) => {
            'id': '${m['idMeal'] ?? ''}',
            'name': '${m['strMeal'] ?? ''}',
            'image': '${m['strMealThumb'] ?? ''}',
            'cat': '${m['strCategory'] ?? ''}',
          }).toList();
    } catch (_) {
      return [];
    }
  }

  // 10) QUALITÉ DE L'AIR (Open-Meteo, sans clé)
  Future<Map<String, dynamic>?> air(double lat, double lon) async {
    try {
      final j = await _json(
        'air_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}',
        const Duration(hours: 1),
        Uri.parse(
            'https://air-quality-api.open-meteo.com/v1/air-quality?latitude=$lat&longitude=$lon&current=european_aqi,pm2_5,pm10'),
      );
      if (j is Map && j['current'] is Map) {
        return Map<String, dynamic>.from(j['current'] as Map);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // 11) JOURS FÉRIÉS (Nager.Date, sans clé)
  Future<List<Map<String, dynamic>>> holidays(String cca2) async {
    try {
      final j = await _json(
        'holidays_$cca2',
        const Duration(hours: 24),
        Uri.parse('https://date.nager.at/api/v3/NextPublicHolidays/$cca2'),
      );
      if (j is! List) return [];
      return j
          .take(3)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // 12) QUIZ (OpenTDB, sans clé)
  Future<DiscQuiz?> quiz(int nth) async {
    try {
      final j = await _json(
        'quiz_$nth',
        const Duration(minutes: 30),
        Uri.parse(
            'https://opentdb.com/api.php?amount=1&type=multiple&encode=url3986'),
      );
      if (j is! Map) return null;
      final results = j['results'];
      if (results is! List || results.isEmpty) return null;

      final r = results.first as Map;
      String d(String s) => Uri.decodeComponent(s);

      final correct = d('${r['correct_answer'] ?? ''}');
      final incorrect = ((r['incorrect_answers'] as List?) ?? [])
          .map((e) => d('$e'))
          .toList();
      final answers = <String>[correct, ...incorrect]
        ..shuffle(Random(_day + nth));

      return DiscQuiz(d('${r['question'] ?? ''}'), correct, answers);
    } catch (_) {
      return null;
    }
  }

  // 13) BLAGUE (JokeAPI FR, sans clé)
  Future<String?> joke(int nth) async {
    try {
      final j = await _json(
        'joke_$nth',
        const Duration(hours: 2),
        Uri.parse(
            'https://v2.jokeapi.dev/joke/Any?lang=fr&type=single&blacklistFlags=nsfw,religious,political,racist,sexist,explicit'),
      );
      if (j is! Map) return null;
      if (j['error'] == true) return null;
      if (j['type'] == 'single') return '${j['joke'] ?? ''}';
      return '${j['setup'] ?? ''}\n${j['delivery'] ?? ''}';
    } catch (_) {
      return null;
    }
  }

  // 14) ISS EN DIRECT (wheretheiss.at, sans clé)
  Future<Map<String, dynamic>?> iss() async {
    try {
      final j = await _json(
        'iss',
        const Duration(minutes: 5),
        Uri.parse('https://api.wheretheiss.at/v1/satellites/25544'),
      );
      if (j is Map) return Map<String, dynamic>.from(j);
      return null;
    } catch (_) {
      return null;
    }
  }

  // 15) CRYPTO (CoinGecko, sans clé)
  Future<Map<String, dynamic>?> crypto() async {
    try {
      final j = await _json(
        'crypto',
        const Duration(minutes: 15),
        Uri.parse(
            'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana&vs_currencies=usd&include_24hr_change=true'),
      );
      if (j is Map) return Map<String, dynamic>.from(j);
      return null;
    } catch (_) {
      return null;
    }
  }

  // 16) TECH NEWS (Hacker News, sans clé)
  Future<List<Map<String, dynamic>>> tech() async {
    try {
      final ids = await _json(
        'hn_ids',
        const Duration(hours: 1),
        Uri.parse('https://hacker-news.firebaseio.com/v0/topstories.json'),
      );
      if (ids is! List) return [];
      final top = ids.take(5).toList();

      // ⚠️ FIX : typage explicite du Future.wait pour éviter dynamic
      final items = await Future.wait<Map?>(top.map((id) async {
        try {
          final m = await _json(
            'hn_$id',
            const Duration(hours: 6),
            Uri.parse('https://hacker-news.firebaseio.com/v0/item/$id.json'),
          );
          if (m is Map) return Map<String, dynamic>.from(m);
          return null;
        } catch (_) {
          return null;
        }
      }));

      return items.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } catch (_) {
      return [];
    }
  }
}
