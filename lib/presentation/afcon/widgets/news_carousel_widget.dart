// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/widgets/news_carousel_widget.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🗞️ WIDGETS NEWS RÉUTILISABLES — CAN 2027
// ─ NewsCarouselWidget : carrousel auto-avançant, pause au toucher, dots animés
// ─ BreakingNewsTicker : bandeau flash défilant en continu
// ─ AfconNewsTile : ligne article avec like / bookmark live
// ─ NewsCategoryFilterBar : filtres + tri branchés sur le provider
// ─ Skeleton shimmer maison (zéro dépendance), pause en arrière-plan
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thix_id/presentation/afcon/pages/news/afcon_news_detail_page.dart';
import '../models/afcon_models.dart';
import '../pages/news/afcon_news_detail_page.dart';
import '../providers/afcon_news_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kBlue = Color(0xFF2E9BFF);
const Color _kViolet = Color(0xFF9333EA);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

Color _categoryColor(String? raw) {
  final c = (raw ?? '').toLowerCase();
  if (c.contains('flash') || c.contains('breaking')) return _kRed;
  if (c.contains('analyse') || c.contains('analysis') || c.contains('tactique')) return _kViolet;
  if (c.contains('stade') || c.contains('host')) return _kGreen;
  if (c.contains('official') || c.contains('caf')) return _kBlue;
  if (c.contains('player') || c.contains('joueur')) return _kGold;
  return _kGold;
}

String _categoryLabel(String? raw) {
  final c = (raw ?? '').toLowerCase();
  if (c.contains('flash') || c.contains('breaking')) return 'FLASH';
  if (c.contains('analyse') || c.contains('analysis') || c.contains('tactique')) return 'ANALYSE';
  if (c.contains('stade') || c.contains('host')) return 'PAYS HÔTE';
  if (c.contains('official') || c.contains('caf')) return 'OFFICIEL';
  if (c.contains('player') || c.contains('joueur')) return 'JOUEUR';
  if (c.contains('team') || c.contains('selection')) return 'SÉLECTION';
  return 'ACTUALITÉ';
}

String _relativeTime(DateTime date) {
  final d = DateTime.now().difference(date);
  if (d.inMinutes < 1) return 'à l\'instant';
  if (d.inMinutes < 60) return 'il y a ${d.inMinutes} min';
  if (d.inHours < 24) return 'il y a ${d.inHours} h';
  if (d.inDays < 7) return 'il y a ${d.inDays} j';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
}

