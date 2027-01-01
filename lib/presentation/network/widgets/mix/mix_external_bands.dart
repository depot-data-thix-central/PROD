// lib/presentation/network/widgets/mix/mix_external_bands.dart
// Bandes d'APIs externes — charte NetworkProHome (encre/blanc, pills 28).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../../models/hub_external_data.dart';
import '../../providers/hub_external_providers.dart';
import '../../ent_kit.dart';
import 'mix_bands.dart'; // MixBandHeader
import 'package:url_launcher/url_launcher.dart';

class _Ui {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
  static const Color live = Color(0xFFE5484D);
}

BoxDecoration _cardDeco(BuildContext c) => BoxDecoration(
  color: _Ui.bg(c), borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _Ui.line(c)),
  boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.05, blur: 10, y: 3));

Future<void> _openUrl(String? url) async {
  if (url == null || url.isEmpty) return;
  final uri = Uri.tryParse(url);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

// ═══════════════════════════════════════════════════════════
// 1. MATCHS DU JOUR — strip horizontal avec scores
// ═══════════════════════════════════════════════════════════
class MixMatchesStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixMatchesStrip({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubMatchesProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (matches) {
        if (matches.isEmpty) return const SizedBox.shrink();
        return _WithDismiss(onHide: onDismiss, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: MixBandHeader(title: 'Matchs du jour', icon: Icons.sports_soccer_rounded,
              color: _Ui.text(context), onSeeAll: () => context.push('/thix-event'), seeAllLabel: 'Tous')),
          SizedBox(height: 112, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: matches.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final m = matches[i];
              return _MatchCard(match: m);
            })),
        ]));
      },
    );
  }
}

class _MatchCard extends StatelessWidget {
  final HubMatch match;
  const _MatchCard({required this.match});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200, padding: const EdgeInsets.all(12),
      decoration: _cardDeco(context),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(match.league, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _Ui.grey(context))),
        const SizedBox(height: 8),
        Row(children: [
          _teamLogo(match.homeLogo), const SizedBox(width: 6),
          Expanded(child: Text(match.homeTeam, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
        ]),
        const SizedBox(height: 6),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: match.isLive ? _Ui.live.withValues(alpha: 0.12) : _Ui.soft(context),
            borderRadius: BorderRadius.circular(Ent.rPill)),
          child: Text(match.isLive ? '🔴 EN DIRECT' : match.scoreLine,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
              color: match.isLive ? _Ui.live : _Ui.text(context)))),
        const SizedBox(height: 6),
        Row(children: [
          _teamLogo(match.awayLogo), const SizedBox(width: 6),
          Expanded(child: Text(match.awayTeam, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
        ]),
      ]),
    );
  }
  Widget _teamLogo(String? url) => Container(width: 24, height: 24,
    decoration: BoxDecoration(color: _Ui.soft(context), shape: BoxShape.circle),
    child: url != null ? ClipOval(child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover))
      : Icon(Icons.sports_soccer_rounded, size: 12, color: _Ui.grey(context)));
}

