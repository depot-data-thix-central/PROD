// lib/presentation/network/widgets/mix/mix_bands.dart
// Bandes horizontales du mix : Reels (milieu de flux, avec THIX Dia), Carrousels,
// Suggestions compactes, Météo, Sondages professionnels temps réel.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/models/network_post.dart';
import 'package:thix_id/models/network_connection.dart';
import 'package:thix_id/models/hub_mix_item.dart';
import 'package:thix_id/features/network/presentation/providers/hub_mix_providers.dart';
// show : évite le conflit avec la mini-classe Ent locale de post_card_parts.dart
import '../post_card_parts.dart'
    show pcPlainText, pcCount, PcVideoThumbTile, PcFullScreenVideoPlayer;
import '../../ent_kit.dart';
import 'mix_cards.dart';
import 'weather_location_sheet.dart';

class MixBandHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;
  const MixBandHeader({super.key, required this.title, required this.icon, required this.color, this.onSeeAll, this.seeAllLabel = 'Tout voir'});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
    child: Row(children: [
      Container(padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, size: 13, color: color)),
      const SizedBox(width: 7),
      Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Ent.textMain(context), letterSpacing: -0.2))),
      if (onSeeAll != null)
        GestureDetector(onTap: onSeeAll,
          child: Text(seeAllLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Ent.green, decoration: TextDecoration.underline))),
    ]),
  );
}

// ─── REELS au milieu du flux (posts vidéo + vidéos récentes THIX Dia) ───
class MixReelsBand extends StatelessWidget {
  final List<NetworkPost> posts;
  final List<HubMixItem> thidia;
  final int offset;
  const MixReelsBand({super.key, required this.posts, required this.thidia, this.offset = 0});

  @override
  Widget build(BuildContext context) {
    final tiles = <({String url, String? cover, String caption, String stat, bool dia})>[];
    final seen = <String>{};
    for (final p in posts.where((p) => p.hasVideos && p.videoUrls.isNotEmpty)) {
      final u = p.videoUrls.first;
      if (seen.add(u)) {
        tiles.add((url: u, cover: null, caption: pcPlainText(p.content).split('\n').first, stat: pcCount(p.likesCount), dia: false));
      }
    }
    for (final v in thidia) {
      final u = v.videoUrl ?? '';
      if (u.isNotEmpty && seen.add(u)) {
        tiles.add((url: u, cover: v.imageUrl, caption: v.title, stat: pcCount((v.meta['views'] as int?) ?? 0), dia: true));
      }
    }
    if (tiles.isEmpty) return const SizedBox.shrink();
    final slice = tiles.skip(offset).take(10).toList();
    if (slice.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixBandHeader(title: 'Reels · THIX Dia', icon: Icons.movie_filter_rounded, color: Ent.ink,
          onSeeAll: () => context.push('/thix-media')),
        SizedBox(height: 150, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: slice.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (c, i) {
            final t = slice[i];
            return GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PcFullScreenVideoPlayer(videoUrl: t.url))),
              child: Container(
                width: 94,
                decoration: BoxDecoration(color: Ent.ink, borderRadius: BorderRadius.circular(14),
                  boxShadow: Ent.shadow(Ent.ink, a: 0.18, blur: 10, y: 4)),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  if (t.dia && t.cover != null)
                    CachedNetworkImage(imageUrl: t.cover!, fit: BoxFit.cover, memCacheWidth: 240,
                      errorWidget: (_, __, ___) => Container(color: Ent.inkSoft))
                  else
                    PcVideoThumbTile(videoUrl: t.url, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PcFullScreenVideoPlayer(videoUrl: t.url)))),
                  Positioned(top: 5, left: 5, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: t.dia ? Ent.live : Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(6)),
                    child: Text(t.dia ? 'DIA' : 'REEL', style: const TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: 0.4)))),
                  Positioned(top: 5, right: 5, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(7)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(t.dia ? Icons.visibility_rounded : Icons.bolt_rounded, size: 9, color: Colors.white),
                      const SizedBox(width: 2),
                      Text(t.stat, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
                    ]))),
                  Positioned(left: 6, right: 6, bottom: 6, child: Text(
                    t.caption.isEmpty ? 'Reel' : t.caption, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.2,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)]))),
                ]),
              ),
            );
          },
        )),
      ]),
    );
  }
}

