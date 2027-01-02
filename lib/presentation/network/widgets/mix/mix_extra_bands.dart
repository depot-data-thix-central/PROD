// lib/presentation/network/widgets/mix/mix_extra_bands.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thix_id/models/hub_external_data.dart';
import '../../providers/hub_providers.dart';
import '../../ent_kit.dart';
import 'mix_bands.dart';

class _Ui {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color card(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF1F1F3);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF5F5F66);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF38383A) : const Color(0xFFDADADF);
  static const Color live = Color(0xFFE5484D);
  static const Color orange = Color(0xFFE65100);
  static const Color violet = Color(0xFF7C3AED);
  static const Color blue = Color(0xFF2563EB);
  static const Color green = Color(0xFF16A34A);
}

BoxDecoration _deco(BuildContext c) => BoxDecoration(
      color: _Ui.card(c),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _Ui.line(c)),
    );

Future<void> _openUrl(String? url) async {
  if (url == null || url.isEmpty) return;
  final uri = Uri.tryParse(url);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _WithDismiss extends StatelessWidget {
  final Widget child;
  final VoidCallback? onHide;
  const _WithDismiss({required this.child, this.onHide});
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      child,
      if (onHide != null)
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: onHide,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(color: _Ui.bg(context), shape: BoxShape.circle, border: Border.all(color: _Ui.line(context))),
              child: Icon(Icons.close_rounded, size: 13, color: _Ui.grey(context)),
            ),
          ),
        ),
    ]);
  }
}

Widget _box(BuildContext c, {required IconData icon, required Color color, required String title, required Widget child, VoidCallback? onHide}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: _WithDismiss(
      onHide: onHide,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: _deco(c),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 7),
            Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _Ui.text(c)))),
            const SizedBox(width: 24),
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      ),
    ),
  );
}

Widget _stat(BuildContext c, String label, String value) {
  return Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(color: _Ui.bg(c), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _Ui.grey(c))),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _Ui.text(c)))),
      ]),
    ),
  );
}

Widget _action(BuildContext c, String label, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(color: _Ui.text(c), borderRadius: BorderRadius.circular(Ent.rPill)),
      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _Ui.bg(c))),
    ),
  );
}

Widget _note(BuildContext c, String text) => Text(text, style: TextStyle(fontSize: 12, height: 1.4, color: _Ui.grey(c)));

String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

// ═══════════ OPPORTUNITÉS ═══════════
class MixOpportunitiesLinkCard extends StatelessWidget {
  final VoidCallback? onHide;
  const MixOpportunitiesLinkCard({super.key, this.onHide});
  @override
  Widget build(BuildContext context) => _box(
        context,
        icon: Icons.trending_up_rounded,
        color: _Ui.orange,
        title: 'Opportunités',
        onHide: onHide,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _note(context, 'Emplois, appels d’offres et subventions.'),
          const SizedBox(height: 10),
          _action(context, 'Voir les opportunités', () => context.push('/opportunities')),
        ]),
      );
}

class MixOpportunitiesCard extends StatelessWidget {
  final VoidCallback? onDismiss;
  const MixOpportunitiesCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context) => MixOpportunitiesLinkCard(onHide: onDismiss);
}

Widget _oppCard(BuildContext c, HubOpportunity opp, {double? width}) {
  return GestureDetector(
    onTap: () => _openUrl(opp.url),
    child: Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: _deco(c),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(opp.typeIcon, size: 14, color: opp.typeColor),
          const SizedBox(width: 5),
          Expanded(child: Text(opp.typeLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: opp.typeColor))),
        ]),
        const SizedBox(height: 6),
        Text(opp.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w800, color: _Ui.text(c))),
        const SizedBox(height: 4),
        Text(opp.organization, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: _Ui.grey(c))),
        const SizedBox(height: 4),
        Text(
          opp.amountLabel == null ? opp.deadlineLabel : '${opp.amountLabel} · ${opp.deadlineLabel}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: opp.isUrgent ? _Ui.live : _Ui.grey(c)),
        ),
      ]),
    ),
  );
}

