// lib/presentation/mon_pays/africa/africa_widgets.dart
//
// AFRICA DÉCOUVERTE — Widgets : animations, hero de marque, lecteur vidéo,
// détail, sélecteur de pays.

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'africa_core.dart';

// ============================================================================
// ANIMATIONS
// ============================================================================
class PatternPainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  PatternPainter(this.anim, this.color) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    const step = 30.0;
    const r = 9.0;
    final shift = (anim.value * step * 3) % step;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    var row = 0;
    for (double y = -step; y < size.height + step; y += step) {
      final offset = row.isOdd ? step / 2 : 0.0;
      for (double x = -step * 2; x < size.width + step; x += step) {
        final cx = x + offset + shift;
        final path = Path()
          ..moveTo(cx, y - r)
          ..lineTo(cx + r, y)
          ..lineTo(cx, y + r)
          ..lineTo(cx - r, y)
          ..close();
        canvas.drawPath(path, paint);
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant PatternPainter old) => old.color != color;
}

class KenBurns extends StatefulWidget {
  final Widget child;
  const KenBurns({super.key, required this.child});

  @override
  State<KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<KenBurns> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 16))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.scale(
        scale: 1.0 + 0.10 * Curves.easeInOut.transform(_c.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class Reveal extends StatefulWidget {
  final int index;
  final Widget child;
  const Reveal({super.key, required this.index, required this.child});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: 80 * widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

class Ticker extends StatefulWidget {
  final List<String> texts;
  final Color starColor;
  const Ticker({super.key, required this.texts, this.starColor = Af.gold});

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> {
  final ScrollController _c = ScrollController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 32), (_) {
      if (_c.hasClients) _c.jumpTo(_c.offset + 0.9);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = widget.texts;
    if (texts.isEmpty) return const SizedBox.shrink();
    return ListView.builder(
      controller: _c,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (_, i) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, size: 11, color: widget.starColor),
              const SizedBox(width: 8),
              Text(
                texts[i % texts.length].toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnimatedStat extends StatelessWidget {
  final double value;
  final int decimals;
  final String suffix;
  final String label;
  final Color color;
  const AnimatedStat({
    super.key,
    required this.value,
    required this.decimals,
    required this.suffix,
    required this.label,
    this.color = Af.gold,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: value),
          duration: const Duration(milliseconds: 1600),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${v.toStringAsFixed(decimals)}$suffix',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// HERO DE MARQUE (accueil Afrique, quand aucune bannière n'est publiée)
// ============================================================================
class BrandHero extends StatefulWidget {
  final Animation<double> anim;
  final bool isAdmin;
  final void Function(String code) onSelect;
  final VoidCallback onAdmin;
  const BrandHero({
    super.key,
    required this.anim,
    required this.isAdmin,
    required this.onSelect,
    required this.onAdmin,
  });

  @override
  State<BrandHero> createState() => _BrandHeroState();
}

class _BrandHeroState extends State<BrandHero> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted) setState(() => _i = (_i + 1) % kCountries.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = kCountries[(_i * 7) % kCountries.length];
    final th = themeFor(c.code, const {});

    return ClipRRect(
      borderRadius: BorderRadius.circular(ThixPolicy.rLg),
      child: Container(
        height: 215,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Af.green, Af.night],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 900),
              color: th.primary.withOpacity(0.38),
            ),
            CustomPaint(painter: PatternPainter(widget.anim, Colors.white.withOpacity(0.08))),
            Positioned(
              right: -30,
              top: -30,
              child: Transform.rotate(
                angle: 0.6,
                child: Container(width: 230, height: 30, color: Af.red.withOpacity(0.32)),
              ),
            ),
            Positioned(
              right: 14,
              top: 14,
              child: InkWell(
                onTap: () => widget.onSelect(c.code),
                borderRadius: BorderRadius.circular(18),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: a, child: child),
                  ),
                  child: Container(
                    key: ValueKey(c.code),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.28),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: th.accent.withOpacity(0.7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(c.flag, style: const TextStyle(fontSize: 30)),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              c.capital,
                              style: TextStyle(color: th.accent, fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'AFRICA DÉCOUVERTE',
                    style: TextStyle(
                      color: Af.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Un continent.\n54 nations.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.isAdmin
                        ? 'Publiez une bannière avec le bouton « Publier ».'
                        : 'Explorez les pays, leurs cultures, leurs figures et leur histoire.',
                    style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// AVATAR (figure / autorité / citoyen)
// ============================================================================
class ProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double radius;
  final CountryTheme theme;
  const ProfileAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.radius,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final hasImg = (imageUrl ?? '').startsWith('http');
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [theme.accent, theme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: theme.primary,
        backgroundImage: hasImg ? CachedNetworkImageProvider(imageUrl!) : null,
        child: hasImg
            ? null
            : Text(
                initialsOf(name),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: radius * 0.6,
                ),
              ),
      ),
    );
  }
}

// ============================================================================
// LECTEUR VIDÉO
// ============================================================================
class InlineVideoPlayer extends StatefulWidget {
  final String url;
  final String? posterUrl;
  const InlineVideoPlayer({super.key, required this.url, this.posterUrl});

  @override
  State<InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<InlineVideoPlayer> {
  VideoPlayerController? _ctrl;
  bool _ready = false;
  bool _error = false;
  bool _muted = false;

  bool get _isYouTube => youtubeId(widget.url) != null;

  @override
  void initState() {
    super.initState();
    if (!_isYouTube) _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      _ctrl = ctrl;
      await ctrl.initialize();
      await ctrl.setLooping(true);
      if (mounted) {
        setState(() => _ready = true);
        ctrl.play();
      }
    } catch (e) {
      debugPrint('[Video] init failed: $e');
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _openExternal() async {
    final uri = Uri.parse(widget.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isYouTube) {
      final thumb = widget.posterUrl ??
          'https://img.youtube.com/vi/${youtubeId(widget.url)}/hqdefault.jpg';
      return ClipRRect(
        borderRadius: BorderRadius.circular(ThixPolicy.rMd),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(imageUrl: thumb, fit: BoxFit.cover),
              Container(color: Colors.black38),
              Center(
                child: InkWell(
                  onTap: _openExternal,
                  borderRadius: BorderRadius.circular(40),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Af.red,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 12)],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error) {
      return Container(
        height: 180,
        decoration: BoxDecoration(color: Af.night, borderRadius: BorderRadius.circular(ThixPolicy.rMd)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_rounded, color: Af.gold, size: 34),
              const SizedBox(height: 8),
              const Text('Lecture intégrée indisponible',
                  style: TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _openExternal,
                child: const Text('Ouvrir la vidéo', style: TextStyle(color: Af.gold)),
              ),
            ],
          ),
        ),
      );
    }

    if (!_ready || _ctrl == null) {
      return Container(
        height: 180,
        decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(ThixPolicy.rMd)),
        child: const Center(child: CircularProgressIndicator(color: Af.gold)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(ThixPolicy.rMd),
      child: AspectRatio(
        aspectRatio: _ctrl!.value.aspectRatio == 0 ? 16 / 9 : _ctrl!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(_ctrl!),
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() {
                  _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play();
                }),
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _ctrl!.value.isPlaying ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: Icon(
                        _ctrl!.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            VideoProgressIndicator(
              _ctrl!,
              allowScrubbing: true,
              colors: const VideoProgressColors(
                playedColor: Af.gold,
                bufferedColor: Colors.white38,
                backgroundColor: Colors.white12,
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton(
                onPressed: () => setState(() {
                  _muted = !_muted;
                  _ctrl!.setVolume(_muted ? 0 : 1);
                }),
                icon: Icon(
                  _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FEUILLE DÉTAIL
// ============================================================================
const Set<String> _kPersonKinds = {'figure', 'authority', 'citizen', 'historical'};

class ItemDetailSheet extends StatelessWidget {
  final AfricaItem item;
  final CountryTheme theme;
  final void Function(String code) onOpenCountry;
  const ItemDetailSheet({
    super.key,
    required this.item,
    required this.theme,
    required this.onOpenCountry,
  });

  @override
  Widget build(BuildContext context) {
    final c = countryByCode(item.countryCode);
    final isPerson = _kPersonKinds.contains(item.kind);
    final photos = item.allPhotos;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      decoration: const BoxDecoration(
        color: ThixPolicy.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: ThixPolicy.border, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              if (item.hasVideo) ...[
                InlineVideoPlayer(url: item.videoUrl!, posterUrl: item.thumbnailUrl),
                const SizedBox(height: 14),
              ] else if (isPerson)
                ProfileAvatar(imageUrl: item.imageUrl, name: item.title, radius: 48, theme: theme)
              else if (photos.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                  child: SizedBox(
                    height: 190,
                    child: PageView.builder(
                      itemCount: photos.length,
                      itemBuilder: (_, i) => CachedNetworkImage(
                        imageUrl: photos[i],
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: theme.accent.withOpacity(0.2), shape: BoxShape.circle),
                  child: Icon(iconForTag(item.tag), size: 34, color: theme.primary),
                ),
              if (photos.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.photo_library_rounded, size: 14, color: ThixPolicy.textMuted),
                    const SizedBox(width: 4),
                    Text('${photos.length} photos', style: ThixPolicy.microStyle),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              if (item.tag != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: theme.accent, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    item.tag!.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: theme.onAccent,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                item.title,
                textAlign: TextAlign.center,
                style: ThixPolicy.h2Style.copyWith(color: ThixPolicy.inkDeep, fontWeight: FontWeight.w900),
              ),
              if (item.subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  item.subtitle!,
                  textAlign: TextAlign.center,
                  style: ThixPolicy.captionStyle.copyWith(color: ThixPolicy.textSecondary),
                ),
              ],
              if (c != null) ...[
                const SizedBox(height: 10),
                Text(
                  '${c.flag}  ${c.name}',
                  style: ThixPolicy.captionStyle.copyWith(
                    color: ThixPolicy.inkDeep,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              if (item.body != null) ...[
                const SizedBox(height: 14),
                Text(
                  item.body!,
                  textAlign: TextAlign.center,
                  style: ThixPolicy.bodyStyle.copyWith(height: 1.5),
                ),
              ],
              if (c != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onOpenCountry(c.code);
                    },
                    icon: Text(c.flag, style: const TextStyle(fontSize: 16)),
                    label: Text('Découvrir ${c.name}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ThixPolicy.rFull)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SÉLECTEUR DE PAYS
// ============================================================================
class CountryPickerSheet extends StatefulWidget {
  final String? selected;
  const CountryPickerSheet({super.key, required this.selected});

  @override
  State<CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<CountryPickerSheet> {
  String _query = '';
  String _region = 'Tous';

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâä]'), 'a')
      .replaceAll(RegExp('[îï]'), 'i')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll(RegExp('[ùûü]'), 'u')
      .replaceAll('ç', 'c');

  @override
  Widget build(BuildContext context) {
    final q = _norm(_query.trim());
    final list = kCountries.where((c) {
      final okRegion = _region == 'Tous' || c.region == _region;
      final okQuery = q.isEmpty || _norm(c.name).contains(q) || _norm(c.capital).contains(q);
      return okRegion && okQuery;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: ThixPolicy.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: ThixPolicy.border, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un pays ou une capitale…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: ThixPolicy.surfaceSoft,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final r in kRegions)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(r),
                          selected: _region == r,
                          selectedColor: Af.green,
                          labelStyle: TextStyle(
                            color: _region == r ? Colors.white : ThixPolicy.inkDeep,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _region = r),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  children: [
                    ListTile(
                      leading: const Text('🌍', style: TextStyle(fontSize: 26)),
                      title: Text('Toute l’Afrique',
                          style: ThixPolicy.titleStyle.copyWith(fontWeight: FontWeight.w900)),
                      subtitle: const Text('Vue panafricaine'),
                      trailing: widget.selected == null
                          ? const Icon(Icons.check_circle_rounded, color: Af.green)
                          : null,
                      onTap: () => Navigator.pop(context, ''),
                    ),
                    const Divider(height: 1),
                    for (final c in list)
                      ListTile(
                        leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                        title: Text(c.name, style: ThixPolicy.bodyStyle.copyWith(fontWeight: FontWeight.w800)),
                        subtitle: Text('${c.capital} • ${c.region}'),
                        trailing: widget.selected == c.code
                            ? const Icon(Icons.check_circle_rounded, color: Af.green)
                            : null,
                        onTap: () => Navigator.pop(context, c.code),
                      ),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('Aucun pays trouvé')),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