// ─── CARROUSEL horizontal (cartes moyennes pour aérer la lecture) ───
class MixCarouselBand extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<HubMixItem> items;
  final void Function(HubMixItem) onOpen;
  final String? seeAllRoute;
  const MixCarouselBand({super.key, required this.title, required this.icon, required this.color, required this.items, required this.onOpen, this.seeAllRoute});
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixBandHeader(title: title, icon: icon, color: color,
          onSeeAll: seeAllRoute == null ? null : () => context.push(seeAllRoute!)),
        SizedBox(height: 238, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) {
            final it = items[i];
            final urgency = it.urgencyLabel;
            return GestureDetector(
              onTap: () => onOpen(it),
              child: Container(
                width: 202,
                decoration: BoxDecoration(color: Ent.card(context), borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Ent.hairline(context)),
                  boxShadow: Ent.shadow(Ent.ink, a: 0.07, blur: 10, y: 3)),
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(height: 104, width: double.infinity, child: Stack(fit: StackFit.expand, children: [
                    if (it.imageUrl != null)
                      CachedNetworkImage(imageUrl: it.imageUrl!, fit: BoxFit.cover, memCacheWidth: 420,
                        errorWidget: (_, __, ___) => Container(color: Ent.surface(context)))
                    else
                      Container(color: color.withValues(alpha: 0.10), child: Icon(icon, size: 30, color: color)),
                    if (it.featured) const Positioned(left: 8, top: 8, child: MixRibbon()),
                    if (urgency != null) Positioned(right: 8, bottom: 8, child: MixUrgencyChip(label: urgency)),
                  ])),
                  Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    MixBadgeRow(badges: it.badges),
                    const SizedBox(height: 5),
                    Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.2)),
                    const SizedBox(height: 5),
                    if (it.price != null)
                      Text(it.price == 0 ? 'Gratuit' : mixMoney(it.price!, it.currency),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Ent.greenDeep))
                    else if (it.startsAt != null)
                      MixMetaChip(icon: Icons.event_rounded, text: mixDate(it.startsAt!)),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Ent.greenPale, borderRadius: BorderRadius.circular(Ent.rPill)),
                      child: Text(it.ctaLabel, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Ent.greenDeep)),
                    ),
                  ])),
                ]),
              ),
            );
          },
        )),
      ]),
    );
  }
}

