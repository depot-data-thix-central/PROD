import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thix_id/services/hub_discovery_service.dart';
import 'package:thix_id/features/network/presentation/providers/mix_engine.dart';
import '../../providers/hub_providers.dart'; // hubUserLocationProvider existant

final discoveryServiceProvider = Provider((ref) => HubDiscoveryService());
final _svc = discoveryServiceProvider;

final mixQuoteProvider = FutureProvider.autoDispose.family<DiscQuote?, int>((ref, n) => ref.read(_svc).quote(n));
final mixVerseProvider = FutureProvider.autoDispose<DiscVerse?>((ref) => ref.read(_svc).verse());
final mixStoryProvider = FutureProvider.autoDispose.family<DiscStory?, int>((ref, n) => ref.read(_svc).story(n));
final mixCountriesProvider = FutureProvider.autoDispose<List<DiscCountry>>((ref) => ref.read(_svc).countries());
final mixCountryPickProvider = FutureProvider.autoDispose.family<DiscCountry?, int>((ref, n) async =>
    ref.read(_svc).pickCountry(await ref.watch(mixCountriesProvider.future), n));
final mixCultureProvider = FutureProvider.autoDispose.family<DiscStory?, String>((ref, name) => ref.read(_svc).culture(name));
final mixStatsProvider = FutureProvider.autoDispose.family<List<DiscStat>, String>((ref, cc) => ref.read(_svc).stats(cc));
final mixAuthoritiesWorldProvider = FutureProvider.autoDispose<List<DiscAuthority>>((ref) => ref.read(_svc).authorities());
final mixJobsProvider = FutureProvider.autoDispose<List<DiscJob>>((ref) => ref.read(_svc).jobs());
final mixMenuProvider = FutureProvider.autoDispose<List<Map<String, String>>>((ref) => ref.read(_svc).menu());
final mixAirProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final loc = await ref.watch(hubUserLocationProvider.future);
  return ref.read(_svc).air(loc.lat, loc.lng);
});
final mixHolidaysProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, cc) => ref.read(_svc).holidays(cc));
final mixQuizProvider = FutureProvider.autoDispose.family<DiscQuiz?, int>((ref, n) => ref.read(_svc).quiz(n));
final mixJokeProvider = FutureProvider.autoDispose.family<String?, int>((ref, n) => ref.read(_svc).joke(n));
final mixIssProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) => ref.read(_svc).iss());
final mixCryptoProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) => ref.read(_svc).crypto());
final mixTechProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) => ref.read(_svc).tech());

// ── Coquille commune : header (icône + titre + source + fermer), tailles ──
class MixApiShell extends StatelessWidget {
  final IconData icon; final Color color; final String title, source;
  final Widget child; final MixSize size; final VoidCallback? onClose, onTap;
  const MixApiShell({super.key, required this.icon, required this.color,
    required this.title, required this.source, required this.child,
    this.size = MixSize.normal, this.onClose, this.onTap});
  @override
  Widget build(BuildContext context) {
    final big = size == MixSize.large, small = size == MixSize.compact;
    final pad = small ? 10.0 : (big ? 16.0 : 12.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: GestureDetector(onTap: onTap, child: Container(
        width: double.infinity, padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(.18))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(icon, color: color, size: small ? 16 : 20), const SizedBox(width: 8),
            Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: small ? 13 : 15))),
            Text(source, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            if (onClose != null) IconButton(icon: const Icon(Icons.close, size: 16), onPressed: onClose, visualDensity: VisualDensity.compact),
          ]),
          SizedBox(height: small ? 6 : 10), child,
        ]),
      )),
    );
  }
}

Widget _loading() => const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator(minHeight: 2));

// 1) CITATION
class MixQuoteCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixQuoteCard({super.key, this.size = MixSize.normal, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixQuoteProvider(nth));
    return MixApiShell(icon: Icons.format_quote_rounded, color: Colors.deepPurple, title: 'Citation', source: 'Kaamelott', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (q) => q == null ? const SizedBox.shrink() :
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('« ${q.text} »', style: TextStyle(fontSize: size == MixSize.large ? 18 : 14, fontStyle: FontStyle.italic)),
          const SizedBox(height: 6), Text('— ${q.author}', style: const TextStyle(fontWeight: FontWeight.w600)),
        ])));
  }
}

