// lib/presentation/network/widgets/mix/mix_extra_bands.dart
// Cartes APIs externes + services pour le Smart Mix
// Conforme charte HUB (couleurs _Ui, pas de transparence inutile)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/services/hub_external_apis_service.dart';
import 'package:thix_id/models/hub_external_data.dart';

// ═══════════════════════════════════════════════════════════════════════════
// PALETTE NEUTRE (cohérente avec network_pro_home)
// ═══════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

const Color _kGreen = Color(0xFF22C55E);
const Color _kGold = Color(0xFFF59E0B);
const Color _kBlue = Color(0xFF3B82F6);

// ═══════════════════════════════════════════════════════════════════════════
// PROVIDERS API EXTERNES (singleton)
// ═══════════════════════════════════════════════════════════════════════════
final _extSvcProvider = Provider((_) => HubExternalApisService());

final _weatherProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchWeather());
final _prayerProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchPrayerTimes());
final _sunProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchSunriseSunset());
final _economyProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchEconomy('CD'));
final _recipeProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchRecipeOfTheDay());
final _ephemerisProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchEphemeris());
final _earthquakesProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchEarthquakes());
final _nasaApodProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchNasaApod());
final _trendingMediaProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchTrendingMedia());
final _matchesProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchTodayMatches());
final _exchangeProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchExchange());
final _opportunitiesProvider = FutureProvider.autoDispose((ref) => ref.read(_extSvcProvider).fetchOpportunities());

// ═══════════════════════════════════════════════════════════════════════════
// COQUILLE COMMUNE (header icône + titre + source + fermer)
// ═══════════════════════════════════════════════════════════════════════════
class _ApiShell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String source;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;
  final Widget child;

  const _ApiShell({
    required this.icon,
    required this.color,
    required this.title,
    required this.source,
    required this.child,
    this.onDismiss,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: _Ui.bg(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Ui.line(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                        Text(source, style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    GestureDetector(
                      onTap: onDismiss,
                      child: Icon(Icons.close, size: 18, color: _Ui.grey(context)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE MÉTÉO
// ═══════════════════════════════════════════════════════════════════════════
class MixWeatherCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixWeatherCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_weatherProvider);
    return _ApiShell(
      icon: Icons.cloud_rounded,
      color: _kBlue,
      title: 'Météo',
      source: 'Open-Meteo',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (w) => w == null
            ? const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${w.tempC.round()}°C', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                        Text(w.location, style: TextStyle(fontSize: 12, color: _Ui.grey(context))),
                        Text(w.description, style: TextStyle(fontSize: 12, color: _Ui.grey(context))),
                      ],
                    ),
                  ),
                  Icon(_weatherIcon(w.code), size: 48, color: _kBlue),
                ],
              ),
      ),
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 3) return Icons.cloud_rounded;
    if (code <= 48) return Icons.cloud_rounded;
    if (code <= 67) return Icons.ac_unit_rounded;
    if (code <= 77) return Icons.cloudy_snowing;
    if (code <= 82) return Icons.grain_rounded;
    if (code <= 99) return Icons.flash_on_rounded;
    return Icons.cloud_rounded;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE HEURES DE PRIÈRE