// ─── PETITES CARTES SUGGESTIONS (preuve sociale + statut dispo) ───
class MixSuggestionsBand extends ConsumerWidget {
  final List<NetworkConnection> users;
  final void Function(NetworkConnection) onConnect;
  final void Function(String id) onOpenProfile;
  const MixSuggestionsBand({super.key, required this.users, required this.onConnect, required this.onOpenProfile});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (users.isEmpty) return const SizedBox.shrink();
    final extras = ref.watch(profileExtrasProvider(users.map((u) => u.id).join(','))).valueOrNull ?? const {};
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const MixBandHeader(title: 'Suggestions pour vous', icon: Icons.person_add_alt_1_rounded, color: Ent.green),
        SizedBox(height: 178, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (c, i) {
            final u = users[i];
            final ex = extras[u.id];
            final verified = ex?['is_verified'] == true;
            final avail = ex?['availability_status'] as String?;
            return GestureDetector(
              onTap: () => onOpenProfile(u.id),
              child: Container(
                width: 142, padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Ent.card(context), borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Ent.hairline(context))),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 46, height: 46,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Ent.green, width: 1.6)),
                    child: ClipOval(child: (u.avatar != null && u.avatar!.isNotEmpty)
                      ? CachedNetworkImage(imageUrl: u.avatar!, fit: BoxFit.cover, memCacheWidth: 120,
                          errorWidget: (_, __, ___) => Container(color: Ent.greenPale, child: const Icon(Icons.person_rounded, size: 22, color: Ent.greenDeep)))
                      : Container(color: Ent.greenPale, child: const Icon(Icons.person_rounded, size: 22, color: Ent.greenDeep)))),
                  const SizedBox(height: 5),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Flexible(child: Text(u.name.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Ent.textMain(context)))),
                    if (verified) const Padding(padding: EdgeInsets.only(left: 3), child: Icon(Icons.verified_rounded, size: 11, color: Ent.green)),
                  ]),
                  Text(u.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9, color: Ent.textSecondary(context))),
                  const SizedBox(height: 3),
                  if (u.mutualConnections > 0)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.people_outline_rounded, size: 10, color: Ent.green),
                      const SizedBox(width: 3),
                      Text('${u.mutualConnections} en commun', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: Ent.green)),
                    ])
                  else if (avail != null)
                    Text(mixAvailability(avail).label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: mixAvailability(avail).color)),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () { HapticFeedback.selectionClick(); onConnect(u); },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(gradient: Ent.brandGradient, borderRadius: BorderRadius.circular(Ent.rPill)),
                      child: const Text('Connecter', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                    ),
                  ),
                ]),
              ),
            );
          },
        )),
      ]),
    );
  }
}

// ─── MÉTÉO (discrète, Open-Meteo) ───
({IconData icon, String label}) mixWeatherInfo(int code) {
  if (code == 0) return (icon: Icons.wb_sunny_rounded, label: 'Ensoleillé');
  if (code <= 3) return (icon: Icons.wb_cloudy_rounded, label: 'Partiellement nuageux');
  if (code <= 48) return (icon: Icons.cloud_rounded, label: 'Brouillard');
  if (code <= 67) return (icon: Icons.grain_rounded, label: 'Pluie');
  if (code <= 77) return (icon: Icons.ac_unit_rounded, label: 'Neige');
  if (code <= 82) return (icon: Icons.grain_rounded, label: 'Averses');
  return (icon: Icons.flash_on_rounded, label: 'Orage');
}

class MixWeatherCard extends ConsumerWidget {
  const MixWeatherCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(weatherProvider);
    final spot = ref.watch(weatherLocationProvider).valueOrNull;
    if (spot == null) {
      return Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(height: 74, decoration: BoxDecoration(color: Ent.card(context), borderRadius: BorderRadius.circular(18)),
          child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Ent.green)))));
    }
    return async.when(
      loading: () => Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(height: 74, decoration: BoxDecoration(color: Ent.card(context), borderRadius: BorderRadius.circular(18)),
          child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Ent.green))))),
      error: (_, __) => const SizedBox.shrink(),
      data: (d) {
        final cur = Map<String, dynamic>.from(d['current'] as Map? ?? const {});
        final daily = Map<String, dynamic>.from(d['daily'] as Map? ?? const {});
        final temp = (cur['temperature_2m'] as num?)?.round();
        final code = (cur['weather_code'] as num?)?.toInt() ?? 0;
        final w = mixWeatherInfo(code);
        final tmax = (daily['temperature_2m_max'] as List? ?? const []).isNotEmpty ? (daily['temperature_2m_max'][0] as num).round() : null;
        final tmin = (daily['temperature_2m_min'] as List? ?? const []).isNotEmpty ? (daily['temperature_2m_min'][0] as num).round() : null;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Ent.ink, Ent.greenDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: Ent.shadow(Ent.greenDeep, a: 0.30, blur: 14, y: 5)),
            child: Row(children: [
              Icon(w.icon, size: 34, color: Ent.greenSoft),
              const SizedBox(width: 12),
              Text('$temp°', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, height: 1)),
              const SizedBox(width: 12),
              // ✅ Tap sur la ville → choisir sa ville (recherche mondiale)
              Expanded(child: GestureDetector(
                onTap: () => showWeatherLocationSheet(context),
                behavior: HitTestBehavior.opaque,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Flexible(child: Text(spot.city, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Colors.white))),
                    const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.edit_location_alt_outlined, size: 11, color: Colors.white54)),
                  ]),
                  Text('${w.label}${tmin != null && tmax != null ? ' · $tmin°/$tmax°' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.75))),
                  Text(spot.sourceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.5))),
                ]),
              )),
              GestureDetector(
                onTap: () async {
                  HapticFeedback.selectionClick();
                  final ok = await ref.read(weatherLocationProvider.notifier).useGps();
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      behavior: SnackBarBehavior.floating, backgroundColor: Ent.ink,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ent.rPill)),
                      content: const Text('GPS indisponible — touchez le nom de la ville pour la choisir')));
                  }
                },
                child: Container(width: Ent.hitMin, height: Ent.hitMin,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: const Icon(Icons.my_location_rounded, size: 16, color: Colors.white)),
              ),
            ]),
          ),
        );
      },
    );
  }
}