// 2) VERSET DU JOUR
class MixVerseCard extends ConsumerWidget {
  final MixSize size; const MixVerseCard({super.key, this.size = MixSize.normal});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixVerseProvider);
    return MixApiShell(icon: Icons.menu_book_rounded, color: Colors.indigo, title: 'Verset du jour', source: 'Louis Segond', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (v) => v == null ? const SizedBox.shrink() :
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v.text, style: TextStyle(fontSize: size == MixSize.large ? 17 : 14)),
          const SizedBox(height: 6), Text(v.ref, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.indigo)),
        ])));
  }
}

// 3) CONTE / DÉCOUVERTE (grand format avec image)
class MixStoryCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixStoryCard({super.key, this.size = MixSize.large, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixStoryProvider(nth));
    return a.when(loading: () => MixApiShell(icon: Icons.auto_stories_rounded, color: Colors.teal, title: 'Conte & découverte', source: 'Wikipédia', size: size, child: _loading()),
      error: (e, _) => const SizedBox.shrink(), data: (s) => s == null ? const SizedBox.shrink() :
      MixApiShell(icon: Icons.auto_stories_rounded, color: Colors.teal, title: 'Conte & découverte', source: 'Wikipédia FR', size: size,
        onTap: () => launchUrl(Uri.parse(s.url)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (size == MixSize.large && s.image != null) ClipRRect(borderRadius: BorderRadius.circular(12),
            child: Image.network(s.image!, height: 150, width: double.infinity, fit: BoxFit.cover)),
          const SizedBox(height: 8), Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4), Text(s.extract, maxLines: size == MixSize.compact ? 2 : 5, overflow: TextOverflow.ellipsis),
        ])));
  }
}

// 4) DÉCOUVRIR UN PAYS
class MixDiscoverCountryCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixDiscoverCountryCard({super.key, this.size = MixSize.large, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixCountryPickProvider(nth));
    return MixApiShell(icon: Icons.public_rounded, color: Colors.blue, title: 'Découvrir un pays', source: 'REST Countries', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (p) => p == null ? const SizedBox.shrink() :
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(p.flag, width: 72, height: 48, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nameFr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('${p.capital} · ${p.region}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 4),
            Text('👥 ${(p.population / 1e6).toStringAsFixed(1)} M  ·  🗣 ${p.languages.take(2).join(', ')}', style: const TextStyle(fontSize: 12)),
            if (size != MixSize.compact) Text('💰 ${p.currencies.take(2).join(', ')}', style: const TextStyle(fontSize: 12)),
          ])),
        ])));
  }
}

// 5) CULTURE
class MixCultureCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixCultureCard({super.key, this.size = MixSize.normal, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final country = ref.watch(mixCountryPickProvider(nth)).valueOrNull;
    if (country == null) return const SizedBox.shrink();
    final a = ref.watch(mixCultureProvider(country.nameFr));
    return MixApiShell(icon: Icons.theater_comedy_rounded, color: Colors.orange, title: 'Culture · ${country.nameFr}', source: 'Wikipédia', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (s) => s == null ? const SizedBox.shrink() :
        Text(s.extract, maxLines: size == MixSize.large ? 8 : 4, overflow: TextOverflow.ellipsis)));
  }
}

// 6) STATISTIQUES PAYS
class MixCountryStatsCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixCountryStatsCard({super.key, this.size = MixSize.normal, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final country = ref.watch(mixCountryPickProvider(nth)).valueOrNull;
    if (country == null) return const SizedBox.shrink();
    final a = ref.watch(mixStatsProvider(country.cca2));
    return MixApiShell(icon: Icons.query_stats_rounded, color: Colors.green, title: 'Stats · ${country.nameFr}', source: 'Banque mondiale', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) =>
        Wrap(spacing: 8, runSpacing: 8, children: l.map((s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: Colors.green.withOpacity(.08), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(s.label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            Text(s.value, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${s.year}', style: TextStyle(fontSize: 9, color: Colors.grey.shade500)),
          ]))).toList())));
  }
}

