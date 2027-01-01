import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/hub_external_data.dart';
import '../../../../models/hub_opportunity.dart';
import '../../providers/hub_providers.dart';
import '../../ent_kit.dart';
import 'mix_bands.dart';

class _Ui {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color onText(BuildContext c) => dark(c) ? Colors.black : Colors.white;
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
  static const Color live = Color(0xFFE5484D);
}

BoxDecoration _deco(BuildContext c) => BoxDecoration(
  color: _Ui.bg(c),
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _Ui.line(c)),
  boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.05, blur: 10, y: 3),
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
        Positioned(top: 2, right: 2, child: GestureDetector(
          onTap: onHide,
          child: Container(width: 22, height: 22,
            decoration: BoxDecoration(color: _Ui.bg(context), shape: BoxShape.circle, border: Border.all(color: _Ui.line(context))),
            child: Icon(Icons.close_rounded, size: 12, color: _Ui.grey(context))))),
    ]);
  }
}

// ═══════════ OPPORTUNITÉS B2B — Hero ═══════════
class MixOpportunitiesHeroBand extends ConsumerWidget {
  const MixOpportunitiesHeroBand({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubOpportunitiesProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        final opp = data.first;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: GestureDetector(onTap: () => _openUrl(opp.url),
            child: Container(padding: const EdgeInsets.all(14), decoration: _deco(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: opp.typeColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Ent.rPill)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(opp.typeIcon, size: 12, color: opp.typeColor),
                      const SizedBox(width: 5),
                      Text(opp.typeLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: opp.typeColor)),
                    ])),
                  const Spacer(),
                  if (opp.isUrgent)
                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: _Ui.live.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Ent.rPill)),
                      child: const Text('Urgent', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _Ui.live))),
                ]),
                const SizedBox(height: 10),
                Text(opp.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _Ui.text(context), height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(opp.organization, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _Ui.grey(context))),
                const SizedBox(height: 12),
                Row(children: [
                  if (opp.amountLabel != null) ...[
                    Icon(Icons.attach_money, size: 15, color: _Ui.grey(context)),
                    const SizedBox(width: 3),
                    Text(opp.amountLabel!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    const SizedBox(width: 14),
                  ],
                  Icon(Icons.calendar_today, size: 13, color: opp.isUrgent ? _Ui.live : _Ui.grey(context)),
                  const SizedBox(width: 3),
                  Text(opp.deadlineLabel, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: opp.isUrgent ? _Ui.live : _Ui.grey(context))),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════ OPPORTUNITÉS B2B — Strip ═══════════
class MixOpportunitiesStripBand extends ConsumerWidget {
  final int limit;
  const MixOpportunitiesStripBand({super.key, this.limit = 5});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubOpportunitiesProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: MixBandHeader(title: 'Opportunités récentes', icon: Icons.trending_up_rounded,
              color: _Ui.text(context), onSeeAll: () => context.push('/opportunities'), seeAllLabel: 'Toutes')),
          SizedBox(height: 170, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: data.take(limit).length, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final opp = data[i];
              return GestureDetector(onTap: () => _openUrl(opp.url),
                child: Container(width: 260, padding: const EdgeInsets.all(12), decoration: _deco(c),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: opp.typeColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Ent.rPill)),
                      child: Text(opp.typeLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: opp.typeColor))),
                    const SizedBox(height: 10),
                    Text(opp.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(c), height: 1.3)),
                    const Spacer(),
                    Text(opp.organization, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _Ui.grey(c))),
                    const SizedBox(height: 6),
                    Row(children: [
                      if (opp.amountLabel != null) ...[
                        Text(opp.amountLabel!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.text(c))),
                        const Spacer(),
                      ],
                      Text(opp.deadlineLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: opp.isUrgent ? _Ui.live : _Ui.grey(c))),
                    ]),
                  ]),
                ),
              );
            },
          )),
        ]);
      },
    );
  }
}