// ─── MINI-SONDAGES PROFESSIONNELS (résultats temps réel) ───
class MixPollCard extends ConsumerWidget {
  final HubMixItem item;
  const MixPollCard({super.key, required this.item});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final votes = ref.watch(pollVotesProvider(item.id)).valueOrNull ?? const <Map<String, dynamic>>[];
    final uid = Supabase.instance.client.auth.currentUser?.id;
    final counts = <String, int>{};
    String? mine;
    for (final v in votes) {
      final opt = '${v['option_id']}';
      counts[opt] = (counts[opt] ?? 0) + 1;
      if ('${v['user_id']}' == uid) mine = opt;
    }
    final total = votes.length;
    return MixCardShell(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MixCardHeader(item: item),
        const SizedBox(height: 9),
        Text(item.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Ent.textMain(context), height: 1.3)),
        const SizedBox(height: 10),
        ...item.pollOptions.map((opt) {
          final count = counts[opt.id] ?? 0;
          final frac = total == 0 ? 0.0 : count / total;
          final isMine = mine == opt.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: GestureDetector(
              onTap: () async {
                HapticFeedback.selectionClick();
                try { await ref.read(hubMixServiceProvider).votePoll(item.id, opt.id); }
                catch (e) { debugPrint('[Poll] vote: $e'); }
              },
              child: Container(
                height: 38,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: isMine ? Ent.green : Ent.hairline(context), width: isMine ? 1.4 : 1)),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  Align(alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(widthFactor: frac.clamp(0.0, 1.0),
                      child: AnimatedContainer(duration: const Duration(milliseconds: 350),
                        decoration: BoxDecoration(gradient: LinearGradient(colors: [
                          Ent.green.withValues(alpha: isMine ? 0.30 : 0.14),
                          Ent.greenSoft.withValues(alpha: isMine ? 0.30 : 0.14),
                        ]))))),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 11),
                    child: Row(children: [
                      if (isMine) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check_circle_rounded, size: 13, color: Ent.green)),
                      Expanded(child: Text(opt.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, fontWeight: isMine ? FontWeight.w900 : FontWeight.w600, color: Ent.textMain(context)))),
                      Text('${(frac * 100).round()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Ent.textSecondary(context))),
                    ])),
                ]),
              ),
            ),
          );
        }),
        Row(children: [
          const Icon(Icons.bolt_rounded, size: 11, color: Ent.green),
          const SizedBox(width: 3),
          Text('$total votes · Résultats en temps réel', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Ent.textSecondary(context))),
          const Spacer(),
          if (item.endsAt != null) MixMetaChip(icon: Icons.timer_outlined, text: 'Fin ${mixDate(item.endsAt!)}'),
        ]),
      ]),
    ));
  }
}