// 7) HAUTES AUTORITÉS MONDE (avec nom du pays + drapeau)
class MixWorldAuthoritiesBand extends ConsumerWidget {
  final MixSize size; const MixWorldAuthoritiesBand({super.key, this.size = MixSize.normal});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixAuthoritiesWorldProvider);
    return MixApiShell(icon: Icons.account_balance_rounded, color: Colors.blueGrey, title: 'Hautes autorités · Monde', source: 'Wikidata', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) => l.isEmpty ? const SizedBox.shrink() :
        SizedBox(height: 130, child: ListView.separated(scrollDirection: Axis.horizontal,
          itemCount: l.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) { final p = l[i]; return SizedBox(width: 110, child: Column(children: [
            CircleAvatar(radius: 26, backgroundImage: p.image != null ? NetworkImage('${p.image}?width=120') : null,
              child: p.image == null ? const Icon(Icons.person) : null),
            const SizedBox(height: 4), Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            Text(p.role, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (p.flag != null) Image.network(p.flag!, width: 16, height: 11), const SizedBox(width: 4),
              Flexible(child: Text(p.country, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))),
            ]),
          ])); }))));
  }
}

// 8) OPPORTUNITÉS RÉELLES
class MixJobsCard extends ConsumerWidget {
  final MixSize size; const MixJobsCard({super.key, this.size = MixSize.normal});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixJobsProvider);
    return MixApiShell(icon: Icons.work_rounded, color: Colors.deepOrange, title: 'Opportunités · Remote', source: 'Remotive', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) => l.isEmpty ? const SizedBox.shrink() :
        Column(children: l.take(size == MixSize.large ? 5 : 3).map((j) => ListTile(dense: true, contentPadding: EdgeInsets.zero,
          leading: j.logo != null ? CircleAvatar(backgroundImage: NetworkImage(j.logo!)) : const CircleAvatar(child: Icon(Icons.work_outline)),
          title: Text(j.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Text('${j.company} · ${j.location}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          onTap: () => launchUrl(Uri.parse(j.url)))).toList())));
  }
}

// 9) MENU DU JOUR
class MixMenuCard extends ConsumerWidget {
  final MixSize size; const MixMenuCard({super.key, this.size = MixSize.normal});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixMenuProvider);
    return MixApiShell(icon: Icons.restaurant_menu_rounded, color: Colors.redAccent, title: 'Menu du jour', source: 'TheMealDB', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) => l.isEmpty ? const SizedBox.shrink() :
        Row(children: l.map((m) => Expanded(child: GestureDetector(
          onTap: () => launchUrl(Uri.parse('https://www.themealdb.com/meal/${m['id']}')),
          child: Column(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(m['image']!, height: 70, width: double.infinity, fit: BoxFit.cover)),
            const SizedBox(height: 4), Text(m['name']!, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ])))).toList())));
  }
}

// 10) QUALITÉ DE L'AIR
class MixAirCard extends ConsumerWidget {
  final MixSize size; const MixAirCard({super.key, this.size = MixSize.compact});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixAirProvider);
    return MixApiShell(icon: Icons.air_rounded, color: Colors.cyan, title: "Qualité de l'air", source: 'Open-Meteo', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (m) {
        if (m == null) return const SizedBox.shrink();
        final aqi = (m['european_aqi'] ?? 0) as num;
        final label = aqi <= 20 ? 'Bon' : aqi <= 40 ? 'Moyen' : aqi <= 60 ? 'Dégradé' : 'Mauvais';
        return Text('AQI ${aqi.round()} · $label  ·  PM2.5 ${m['pm2_5']} µg/m³', style: const TextStyle(fontWeight: FontWeight.w600));
      }));
  }
}

// 11) JOURS FÉRIÉS
class MixHolidaysCard extends ConsumerWidget {
  final MixSize size; final String cca2; const MixHolidaysCard({super.key, this.size = MixSize.compact, this.cca2 = 'CD'});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixHolidaysProvider(cca2));
    return MixApiShell(icon: Icons.celebration_rounded, color: Colors.pink, title: 'Prochains jours fériés', source: 'Nager.Date', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: l.map((h) =>
          Text('📅 ${h['date']} · ${h['localName'] ?? h['name']}', style: const TextStyle(fontSize: 13))).toList())));
  }
}