// ═══════════ OPPORTUNITÉS B2B — Grid ═══════════
class MixOpportunitiesGridBand extends ConsumerWidget {
  const MixOpportunitiesGridBand({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hubOpportunitiesProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        final items = data.take(4).toList();
        return Padding(padding: const EdgeInsets.all(14),
          child: GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.85, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: items.length,
            itemBuilder: (c, i) {
              final opp = items[i];
              return GestureDetector(onTap: () => _openUrl(opp.url),
                child: Container(padding: const EdgeInsets.all(12), decoration: _deco(c),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: opp.typeColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                      child: Icon(opp.typeIcon, size: 20, color: opp.typeColor)),
                    const SizedBox(height: 10),
                    Text(opp.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.text(c), height: 1.3)),
                    const Spacer(),
                    Text(opp.organization, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: _Ui.grey(c))),
                    if (opp.amountLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(opp.amountLabel!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _Ui.text(c))),
                    ],
                  ]),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ═══════════ APIs EXTERNES — Matchs ═══════════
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
          SizedBox(height: 110, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: matches.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final m = matches[i];
              return Container(width: 180, padding: const EdgeInsets.all(10), decoration: _deco(c),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(m.league, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _Ui.grey(c))),
                  const SizedBox(height: 6),
                  _teamRow(m.homeTeam, m.homeLogo, c),
                  const SizedBox(height: 4),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: m.isLive ? _Ui.live.withValues(alpha: 0.12) : _Ui.soft(c), borderRadius: BorderRadius.circular(Ent.rPill)),
                    child: Text(m.isLive ? '🔴 LIVE' : '${m.homeScore ?? '0'} - ${m.awayScore ?? '0'}',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: m.isLive ? _Ui.live : _Ui.text(c)))),
                  const SizedBox(height: 4),
                  _teamRow(m.awayTeam, m.awayLogo, c),
                ]),
              );
            },
          )),
        ]));
      },
    );
  }

  Widget _teamRow(String name, String? logo, BuildContext c) => Row(children: [
    Container(width: 20, height: 20, decoration: BoxDecoration(color: _Ui.soft(c), shape: BoxShape.circle),
      child: logo != null ? ClipOval(child: CachedNetworkImage(imageUrl: logo, fit: BoxFit.cover))
        : Icon(Icons.sports_soccer_rounded, size: 10, color: _Ui.grey(c))),
    const SizedBox(width: 5),
    Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _Ui.text(c)))),
  ]);
}