class MixOpportunitiesHeroBand extends ConsumerWidget {
  const MixOpportunitiesHeroBand({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(hubOpportunitiesProvider).valueOrNull ?? const [];
    if (data.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: _oppCard(context, data.first));
  }
}

class MixOpportunitiesStripBand extends ConsumerWidget {
  final int limit;
  const MixOpportunitiesStripBand({super.key, this.limit = 5});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = (ref.watch(hubOpportunitiesProvider).valueOrNull ?? const []).take(limit).toList();
    if (data.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        child: MixBandHeader(title: 'Opportunités récentes', icon: Icons.trending_up_rounded, color: _Ui.text(context), onSeeAll: () => context.push('/opportunities'), seeAllLabel: 'Toutes'),
      ),
      SizedBox(
        height: 140,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: data.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) => _oppCard(c, data[i], width: 260),
        ),
      ),
    ]);
  }
}

class MixOpportunitiesGridBand extends ConsumerWidget {
  const MixOpportunitiesGridBand({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = (ref.watch(hubOpportunitiesProvider).valueOrNull ?? const []).take(4).toList();
    if (data.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(children: [
        for (final opp in data) Padding(padding: const EdgeInsets.only(bottom: 8), child: SizedBox(width: double.infinity, child: _oppCard(context, opp))),
      ]),
    );
  }
}

// ═══════════ MATCHS ═══════════
class MixMatchesStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixMatchesStrip({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubMatchesProvider);
    final matches = async.valueOrNull ?? const <HubMatch>[];
    return _box(
      context,
      icon: Icons.sports_soccer_rounded,
      color: _Ui.green,
      title: 'Matchs du jour',
      onHide: onDismiss,
      child: async.isLoading
          ? _note(context, 'Chargement des matchs…')
          : matches.isEmpty
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _note(context, 'Aucun match reçu pour aujourd’hui.'),
                  const SizedBox(height: 10),
                  _action(context, 'Réessayer', () => ref.invalidate(hubMatchesProvider)),
                ])
              : SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: matches.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (c, i) {
                      final m = matches[i];
                      final k = m.kickoff;
                      // TheSportsDB donne l'heure en UTC sans l'indiquer ; ESPN est déjà converti.
                      final local = m.id.isEmpty || k.isUtc ? k.toLocal() : k;
                      final score = m.homeScore == null ? _hm(local) : '${m.homeScore} - ${m.awayScore ?? '0'}';
                      return Container(
                        width: 180,
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(color: _Ui.bg(c), borderRadius: BorderRadius.circular(14)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(m.league, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _Ui.grey(c))),
                          const SizedBox(height: 5),
                          _team(c, m.homeTeam, m.homeLogo),
                          const SizedBox(height: 3),
                          Text(m.isLive ? 'EN DIRECT  $score' : score, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: m.isLive ? _Ui.live : _Ui.text(c))),
                          const SizedBox(height: 3),
                          _team(c, m.awayTeam, m.awayLogo),
                        ]),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _team(BuildContext c, String name, String? logo) => Row(children: [
        SizedBox(
          width: 20,
          height: 20,
          child: logo != null && logo.isNotEmpty
              ? ClipOval(child: CachedNetworkImage(imageUrl: logo, fit: BoxFit.cover, errorWidget: (_, __, ___) => Icon(Icons.sports_soccer_rounded, size: 14, color: _Ui.grey(c))))
              : Icon(Icons.sports_soccer_rounded, size: 14, color: _Ui.grey(c)),
        ),
        const SizedBox(width: 6),
        Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _Ui.text(c)))),
      ]);
}