// ═══════════════════════════════════════════════════════════════════════════
class MixPrayerCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixPrayerCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_prayerProvider);
    return _ApiShell(
      icon: Icons.mosque_rounded,
      color: _kGreen,
      title: 'Heures de prière',
      source: 'Aladhan',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 80, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 80, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (p) => p == null
            ? const SizedBox(height: 80, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _prayerItem('Fajr', p.fajr),
                  _prayerItem('Dhuhr', p.dhuhr),
                  _prayerItem('Asr', p.asr),
                  _prayerItem('Maghrib', p.maghrib),
                  _prayerItem('Isha', p.isha),
                ],
              ),
      ),
    );
  }

  Widget _prayerItem(String name, DateTime time) {
    return Column(
      children: [
        Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        Text(
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
          style: const TextStyle(fontSize: 12, color: _kGreen),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE SOLEIL (LEVER/COUCHER)
// ═══════════════════════════════════════════════════════════════════════════
class MixSunCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixSunCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_sunProvider);
    return _ApiShell(
      icon: Icons.wb_twilight_rounded,
      color: _kGold,
      title: 'Soleil du jour',
      source: 'Sunrise-Sunset',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (s) => s == null
            ? const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Icon(Icons.wb_sunny_rounded, color: _kGold, size: 32),
                      Text('Lever', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                      Text(
                        '${s.sunrise.hour.toString().padLeft(2, '0')}:${s.sunrise.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.nights_stay_rounded, color: _Ui.grey(context), size: 32),
                      Text('Coucher', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                      Text(
                        '${s.sunset.hour.toString().padLeft(2, '0')}:${s.sunset.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE ÉCONOMIE (RDC par défaut)
// ═══════════════════════════════════════════════════════════════════════════
class MixEconomyCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEconomyCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_economyProvider);
    return _ApiShell(
      icon: Icons.trending_up_rounded,
      color: _kBlue,
      title: 'Économie · RDC',
      source: 'World Bank',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 80, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 80, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (indicators) => indicators.isEmpty
            ? const SizedBox(height: 80, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Row(
                children: indicators.map((ind) => Expanded(
                  child: Column(
                    children: [
                      Text(ind.label, style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                      Text(ind.value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ],
                  ),
                )).toList(),
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE RECETTE DU JOUR
// ═══════════════════════════════════════════════════════════════════════════
class MixRecipeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixRecipeCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_recipeProvider);
    return _ApiShell(
      icon: Icons.restaurant_menu_rounded,
      color: Color(0xFFD84315),
      title: 'Menu du jour',
      source: 'TheMealDB',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (r) => r == null
            ? const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Row(
                children: [
                  if (r.imageUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(r.imageUrl!, width: 80, height: 80, fit: BoxFit.cover),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                        const SizedBox(height: 4),
                        Text(r.subtitle ?? '', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE ÉPHÉMÉRIDE
// ═══════════════════════════════════════════════════════════════════════════
class MixEphemerisCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEphemerisCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_ephemerisProvider);
    return _ApiShell(
      icon: Icons.history_edu_rounded,
      color: Color(0xFF6B4423),
      title: 'Éphéméride',
      source: 'Wikipedia',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (e) => e == null || e.events.isEmpty
            ? const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${e.day}/${e.month}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                  const SizedBox(height: 8),
                  ...e.events.take(3).map((ev) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${ev.year} · ${ev.title}', style: TextStyle(fontSize: 12, color: _Ui.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis),
                  )),
                ],
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE SÉISMES
// ═══════════════════════════════════════════════════════════════════════════
class MixEarthquakeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEarthquakeCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_earthquakesProvider);
    return _ApiShell(
      icon: Icons.landslide_rounded,
      color: Color(0xFF8B4513),
      title: 'Séismes récents',
      source: 'USGS',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (quakes) => quakes.isEmpty
            ? const SizedBox(height: 100, child: Center(child: Text('Aucun séisme', style: TextStyle(fontSize: 12))))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: quakes.take(3).map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _earthquakeColor(q.magnitude).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${q.magnitude}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _earthquakeColor(q.magnitude))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(q.place, style: TextStyle(fontSize: 12, color: _Ui.text(context)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                )).toList(),
              ),
      ),
    );
  }

  Color _earthquakeColor(double mag) {
    if (mag < 3) return _kGreen;
    if (mag < 5) return _kGold;
    if (mag < 7) return Color(0xFFFF6B35);
    return _Ui.live;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE NASA APOD
// ═══════════════════════════════════════════════════════════════════════════
class MixNasaApodCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixNasaApodCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_nasaApodProvider);
    return _ApiShell(
      icon: Icons.rocket_launch_rounded,
      color: Color(0xFF1A1A2E),
      title: 'Image du jour',
      source: 'NASA',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 200, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (apod) => apod == null
            ? const SizedBox(height: 200, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (apod.url != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(apod.url!, width: double.infinity, height: 180, fit: BoxFit.cover),
                    ),
                  const SizedBox(height: 8),
                  Text(apod.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                  const SizedBox(height: 4),
                  Text(apod.explanation, style: TextStyle(fontSize: 11, color: _Ui.grey(context)), maxLines: 3, overflow: TextOverflow.ellipsis),
                ],
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE MÉDIAS TENDANCES
// ═══════════════════════════════════════════════════════════════════════════
class MixTrendingMediaStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixTrendingMediaStrip({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_trendingMediaProvider);
    return _ApiShell(
      icon: Icons.movie_rounded,
      color: Color(0xFFE91E63),
      title: 'Tendances médias',
      source: 'Jikan / Open Library',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 120, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (items) => items.isEmpty
            ? const SizedBox(height: 120, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final m = items[i];
                    return SizedBox(
                      width: 90,
                      child: Column(
                        children: [
                          if (m.imageUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(m.imageUrl!, width: 90, height: 80, fit: BoxFit.cover),
                            ),
                          const SizedBox(height: 6),
                          Text(m.title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _Ui.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE MATCHS DU JOUR
// ═══════════════════════════════════════════════════════════════════════════
class MixMatchesStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixMatchesStrip({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_matchesProvider);
    return _ApiShell(
      icon: Icons.sports_soccer_rounded,
      color: _kGreen,
      title: 'Matchs du jour',
      source: 'TheSportsDB / ESPN',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 100, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (matches) => matches.isEmpty
            ? const SizedBox(height: 100, child: Center(child: Text('Aucun match', style: TextStyle(fontSize: 12))))
            : SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: matches.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final m = matches[i];
                    return SizedBox(
                      width: 180,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.league, style: TextStyle(fontSize: 10, color: _Ui.grey(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (m.homeLogo != null) Image.network(m.homeLogo!, width: 24, height: 24),
                              const SizedBox(width: 6),
                              Expanded(child: Text(m.homeTeam, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (m.awayLogo != null) Image.network(m.awayLogo!, width: 24, height: 24),
                              const SizedBox(width: 6),
                              Expanded(child: Text(m.awayTeam, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            m.isLive ? 'EN DIRECT' : '${m.kickoff.hour.toString().padLeft(2, '0')}:${m.kickoff.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: m.isLive ? _Ui.live : _Ui.grey(context)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE TAUX DE CHANGE
// ═══════════════════════════════════════════════════════════════════════════
class MixCurrencyCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixCurrencyCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_exchangeProvider);
    return _ApiShell(
      icon: Icons.currency_exchange_rounded,
      color: _kGold,
      title: 'Taux de change',
      source: 'ExchangeRate-API',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (rates) => rates == null
            ? const SizedBox(height: 60, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12))))
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _currencyItem('USD', rates.usdToCdf),
                  _currencyItem('EUR', rates.usdToCdf * 0.92), // EUR ≈ 0.92 USD
                  _currencyItem('GBP', rates.usdToCdf * 0.79), // GBP ≈ 0.79 USD
                ],
              ),
      ),
    );
  }

  Widget _currencyItem(String code, double cdf) {
    return Column(
      children: [
        Text(code, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        Text('${cdf.round()} FC', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _kGold)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE OPPORTUNITÉS
// ═══════════════════════════════════════════════════════════════════════════
class MixOpportunitiesCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixOpportunitiesCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_opportunitiesProvider);
    return _ApiShell(
      icon: Icons.work_rounded,
      color: Color(0xFF9C27B0),
      title: 'Opportunités',
      source: 'Multi-sources',
      onDismiss: onDismiss,
      child: async.when(
        loading: () => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        error: (_, __) => const SizedBox(height: 120, child: Center(child: Text('Indisponible', style: TextStyle(fontSize: 12)))),
        data: (opps) => opps.isEmpty
            ? const SizedBox(height: 120, child: Center(child: Text('Aucune opportunité', style: TextStyle(fontSize: 12))))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: opps.take(3).map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Color(0xFF9C27B0).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(o.type, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9C27B0))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis),
                            Text(o.organization, style: TextStyle(fontSize: 10, color: _Ui.grey(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                )).toList(),
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE SOS (SERVICE INTERNE)
// ═══════════════════════════════════════════════════════════════════════════
class MixSosCard extends StatelessWidget {
  final VoidCallback? onDismiss;
  const MixSosCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return _ApiShell(
      icon: Icons.sos_rounded,
      color: _Ui.live,
      title: 'THIX SOS',
      source: 'Service interne',
      onDismiss: onDismiss,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Ui.live.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.emergency_rounded, color: _Ui.live, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('En danger ?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                  Text('Alerte géolocalisée à vos contacts', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _Ui.live, foregroundColor: Colors.white),
              onPressed: () {}, // TODO: navigation
              child: const Text('LANCER', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CARTE SANTÉ (SERVICE INTERNE)
// ═══════════════════════════════════════════════════════════════════════════
class MixHealthCard extends StatelessWidget {
  final VoidCallback? onDismiss;
  const MixHealthCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return _ApiShell(
      icon: Icons.favorite_rounded,
      color: Color(0xFFE91E63),
      title: 'THIX Santé',
      source: 'Service interne',
      onDismiss: onDismiss,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Color(0xFFE91E63).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_hospital_rounded, color: Color(0xFFE91E63), size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Suivi médical', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                  Text('Consultations et rappels', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