// ═══════════ APIs EXTERNES — Taux de change ═══════════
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
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            Container(padding: const EdgeInsets.all(12), decoration: _deco(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.currency_exchange_rounded, size: 16, color: _Ui.text(context)),
                  const SizedBox(width: 6),
                  Text('Taux du jour · 1 $base', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                  const Spacer(),
                  Text(rate.source, style: TextStyle(fontSize: 9, color: _Ui.grey(context))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  for (final t in targets) ...[
                    Expanded(child: Container(padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(10)),
                      child: Column(children: [
                        Text(t, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _Ui.grey(context))),
                        const SizedBox(height: 3),
                        Text(rate.rate(t)?.toStringAsFixed(rate.rate(t)! >= 100 ? 0 : 2) ?? '—',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _Ui.text(context))),
                      ]),
                    )),
                    const SizedBox(width: 6),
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

// ═══════════ APIs EXTERNES — Séismes ═══════════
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
        final show = quakes.firstWhere((q) => q.isSignificant, orElse: () => quakes.first);
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            GestureDetector(onTap: () => _openUrl(show.url),
              child: Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: show.isSignificant ? _Ui.live.withValues(alpha: 0.06) : _Ui.bg(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: show.isSignificant ? _Ui.live.withValues(alpha: 0.3) : _Ui.line(context))),
                child: Row(children: [
                  Container(width: 50, height: 50,
                    decoration: BoxDecoration(color: show.isSignificant ? _Ui.live : _Ui.text(context), borderRadius: BorderRadius.circular(12)),
                    child: Center(child: Text('M${show.magnitude.toStringAsFixed(1)}',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: show.isSignificant ? Colors.white : _Ui.bg(context))))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(show.isSignificant ? '⚠️ Vigilance sismique' : 'Séisme détecté',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: show.isSignificant ? _Ui.live : _Ui.grey(context))),
                    Text(show.place, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    Text('Prof. ${show.depthKm.toStringAsFixed(0)} km · il y a ${_timeAgo(show.time)}',
                      style: TextStyle(fontSize: 10, color: _Ui.grey(context))),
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
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    if (d.inHours < 24) return '${d.inHours} h';
    return '${d.inDays} j';
  }
}

// ═══════════ APIs EXTERNES — Éphéméride ═══════════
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
        const mois = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
        final featured = eph.events.isNotEmpty ? eph.events.first : eph.births.first;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: _WithDismiss(onHide: onDismiss, child:
            GestureDetector(onTap: () { if (featured.pages.isNotEmpty) _openUrl(featured.pages.first); },
              child: Container(padding: const EdgeInsets.all(12), decoration: _deco(context),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: _Ui.soft(context), borderRadius: BorderRadius.circular(Ent.rPill)),
                      child: Text('${eph.day} ${mois[eph.month - 1]}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _Ui.text(context)))),
                    const SizedBox(width: 6),
                    Icon(Icons.history_edu_rounded, size: 13, color: _Ui.grey(context)),
                    const SizedBox(width: 4),
                    Text('Ce jour dans l\'histoire', style: TextStyle(fontSize: 10, color: _Ui.grey(context))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    if (featured.imageUrl != null) ...[
                      ClipRRect(borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(imageUrl: featured.imageUrl!, width: 60, height: 60, fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const SizedBox.shrink())),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${featured.year}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _Ui.text(context))),
                      const SizedBox(height: 2),
                      Text(featured.title, maxLines: 3, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, height: 1.3, color: _Ui.text(context))),
                    ])),
                  ]),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════ APIs EXTERNES — NASA APOD ═══════════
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
            GestureDetector(onTap: () => _openUrl(apod.hdUrl ?? apod.url),
              child: Container(decoration: _deco(context), clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Stack(children: [
                    AspectRatio(aspectRatio: 16 / 10, child:
                      CachedNetworkImage(imageUrl: apod.url!, fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: _Ui.soft(context)))),
                    Positioned(top: 8, left: 8, child:
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(Ent.rPill)),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.rocket_launch_rounded, size: 11, color: Colors.white),
                          SizedBox(width: 4),
                          Text('NASA · Image du jour', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
                        ]))),
                  ]),
                  Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(apod.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    const SizedBox(height: 3),
                    Text(apod.explanation, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, height: 1.3, color: _Ui.grey(context))),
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

// ═══════════ APIs EXTERNES — Médias tendances ═══════════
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
          SizedBox(height: 200, child: ListView.separated(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final item = items[i];
              return Container(width: 124, decoration: _deco(c), clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(height: 140, child: item.imageUrl != null
                    ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover, width: double.infinity,
                        errorWidget: (_, __, ___) => Container(color: _Ui.soft(c), child: Icon(Icons.movie_outlined, size: 28, color: _Ui.grey(c))))
                    : Container(color: _Ui.soft(c), child: Center(child: Icon(
                        item.kind == HubMediaKind.book ? Icons.menu_book_rounded : Icons.tv_rounded,
                        size: 28, color: _Ui.grey(c))))),
                  Padding(padding: const EdgeInsets.all(7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _Ui.text(c), height: 1.2)),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(item.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9, color: _Ui.grey(c))),
                    ],
                  ])),
                ]),
              );
            },
          )),
        ]));
      },
    );
  }
}

// ═══════════ APIs EXTERNES — Recette du jour ═══════════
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
            GestureDetector(onTap: () => _openUrl(meal.ctaRoute),
              child: Container(padding: const EdgeInsets.all(10), decoration: _deco(context),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(imageUrl: meal.imageUrl ?? '', width: 84, height: 84, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(width: 84, height: 84, color: _Ui.soft(context),
                        child: Icon(Icons.restaurant_menu_rounded, size: 32, color: _Ui.grey(context))))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('RECETTE DU JOUR', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: const Color(0xFFE65100), letterSpacing: 0.8)),
                    const SizedBox(height: 3),
                    Text(meal.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _Ui.text(context))),
                    if (meal.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(meal.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: _Ui.grey(context))),
                    ],
                    const SizedBox(height: 6),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.play_circle_outline_rounded, size: 12, color: _Ui.text(context)),
                      const SizedBox(width: 3),
                      Text(meal.ctaLabel ?? 'Voir la recette', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _Ui.text(context))),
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