// ═══════════ DEVISES ═══════════
const Map<String, String> _kCurrencies = {
  'CDF': 'Franc congolais',
  'USD': 'Dollar américain',
  'EUR': 'Euro',
  'TZS': 'Shilling tanzanien',
  'KES': 'Shilling kényan',
  'UGX': 'Shilling ougandais',
  'RWF': 'Franc rwandais',
  'BIF': 'Franc burundais',
  'XOF': 'Franc CFA (Ouest)',
  'XAF': 'Franc CFA (Centre)',
  'ZMW': 'Kwacha zambien',
  'AOA': 'Kwanza angolais',
  'ZAR': 'Rand sud-africain',
  'NGN': 'Naira nigérian',
  'CNY': 'Yuan chinois',
  'AED': 'Dirham émirati',
  'GBP': 'Livre sterling',
};

class _CurrencyPref extends StateNotifier<String> {
  static const _key = 'thix_my_currency';
  _CurrencyPref() : super('CDF') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (mounted && saved != null && _kCurrencies.containsKey(saved)) state = saved;
  }

  Future<void> select(String code) async {
    state = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
  }
}

final _myCurrencyProvider = StateNotifierProvider<_CurrencyPref, String>((ref) => _CurrencyPref());

final _ratesProvider = FutureProvider.autoDispose.family<Map<String, double>, String>((ref, base) async {
  final code = base.toLowerCase();
  final resp = await http
      .get(Uri.parse('https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/$code.json'))
      .timeout(const Duration(seconds: 8));
  if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
  final rates = (jsonDecode(resp.body) as Map)[code] as Map;
  return {for (final e in rates.entries) if (e.value is num) '${e.key}'.toUpperCase(): (e.value as num).toDouble()};
});

class MixCurrencyCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixCurrencyCard({super.key, this.onDismiss});

  String _format(double v) => v.toStringAsFixed(v >= 100 ? 0 : (v >= 1 ? 2 : 5));

  void _pick(BuildContext context, WidgetRef ref, String current) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _Ui.bg(context),
      builder: (ctx) => SafeArea(
        child: ListView(children: [
          for (final e in _kCurrencies.entries)
            ListTile(
              dense: true,
              title: Text('${e.key} · ${e.value}', style: TextStyle(fontWeight: FontWeight.w700, color: _Ui.text(ctx))),
              trailing: e.key == current ? Icon(Icons.check_rounded, color: _Ui.text(ctx)) : null,
              onTap: () {
                ref.read(_myCurrencyProvider.notifier).select(e.key);
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(_myCurrencyProvider);
    final async = ref.watch(_ratesProvider(mine));
    final foreign = ['USD', 'EUR', 'CDF', 'TZS'].where((c) => c != mine).take(3).toList();
    return _box(
      context,
      icon: Icons.currency_exchange_rounded,
      color: _Ui.blue,
      title: 'Taux du jour en $mine',
      onHide: onDismiss,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        async.when(
          loading: () => _note(context, 'Chargement des taux…'),
          error: (_, __) => Row(children: [
            Expanded(child: _note(context, 'Taux indisponibles.')),
            _action(context, 'Réessayer', () => ref.invalidate(_ratesProvider(mine))),
          ]),
          data: (rates) => Row(children: [
            for (final f in foreign) _stat(context, '1 $f', (rates[f] ?? 0) > 0 ? _format(1 / rates[f]!) : '—'),
          ]),
        ),
        const SizedBox(height: 10),
        _action(context, 'Changer ma devise', () => _pick(context, ref, mine)),
      ]),
    );
  }
}

// ═══════════ PRIÈRES · SOLEIL · ÉCONOMIE · SANTÉ · SOS ═══════════
final _prayersProvider = FutureProvider.autoDispose<HubPrayerTimes?>((ref) async {
  final loc = await ref.watch(hubUserLocationProvider.future);
  return ref.watch(hubExternalApisServiceProvider).fetchPrayers(lat: loc.lat, lng: loc.lng);
});

final _sunProvider = FutureProvider.autoDispose<HubSunriseSunset?>((ref) async {
  final loc = await ref.watch(hubUserLocationProvider.future);
  return ref.watch(hubExternalApisServiceProvider).fetchSunrise(lat: loc.lat, lng: loc.lng);
});

class MixPrayerCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixPrayerCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(_prayersProvider).valueOrNull;
    if (p == null) return const SizedBox.shrink();
    final city = ref.watch(hubUserLocationProvider).valueOrNull?.city ?? '';
    return _box(
      context,
      icon: Icons.mosque_rounded,
      color: _Ui.violet,
      title: 'Heures de prière · $city',
      onHide: onDismiss,
      child: Row(children: [
        _stat(context, 'Fajr', _hm(p.fajr)),
        _stat(context, 'Dhuhr', _hm(p.dhuhr)),
        _stat(context, 'Asr', _hm(p.asr)),
        _stat(context, 'Maghrib', _hm(p.maghrib)),
        _stat(context, 'Isha', _hm(p.isha)),
      ]),
    );
  }
}

class MixSunCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixSunCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(_sunProvider).valueOrNull;
    if (s == null) return const SizedBox.shrink();
    return _box(
      context,
      icon: Icons.wb_twilight_rounded,
      color: _Ui.orange,
      title: 'Soleil aujourd’hui',
      onHide: onDismiss,
      child: Row(children: [
        _stat(context, 'Lever', _hm(s.sunrise)),
        _stat(context, 'Coucher', _hm(s.sunset)),
        _stat(context, 'Durée', '${s.dayLength.inHours} h ${s.dayLength.inMinutes % 60}'),
      ]),
    );
  }
}

class MixEconomyCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEconomyCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(hubEconomyProvider('CD')).valueOrNull ?? const <HubEconomyIndicator>[];
    if (data.isEmpty) return const SizedBox.shrink();
    const labels = {'gdp': 'PIB', 'inflation': 'Inflation', 'growth': 'Croissance'};
    return _box(
      context,
      icon: Icons.insights_rounded,
      color: _Ui.blue,
      title: 'Économie · RDC (Banque mondiale)',
      onHide: onDismiss,
      child: Row(children: [
        for (final e in data)
          _stat(
            context,
            '${labels[e.indicator] ?? e.indicator} ${e.year}',
            e.indicator == 'gdp' ? '${(e.value / 1e9).toStringAsFixed(1)} Md \$' : '${e.value.toStringAsFixed(1)} %',
          ),
      ]),
    );
  }
}

class MixHealthCard extends StatelessWidget {
  final VoidCallback? onDismiss;
  const MixHealthCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context) => _box(
        context,
        icon: Icons.favorite_rounded,
        color: _Ui.live,
        title: 'Santé',
        onHide: onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _note(context, 'Accédez à vos services THIX Santé.'),
          const SizedBox(height: 10),
          _action(context, 'Ouvrir THIX Santé', () => context.push('/thix-sante')),
        ]),
      );
}

class MixSosCard extends StatelessWidget {
  final VoidCallback? onDismiss;
  const MixSosCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context) => _box(
        context,
        icon: Icons.emergency_rounded,
        color: _Ui.live,
        title: 'THIX SOS',
        onHide: onDismiss,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _note(context, 'En danger ? Ouvrez SOS pour lancer une alerte.'),
          const SizedBox(height: 10),
          _action(context, 'Ouvrir SOS', () => context.push('/thix-sos')),
        ]),
      );
}

// ═══════════ SÉISMES ═══════════
class MixEarthquakeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEarthquakeCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quakes = ref.watch(hubEarthquakesProvider).valueOrNull ?? const <HubEarthquake>[];
    if (quakes.isEmpty) return const SizedBox.shrink();
    final q = quakes.firstWhere((e) => e.isSignificant, orElse: () => quakes.first);
    final d = DateTime.now().difference(q.time);
    final ago = d.inMinutes < 60 ? '${d.inMinutes} min' : (d.inHours < 24 ? '${d.inHours} h' : '${d.inDays} j');
    return _box(
      context,
      icon: Icons.warning_amber_rounded,
      color: q.isSignificant ? _Ui.live : _Ui.grey(context),
      title: q.isSignificant ? 'Vigilance sismique' : 'Séisme détecté',
      onHide: onDismiss,
      child: GestureDetector(
        onTap: () => _openUrl(q.url),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('M${q.magnitude.toStringAsFixed(1)} · ${q.place}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
          const SizedBox(height: 3),
          _note(context, 'Profondeur ${q.depthKm.toStringAsFixed(0)} km · il y a $ago'),
        ]),
      ),
    );
  }
}

