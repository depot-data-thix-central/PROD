// lib/presentation/network/widgets/home_hub.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network_pro_home.dart' show Ent;
import 'post_card_parts.dart' show PcFullScreenVideoPlayer;

typedef HubItem = Map<String, dynamic>;

final homeFeaturedProvider = FutureProvider.autoDispose<List<HubItem>>((ref) async {
  final rows = await Supabase.instance.client
      .from('home_featured')
      .select()
      .order('created_at', ascending: false)
      .limit(60);
  return List<HubItem>.from(rows);
});

final hiddenHubProvider = StateProvider<Set<String>>((ref) => {});

const _meta = {
  'product': ('Vedettes THIX Market', 'Commander', Icons.shopping_bag_rounded),
  'news': ('À la une THIX Info', 'Lire l’article', Icons.article_rounded),
  'event': ('Événements et formations', 'Voir / Réserver', Icons.event_rounded),
  'opportunity': ('Opportunités', 'Saisir', Icons.work_rounded),
  'video': ('Vidéos THIX Media', 'Regarder', Icons.play_circle_rounded),
};

class HubSection extends ConsumerWidget {
  final String kind;
  final List<HubItem> items;
  final bool big;
  const HubSection({super.key, required this.kind, required this.items, this.big = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (title, cta, icon) = _meta[kind]!;
    final height = big ? 290.0 : 240.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(children: [
              Icon(icon, size: 18, color: Ent.green),
              const SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: Ent.textMain(context))),
            ]),
          ),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _HubCard(
                item: items[i],
                cta: cta,
                icon: icon,
                width: big ? MediaQuery.sizeOf(context).width - 56 : 210,
                imageHeight: big ? 160 : 110,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends ConsumerWidget {
  final HubItem item;
  final String cta;
  final IconData icon;
  final double width, imageHeight;
  const _HubCard({
    required this.item,
    required this.cta,
    required this.icon,
    required this.width,
    required this.imageHeight,
  });

  String? get _badge {
    final now = DateTime.now();
    final date = DateTime.tryParse('${item['event_date']}');
    if (date != null) {
      final d = DateUtils.dateOnly(date.toLocal()).difference(DateUtils.dateOnly(now)).inDays;
      if (d >= 0) return d == 0 ? 'Aujourd’hui' : 'J-$d';
    }
    final created = DateTime.tryParse('${item['created_at']}');
    if (created != null && now.difference(created).inHours < 24) return 'Nouveau';
    return null;
  }

  void _open(BuildContext context) {
    final video = item['video_url'] as String?;
    if (video != null && video.isNotEmpty) {
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PcFullScreenVideoPlayer(videoUrl: video)));
      return;
    }
    final route = item['route'] as String?;
    if (route != null && route.isNotEmpty) context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = item['image_url'] as String? ?? '';
    final badge = _badge;
    final placeholder = ColoredBox(
        color: Ent.greenPale, child: Center(child: Icon(icon, color: Ent.greenDeep, size: 30)));

    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        width: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Ent.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                image.isEmpty
                    ? placeholder
                    : CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => placeholder,
                      ),
                if (badge != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Chip(
                      label: Text(badge, style: const TextStyle(fontSize: 10, color: Colors.white)),
                      backgroundColor: Ent.greenDeep,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${item['title'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Ent.textMain(context))),
                    Text('${item['subtitle'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: Ent.textSecondary(context))),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _open(context),
                          style: FilledButton.styleFrom(
                              backgroundColor: Ent.green,
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact),
                          child: Text(cta, maxLines: 1, style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                      PopupMenuButton<String>(
                        iconSize: 18,
                        onSelected: (v) {
                          if (v == 'hide') {
                            ref.read(hiddenHubProvider.notifier).update((s) => {...s, '${item['id']}'});
                          } else {
                            Clipboard.setData(ClipboardData(text: 'https://thix.id${item['route'] ?? ''}'));
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'copy', child: Text('Copier le lien')),
                          PopupMenuItem(value: 'hide', child: Text('Pas intéressé')),
                        ],
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