String _compact(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

void _openArticle(BuildContext context, WidgetRef ref, AfconNews news) {
  HapticFeedback.lightImpact();
  ref.read(afconNewsProvider.notifier).markAsRead(news.id);
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => AfconNewsDetailPage(news: news)),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎠 CARROUSEL PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════

class NewsCarouselWidget extends ConsumerStatefulWidget {
  final double height;
  final bool autoPlay;

  const NewsCarouselWidget({
    super.key,
    this.height = 216,
    this.autoPlay = true,
  });

  @override
  ConsumerState<NewsCarouselWidget> createState() => _NewsCarouselWidgetState();
}

class _NewsCarouselWidgetState extends ConsumerState<NewsCarouselWidget>
    with WidgetsBindingObserver {
  late final PageController _controller;
  Timer? _autoTimer;
  Timer? _resumeTimer;
  int _index = 0;
  bool _userInteracting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = PageController(viewportFraction: 0.9);
    _startAuto();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoTimer?.cancel();
    _resumeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _autoTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _startAuto();
    }
  }

  void _startAuto() {
    _autoTimer?.cancel();
    if (!widget.autoPlay || _userInteracting) return;
    _autoTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || !_controller.hasClients) return;
      final items = ref.read(afconFeaturedNewsProvider).length;
      if (items <= 1) return;
      final next = (_index + 1) % items;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseForInteraction() {
    _userInteracting = true;
    _autoTimer?.cancel();
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 9), () {
      if (!mounted) return;
      _userInteracting = false;
      _startAuto();
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(afconFeaturedNewsProvider);
    final isLoading = ref.watch(afconNewsProvider.select((s) => s.isLoading));

    if (items.isEmpty) {
      return isLoading
          ? _CarouselSkeleton(height: widget.height)
          : _EmptyNewsBox(height: widget.height);
    }

    final safeIndex = _index.clamp(0, items.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: widget.height,
          child: Listener(
            onPointerDown: (_) => _pauseForInteraction(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n is ScrollStartNotification) _pauseForInteraction();
                return false;
              },
              child: PageView.builder(
                controller: _controller,
                itemCount: items.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => _CarouselCard(
                  news: items[i],
                  onTap: () => _openArticle(context, ref, items[i]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ...List.generate(items.length, (i) {
              final active = i == safeIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                margin: const EdgeInsets.only(right: 6),
                width: active ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? _kGold : Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
            const Spacer(),
            Text(
              '${safeIndex + 1} / ${items.length}',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

class _CarouselCard extends StatelessWidget {
  final AfconNews news;
  final VoidCallback onTap;

  const _CarouselCard({required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = _categoryColor(news.category);

    return Semantics(
      button: true,
      label: news.sanitizedTitle,
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: news.imageUrl ?? '',
                    fit: BoxFit.cover,
                    memCacheWidth: 900,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (_, __) => Container(color: _kSurface),
                    errorWidget: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [accent.withOpacity(0.45), _kCardBg],
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.sports_soccer, size: 56, color: Colors.white24),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.05),
                          _kDark.withOpacity(0.72),
                          _kDark.withOpacity(0.96),
                        ],
                        stops: const [0.25, 0.68, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    top: 12,
                    child: Row(
                      children: [
                        _CategoryPill(label: _categoryLabel(news.category), color: accent),
                        const Spacer(),
                        if (news.isBreakingNews)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: _kRed,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.bolt, color: Colors.white, size: 11),
                                SizedBox(width: 2),
                                Text('URGENT',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          news.sanitizedTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.schedule, size: 12, color: Colors.white54),
                            const SizedBox(width: 4),
                            Text(_relativeTime(news.publishedAt),
                                style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            const SizedBox(width: 12),
                            const Icon(Icons.menu_book, size: 12, color: _kGold),
                            const SizedBox(width: 4),
                            Text('${news.readingTimeMinutes} min',
                                style: const TextStyle(color: _kGold, fontSize: 11)),
                            const Spacer(),
                            const Icon(Icons.visibility, size: 12, color: Colors.white38),
                            const SizedBox(width: 4),
                            Text(_compact(news.viewsCount),
                                style: const TextStyle(color: Colors.white38, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final Color color;
  const _CategoryPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ⚡ BANDEAU FLASH DÉFILANT
// ═══════════════════════════════════════════════════════════════════════════

class BreakingNewsTicker extends ConsumerStatefulWidget {
  const BreakingNewsTicker({super.key});

  @override
  ConsumerState<BreakingNewsTicker> createState() => _BreakingNewsTickerState();
}

class _BreakingNewsTickerState extends ConsumerState<BreakingNewsTicker>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          _controller.forward(from: 0);
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _controller.stop();
    } else if (state == AppLifecycleState.resumed && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final breaking = ref.watch(afconBreakingNewsProvider);
    if (breaking.isEmpty) return const SizedBox.shrink();

    final text = breaking.map((n) => n.sanitizedTitle).join('   •   ');

    return Container(
      height: 40,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFE30613), Color(0xFF8E0410)]),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: const Row(
              children: [
                Icon(Icons.bolt, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text('FLASH',
                    style: TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Container(width: 1, height: 22, color: Colors.white24),
          Expanded(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final painter = TextPainter(
                      text: TextSpan(
                        text: text,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                    )..layout();
                    final travel = painter.width + constraints.maxWidth;
                    final dx = constraints.maxWidth - travel * _controller.value;
                    return ClipRect(
                      child: OverflowBox(
                        maxWidth: double.infinity,
                        alignment: Alignment.centerLeft,
                        child: Transform.translate(
                          offset: Offset(dx, 0),
                          child: Text(
                            text,
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          IconButton(
            iconSize: 16,
            splashRadius: 18,
            icon: const Icon(Icons.open_in_new, color: Colors.white),
            tooltip: 'Ouvrir le flash',
            onPressed: () => _openArticle(context, ref, breaking.first),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📰 LIGNE ARTICLE (like / bookmark live)
// ═══════════════════════════════════════════════════════════════════════════

class AfconNewsTile extends ConsumerWidget {
  final AfconNews news;
  final bool dense;

  const AfconNewsTile({super.key, required this.news, this.dense = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(afconNewsProvider);
    final notifier = ref.read(afconNewsProvider.notifier);
    final liked = state.isLiked(news.id);
    final saved = state.isBookmarked(news.id);
    final read = state.isRead(news.id);
    final accent = _categoryColor(news.category);
    final thumb = dense ? 68.0 : 88.0;

    return Semantics(
      button: true,
      label: '${news.sanitizedTitle}${read ? ", déjà lu" : ""}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openArticle(context, ref, news),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _kCardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: read ? Colors.white.withOpacity(0.05) : accent.withOpacity(0.22),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: thumb,
                    height: thumb,
                    child: CachedNetworkImage(
                      imageUrl: news.imageUrl ?? '',
                      fit: BoxFit.cover,
                      memCacheWidth: 220,
                      placeholder: (_, __) => Container(color: _kSurface),
                      errorWidget: (_, __, ___) => Container(
                        color: accent.withOpacity(0.2),
                        child: Icon(Icons.article, color: accent, size: 26),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _CategoryPill(label: _categoryLabel(news.category), color: accent),
                          const SizedBox(width: 6),
                          if (!read)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                  color: _kBlue, shape: BoxShape.circle),
                            ),
                          const Spacer(),
                          Text(_relativeTime(news.publishedAt),
                              style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        news.sanitizedTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: read ? Colors.white70 : Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _TileAction(
                            icon: liked ? Icons.favorite : Icons.favorite_border,
                            label: _compact(state.likesOf(news)),
                            color: liked ? _kRed : Colors.white38,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.toggleLike(news.id);
                            },
                          ),
                          const SizedBox(width: 14),
                          _TileAction(
                            icon: saved ? Icons.bookmark : Icons.bookmark_border,
                            label: saved ? 'Sauvé' : 'Sauver',
                            color: saved ? _kGold : Colors.white38,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.toggleBookmark(news.id);
                            },
                          ),
                          const Spacer(),
                          const Icon(Icons.menu_book, size: 11, color: Colors.white24),
                          const SizedBox(width: 3),
                          Text('${news.readingTimeMinutes} min',
                              style: const TextStyle(color: Colors.white24, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TileAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _TileAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🎛️ BARRE DE FILTRES + TRI
// ═══════════════════════════════════════════════════════════════════════════

class NewsCategoryFilterBar extends ConsumerWidget {
  const NewsCategoryFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(afconNewsProvider);
    final notifier = ref.read(afconNewsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: AfconNewsCategory.values.map((c) {
              final active = state.category == c;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.setCategory(c);
                  },
                  borderRadius: BorderRadius.circular(17),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? _kGold : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: active ? _kGold : Colors.white24),
                    ),
                    child: Text(
                      '${c.emoji}  ${c.label}',
                      style: TextStyle(
                        color: active ? Colors.black : Colors.white70,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Trier :',
                style: TextStyle(color: Colors.white38, fontSize: 11)),
            const SizedBox(width: 8),
            ...AfconNewsSort.values.map((s) {
              final active = state.sort == s;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.setSort(s);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: active ? _kBlue.withOpacity(0.18) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: active ? _kBlue : Colors.white.withOpacity(0.12)),
                    ),
                    child: Text(
                      s.label,
                      style: TextStyle(
                        color: active ? _kBlue : Colors.white54,
                        fontSize: 11,
                        fontWeight: active ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }),
            const Spacer(),
            if (state.isOffline)
              const Tooltip(
                message: 'Contenu local — synchronisation différée',
                child: Icon(Icons.cloud_off, size: 14, color: Colors.white38),
              ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 SKELETON / EMPTY
// ═══════════════════════════════════════════════════════════════════════════

class _ShimmerBox extends StatefulWidget {
  final double height;
  final double radius;
  const _ShimmerBox({required this.height, this.radius = 14});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + _c.value * 2, -0.3),
            end: Alignment(1 + _c.value * 2, 0.3),
            colors: const [_kCardBg, _kSurface, _kCardBg],
            stops: const [0.1, 0.5, 0.9],
          ),
        ),
      ),
    );
  }
}

class _CarouselSkeleton extends StatelessWidget {
  final double height;
  const _CarouselSkeleton({required this.height});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ShimmerBox(height: height, radius: 18),
        const SizedBox(height: 12),
        Row(
          children: List.generate(
            4,
            (i) => Container(
              margin: const EdgeInsets.only(right: 6),
              width: i == 0 ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyNewsBox extends StatelessWidget {
  final double height;
  const _EmptyNewsBox({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.newspaper, size: 44, color: Colors.white24),
            SizedBox(height: 10),
            Text('Aucune actualité pour ce filtre',
                style: TextStyle(color: Colors.white54, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