// ═══════════════════════════════════════════════════════════
// 2. TAUX DE CHANGE — compact card (USD ↔ CDF)
// ═══════════════════════════════════════════════════════════
class MixCurrencyCard extends ConsumerWidget {
  final String base;
  final List<String> targets;
  final VoidCallback? onDismiss;
  const MixCurrencyCard({super.key, this.base = 'USD', this.targets = const ['CDF', 'EUR', 'XOF'], this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubExchangeProvider(base));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (rate) {
        if (rate == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            Container(padding: const EdgeInsets.all(14), decoration: _cardDeco(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.currency_exchange_rounded, size: 18, color: _Ui.text(context))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Taux du jour', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _Ui.text(context))),
                    Text('1 $base →', style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                  ])),
                  Text('via ${rate.source}', style: TextStyle(fontSize: 9.5, color: _Ui.grey(context))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  for (final t in targets) ...[
                    Expanded(child: _CurrencyTile(code: t, rate: rate.rate(t), base: base)),
                    const SizedBox(width: 8),
                  ],
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  final String code; final double? rate; final String base;
  const _CurrencyTile({required this.code, required this.rate, required this.base});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(code, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _Ui.grey(context))),
        const SizedBox(height: 4),
        Text(rate != null ? rate!.toStringAsFixed(rate! >= 100 ? 0 : 2) : '—',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _Ui.text(context))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 3. VIGILANCE SISMIQUE — alert card (rouge si M ≥ 4.5 proche)
// ═══════════════════════════════════════════════════════════
class MixEarthquakeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEarthquakeCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubEarthquakesProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (quakes) {
        if (quakes.isEmpty) return const SizedBox.shrink();
        final significant = quakes.where((q) => q.isSignificant).toList();
        final show = significant.isNotEmpty ? significant.first : quakes.first;
        final isAlert = show.isSignificant;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            GestureDetector(
              onTap: () => _openUrl(show.url),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isAlert ? _Ui.live.withValues(alpha: 0.08) : _Ui.bg(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isAlert ? _Ui.live.withValues(alpha: 0.35) : _Ui.line(context))),
                child: Row(children: [
                  Container(width: 54, height: 54,
                    decoration: BoxDecoration(
                      color: isAlert ? _Ui.live : _Ui.text(context),
                      borderRadius: BorderRadius.circular(14)),
                    child: Center(child: Text('M${show.magnitude.toStringAsFixed(1)}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: isAlert ? Colors.white : _Ui.bg(context))))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(isAlert ? Icons.warning_rounded : Icons.public_rounded,
                        size: 13, color: isAlert ? _Ui.live : _Ui.text(context)),
                      const SizedBox(width: 4),
                      Text(isAlert ? 'Vigilance sismique' : 'Séisme détecté',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                          color: isAlert ? _Ui.live : _Ui.text(context), letterSpacing: 0.5)),
                    ]),
                    const SizedBox(height: 3),
                    Text(show.place, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    Text('Prof. ${show.depthKm.toStringAsFixed(0)} km · ${_timeAgo(show.time)}',
                      style: TextStyle(fontSize: 10.5, color: _Ui.grey(context))),
                  ])),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  String _timeAgo(DateTime dt) {
    final d = DateTime.now().difference(dt);
    if (d.inMinutes < 60) return 'il y a ${d.inMinutes} min';
    if (d.inHours < 24) return 'il y a ${d.inHours} h';
    return 'il y a ${d.inDays} j';
  }
}

// ═══════════════════════════════════════════════════════════
// 4. ÉPHÉMÉRIDE DU JOUR — hero card (Wikimedia FR)
// ═══════════════════════════════════════════════════════════
class MixEphemerisCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixEphemerisCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubEphemerisProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (eph) {
        if (eph == null || (eph.events.isEmpty && eph.births.isEmpty)) return const SizedBox.shrink();
        const mois = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin',
          'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
        final featured = eph.events.isNotEmpty ? eph.events.first : eph.births.first;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            Container(
              padding: const EdgeInsets.all(14), decoration: _cardDeco(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                    child: Text('${eph.day} ${mois[eph.month - 1]}',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
                  const SizedBox(width: 8),
                  Icon(Icons.history_edu_rounded, size: 14, color: _Ui.grey(context)),
                  const SizedBox(width: 4),
                  Text('Ce jour dans l\'histoire',
                    style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  if (featured.imageUrl != null) ...[
                    ClipRRect(borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(imageUrl: featured.imageUrl!,
                        width: 72, height: 72, fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const SizedBox.shrink())),
                    const SizedBox(width: 10),
                  ],
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${featured.year}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _Ui.text(context))),
                    const SizedBox(height: 3),
                    Text(featured.title, maxLines: 3, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, height: 1.35, color: _Ui.text(context))),
                  ])),
                ]),
                if (featured.pages.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => _openUrl(featured.pages.first),
                    child: Text('Lire sur Wikipedia →',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.text(context)))),
                ],
              ]),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 5. NASA APOD — image hero plein écran