// ═══════════ ÉPHÉMÉRIDE ═══════════
class MixEphemerisCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEphemerisCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eph = ref.watch(hubEphemerisProvider).valueOrNull;
    if (eph == null || (eph.events.isEmpty && eph.births.isEmpty)) return const SizedBox.shrink();
    final f = eph.events.isNotEmpty ? eph.events.first : eph.births.first;
    return _box(
      context,
      icon: Icons.history_edu_rounded,
      color: _Ui.violet,
      title: 'Ce jour dans l’histoire',
      onHide: onDismiss,
      child: GestureDetector(
        onTap: () {
          if (f.pages.isNotEmpty) _openUrl(f.pages.first);
        },
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (f.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(imageUrl: f.imageUrl!, width: 60, height: 60, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox.shrink()),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text('${f.year} · ${f.title}', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.35, color: _Ui.text(context)))),
        ]),
      ),
    );
  }
}

// ═══════════ NASA ═══════════
class MixNasaApodCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixNasaApodCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apod = ref.watch(hubNasaApodProvider).valueOrNull;
    if (apod == null || apod.url == null || apod.mediaType != 'image') return const SizedBox.shrink();
    return _box(
      context,
      icon: Icons.rocket_launch_rounded,
      color: _Ui.blue,
      title: 'NASA · Image du jour',
      onHide: onDismiss,
      child: GestureDetector(
        onTap: () => _openUrl(apod.hdUrl ?? apod.url),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: CachedNetworkImage(imageUrl: apod.url!, fit: BoxFit.cover, placeholder: (_, __) => Container(color: _Ui.bg(context))),
            ),
          ),
          const SizedBox(height: 8),
          Text(apod.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
        ]),
      ),
    );
  }
}

// ═══════════ MÉDIAS ═══════════
class MixTrendingMediaStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixTrendingMediaStrip({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(hubTrendingMediaProvider).valueOrNull ?? const <HubMediaItem>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return _box(
      context,
      icon: Icons.auto_stories_rounded,
      color: _Ui.violet,
      title: 'À regarder · À lire',
      onHide: onDismiss,
      child: SizedBox(
        height: 192,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (c, i) {
            final item = items[i];
            final fallback = Container(color: _Ui.bg(c), child: Icon(Icons.movie_outlined, color: _Ui.grey(c)));
            return SizedBox(
              width: 112,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 150,
                    width: 112,
                    child: item.imageUrl != null ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, errorWidget: (_, __, ___) => fallback) : fallback,
                  ),
                ),
                const SizedBox(height: 5),
                Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w800, color: _Ui.text(c))),
              ]),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════ RECETTE ═══════════
class MixRecipeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixRecipeCard({super.key, this.onDismiss});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meal = ref.watch(hubRecipeProvider).valueOrNull;
    if (meal == null) return const SizedBox.shrink();
    final fallback = Container(width: 84, height: 84, color: _Ui.bg(context), child: Icon(Icons.restaurant_menu_rounded, color: _Ui.grey(context)));
    return _box(
      context,
      icon: Icons.restaurant_rounded,
      color: _Ui.orange,
      title: 'Recette du jour',
      onHide: onDismiss,
      child: GestureDetector(
        onTap: () => _openUrl(meal.ctaRoute),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(imageUrl: meal.imageUrl ?? '', width: 84, height: 84, fit: BoxFit.cover, errorWidget: (_, __, ___) => fallback),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(meal.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
              if (meal.subtitle != null) _note(context, meal.subtitle!),
              const SizedBox(height: 4),
              Text(meal.ctaLabel ?? 'Voir la recette', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _Ui.orange)),
            ]),
          ),
        ]),
      ),
    );
  }
}