// 12) QUIZ INTERACTIF
class MixQuizCard extends ConsumerStatefulWidget {
  final MixSize size; final int nth; const MixQuizCard({super.key, this.size = MixSize.normal, this.nth = 0});
  @override ConsumerState<MixQuizCard> createState() => _MixQuizCardState();
}
class _MixQuizCardState extends ConsumerState<MixQuizCard> {
  String? _picked;
  @override Widget build(BuildContext c) {
    final a = ref.watch(mixQuizProvider(widget.nth));
    return MixApiShell(icon: Icons.quiz_rounded, color: Colors.amber, title: 'Quiz du jour', source: 'OpenTDB', size: widget.size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (q) => q == null ? const SizedBox.shrink() :
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(q.question, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...q.answers.map((ans) { final ok = ans == q.correct; final sel = _picked == ans;
            return Padding(padding: const EdgeInsets.only(bottom: 6), child: GestureDetector(
              onTap: () => setState(() => _picked = ans),
              child: Container(width: double.infinity, padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                  color: _picked == null ? Colors.grey.withOpacity(.08) : (ok ? Colors.green.withOpacity(.2) : (sel ? Colors.red.withOpacity(.2) : Colors.grey.withOpacity(.05))),
                  border: Border.all(color: _picked != null && ok ? Colors.green : Colors.transparent)),
                child: Text(ans, style: const TextStyle(fontSize: 13))))); }),
        ])));
  }
}

// 13) BLAGUE
class MixJokeCard extends ConsumerWidget {
  final MixSize size; final int nth; const MixJokeCard({super.key, this.size = MixSize.compact, this.nth = 0});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixJokeProvider(nth));
    return MixApiShell(icon: Icons.sentiment_very_satisfied_rounded, color: Colors.yellow, title: 'Blague', source: 'JokeAPI', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (j) => j == null ? const SizedBox.shrink() : Text(j)));
  }
}

// 14) ISS EN DIRECT
class MixIssCard extends ConsumerWidget {
  final MixSize size; const MixIssCard({super.key, this.size = MixSize.compact});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixIssProvider);
    return MixApiShell(icon: Icons.rocket_launch_rounded, color: Colors.black87, title: 'ISS en direct', source: 'wheretheiss.at', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (m) => m == null ? const SizedBox.shrink() :
        Text('🛰 Lat ${m['latitude'].toStringAsFixed(2)}, Lon ${m['longitude'].toStringAsFixed(2)} · ${m['velocity'].round()} km/h · alt ${m['altitude'].round()} km',
          style: const TextStyle(fontSize: 13))));
  }
}

// 15) CRYPTO
class MixCryptoCard extends ConsumerWidget {
  final MixSize size; const MixCryptoCard({super.key, this.size = MixSize.compact});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixCryptoProvider);
    return MixApiShell(icon: Icons.currency_bitcoin_rounded, color: Colors.amber, title: 'Crypto', source: 'CoinGecko', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (m) {
        if (m == null) return const SizedBox.shrink();
        String row(String id, String sym) { final d = m[id]; if (d == null) return '';
          final ch = (d['usd_24h_change'] ?? 0) as num;
          return '$sym ${d['usd']} \$  (${ch >= 0 ? '+' : ''}${ch.toStringAsFixed(1)} %)'; }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(row('bitcoin', 'BTC'), style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(row('ethereum', 'ETH')), Text(row('solana', 'SOL')),
        ]);
      }));
  }
}

// 16) TECH NEWS
class MixTechCard extends ConsumerWidget {
  final MixSize size; const MixTechCard({super.key, this.size = MixSize.normal});
  @override Widget build(BuildContext c, WidgetRef ref) {
    final a = ref.watch(mixTechProvider);
    return MixApiShell(icon: Icons.memory_rounded, color: Colors.deepPurple, title: 'Tech · Hacker News', source: 'HN', size: size,
      child: a.when(loading: _loading, error: (e, _) => const SizedBox.shrink(), data: (l) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: l.take(4).map((m) => GestureDetector(
          onTap: () => m['url'] != null ? launchUrl(Uri.parse('${m['url']}')) : null,
          child: Padding(padding: const EdgeInsets.only(bottom: 6),
            child: Text('• ${m['title']}  (${m['score']} pts)', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))))).toList())));
  }
}

// 17) SOS PARTOUT (compact, rouge, action directe)
class MixSosEverywhereCard extends StatelessWidget {
  final MixSize size; const MixSosEverywhereCard({super.key, this.size = MixSize.compact});
  @override Widget build(BuildContext c) => MixApiShell(icon: Icons.sos_rounded, color: Colors.red, title: 'THIX SOS · Urgence', source: 'THIX', size: size,
    onTap: () => Navigator.of(c).pushNamed('/thix-sos'),
    child: Row(children: [
      const Expanded(child: Text('En danger ? Lance une alerte à tes proches.', style: TextStyle(fontSize: 13))),
      ElevatedButton(onPressed: () => Navigator.of(c).pushNamed('/thix-sos'),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text('LANCER')),
    ]));
}