// ═══════════════════════════════════════════════════════════
class MixNasaApodCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixNasaApodCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubNasaApodProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (apod) {
        if (apod == null || apod.url == null) return const SizedBox.shrink();
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            GestureDetector(
              onTap: () => _openUrl(apod.hdUrl ?? apod.url),
              child: Container(
                decoration: _cardDeco(context), clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Stack(children: [
                    AspectRatio(aspectRatio: 16 / 10, child:
                      CachedNetworkImage(imageUrl: apod.url!, fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: _Ui.soft(context)))),
                    Positioned(top: 10, left: 10, child:
                      Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(Ent.rPill)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.rocket_launch_rounded, size: 12, color: Colors.white),
                          const SizedBox(width: 5),
                          const Text('NASA · Image du jour', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
                        ]))),
                  ]),
                  Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(apod.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    const SizedBox(height: 4),
                    Text(apod.explanation, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, height: 1.4, color: _Ui.grey(context))),
                  ])),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 6. MÉDIAS TENDANCES — strip horizontal (anime/livres)
// ═══════════════════════════════════════════════════════════
class MixTrendingMediaStrip extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixTrendingMediaStrip({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubTrendingMediaProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return _WithDismiss(onHide: onDismiss, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: MixBandHeader(title: 'À regarder · À lire', icon: Icons.auto_stories_rounded,
              color: _Ui.text(context), onSeeAll: () => context.push('/thix-media'), seeAllLabel: 'Tout')),
          SizedBox(height: 210, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) => _MediaTile(item: items[i]),
          )),
        ]));
      },
    );
  }
}

class _MediaTile extends StatelessWidget {
  final HubMediaItem item;
  const _MediaTile({required this.item});
  @override
  Widget build(BuildContext context) {
    return Container(width: 132, decoration: _cardDeco(context), clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 150, child: item.imageUrl != null
          ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, width: double.infinity,
              errorWidget: (_, __, ___) => Container(color: _Ui.soft(context), child: const Icon(Icons.movie_outlined)))
          : Container(color: _Ui.soft(context), child: Center(child: Icon(
              item.kind == HubMediaKind.book ? Icons.menu_book_rounded : Icons.tv_rounded,
              size: 32, color: _Ui.grey(context))))),
        Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _Ui.text(context), height: 1.25)),
          if (item.subtitle != null) ...[
            const SizedBox(height: 2),
            Text(item.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, color: _Ui.grey(context))),
          ],
        ])),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 7. RECETTE DU JOUR — card cuisine
// ═══════════════════════════════════════════════════════════
class MixRecipeCard extends ConsumerWidget {
  final VoidCallback? onDismiss;
  const MixRecipeCard({super.key, this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubRecipeProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (meal) {
        if (meal == null) return const SizedBox.shrink();
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            GestureDetector(
              onTap: () => _openUrl(meal.ctaRoute),
              child: Container(
                padding: const EdgeInsets.all(12), decoration: _cardDeco(context),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(imageUrl: meal.imageUrl ?? '',
                      width: 96, height: 96, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: _Ui.soft(context),
                        child: const Icon(Icons.restaurant_menu_rounded, size: 36, color: _Ui.grey(context))))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('RECETTE DU JOUR', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: const Color(0xFFE65100), letterSpacing: 0.8)),
                    const SizedBox(height: 4),
                    Text(meal.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    if (meal.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(meal.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: _Ui.grey(context))),
                    ],
                    const SizedBox(height: 8),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.play_circle_outline_rounded, size: 13, color: _Ui.text(context)),
                      const SizedBox(width: 4),
                      Text(meal.ctaLabel ?? 'Voir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _Ui.text(context))),
                    ]),
                  ])),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// HELPER — bouton ✕ masquable persistant via FeedPrefs
// ═══════════════════════════════════════════════════════════
class _WithDismiss extends StatelessWidget {
  final Widget child;
  final VoidCallback? onHide;
  const _WithDismiss({required this.child, this.onHide});
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      child,
      if (onHide != null)
        Positioned(top: 4, right: 4, child:
          GestureDetector(
            onTap: onHide,
            child: Container(width: 24, height: 24,
              decoration: BoxDecoration(color: _Ui.bg(context), shape: BoxShape.circle,
                border: Border.all(color: _Ui.line(context))),
              child: Icon(Icons.close_rounded, size: 14, color: _Ui.grey(context))))),
    ]);
  }
}
