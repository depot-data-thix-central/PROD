// lib/presentation/mon_pays/africa/africa_hero.dart
//
// AFRICA DÉCOUVERTE v5.1 — Hero « THIX HUB » avec carte de l'Afrique (les
// bannières publiées par l'admin remplissent la carte) + carte pays.
// v5.1 : icônes et textes plus compacts.

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'africa_core.dart';
import 'africa_widgets.dart';

// ============================================================================
// SILHOUETTE DE L'AFRIQUE (stylisée)
// ============================================================================
const List<Offset> _kPts = [
  Offset(22, 12), Offset(30, 8), Offset(40, 9), Offset(48, 12), Offset(55, 10),
  Offset(62, 14), Offset(70, 12), Offset(78, 16), Offset(84, 22), Offset(88, 27),
  Offset(86, 35), Offset(82, 43), Offset(86, 51), Offset(91, 57), Offset(98, 60),
  Offset(94, 66), Offset(86, 70), Offset(80, 78), Offset(76, 86), Offset(72, 94),
  Offset(66, 100), Offset(56, 106), Offset(50, 108), Offset(44, 104), Offset(38, 96),
  Offset(34, 86), Offset(32, 76), Offset(34, 66), Offset(30, 60), Offset(24, 58),
  Offset(20, 56), Offset(14, 56), Offset(10, 50), Offset(8, 44), Offset(10, 36),
  Offset(14, 28), Offset(18, 20),
];

Path africaPath(Size s) {
  final sx = s.width / 100;
  final sy = s.height / 110;
  final n = _kPts.length;
  Offset o(int i) {
    final p = _kPts[i % n];
    return Offset(p.dx * sx, p.dy * sy);
  }

  final path = Path();
  final start = (o(0) + o(1)) / 2;
  path.moveTo(start.dx, start.dy);
  for (var i = 1; i <= n; i++) {
    final c = o(i);
    final e = (o(i) + o(i + 1)) / 2;
    path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
  }
  path.close();
  path.addOval(Rect.fromCenter(center: Offset(86 * sx, 86 * sy), width: 8 * sx, height: 20 * sy));
  return path;
}

class _AfricaClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => africaPath(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = africaPath(size);
    canvas.drawPath(
      path,
      Paint()
        ..color = Af.gold.withOpacity(0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      africaPath(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = Af.gold.withOpacity(0.95),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// CARTE
// ============================================================================
class AfricaMap extends StatefulWidget {
  final List<String> images;
  final Animation<double> anim;
  const AfricaMap({super.key, required this.images, required this.anim});

  @override
  State<AfricaMap> createState() => _AfricaMapState();
}

class _AfricaMapState extends State<AfricaMap> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted && widget.images.length > 1) {
        setState(() => _i = (_i + 1) % widget.images.length);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Widget _fill() {
    if (widget.images.isNotEmpty) {
      final url = widget.images[_i % widget.images.length];
      return KenBurns(
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFD36A), Color(0xFFF59E0B), Color(0xFFC2410C), Color(0xFF7C2D12)],
              stops: [0, 0.35, 0.7, 1],
            ),
          ),
        ),
        CustomPaint(painter: PatternPainter(widget.anim, Colors.white.withOpacity(0.18))),
        Align(
          alignment: const Alignment(0.2, -0.25),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.35),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 100 / 110,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _GlowPainter()),
          ClipPath(
            clipper: _AfricaClipper(),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: KeyedSubtree(key: ValueKey(_i), child: _fill()),
            ),
          ),
          CustomPaint(painter: _OutlinePainter()),
        ],
      ),
    );
  }
}

// ============================================================================
// EN-TÊTE HERO (THIX HUB / AFRIQUE DÉCOUVERTE)
// ============================================================================
class AfricaHeroHeader extends StatelessWidget {
  final Animation<double> anim;
  final List<String> images;
  final VoidCallback onSearch;
  final VoidCallback onCta;
  final VoidCallback? onBack;
  final Widget? adminButton;

  const AfricaHeroHeader({
    super.key,
    required this.anim,
    required this.images,
    required this.onSearch,
    required this.onCta,
    this.onBack,
    this.adminButton,
  });

  Widget _circle(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final top = mq.padding.top;

    return SizedBox(
      height: 430 + top,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Af.navy, Af.navyDeep],
                ),
              ),
              child: CustomPaint(painter: PatternPainter(anim, Colors.white.withOpacity(0.045))),
            ),
          ),
          Positioned(
            right: -w * 0.1,
            top: top + 78,
            width: w * 0.72,
            child: AfricaMap(images: images, anim: anim),
          ),
          Positioned(
            left: 8,
            right: 8,
            top: top + 6,
            child: Row(
              children: [
                if (onBack != null) _circle(Icons.arrow_back_rounded, onBack!),
                const SizedBox(width: 6),
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(colors: [Af.gold, Color(0xFF38BDF8)]),
                  ),
                  child: const Text('T',
                      style: TextStyle(color: Af.navyDeep, fontWeight: FontWeight.w900, fontSize: 19)),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('THIX HUB',
                          style: TextStyle(
                              color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.1)),
                      Text('Votre Hub, Votre Univers',
                          style: TextStyle(color: Colors.white70, fontSize: 9)),
                    ],
                  ),
                ),
                if (adminButton != null) adminButton!,
                _circle(Icons.search_rounded, onSearch),
              ],
            ),
          ),
          Positioned(
            left: 20,
            top: top + 104,
            right: w * 0.3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 4, height: 84, color: Af.gold),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('AFRIQUE',
                            style: TextStyle(
                                color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, height: 1.0)),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('DÉCOUVERTE',
                            style: TextStyle(
                                color: Af.gold, fontSize: 36, fontWeight: FontWeight.w900, height: 1.05)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            top: top + 214,
            child: const Text(
              'Explorez l’Afrique.\nDécouvrez ses peuples.\nComprenez ses nations.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.35,
                fontStyle: FontStyle.italic,
                fontFamily: 'serif',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Positioned(
            left: 20,
            bottom: 62,
            child: InkWell(
              onTap: onCta,
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFFD36A), Af.gold]),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: Af.gold.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.navigation_rounded, color: Af.navyDeep, size: 17),
                    SizedBox(width: 8),
                    Text("Découvrir l'Afrique",
                        style: TextStyle(color: Af.navyDeep, fontWeight: FontWeight.w900, fontSize: 14)),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: Af.navyDeep, size: 18),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 38,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: anim,
              builder: (_, __) {
                final active = (anim.value * 3).floor() % 3;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == active ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == active ? Af.gold : Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CARTE PAYS (hero du pays / de l'Afrique)
// ============================================================================
class HeroSlide {
  final String? imageUrl;
  final VoidCallback? onTap;
  const HeroSlide(this.imageUrl, {this.onTap});
}

class StatLine {
  final IconData icon;
  final String label;
  final String value;
  const StatLine(this.icon, this.label, this.value);
}

class CountryHeroCard extends StatefulWidget {
  final CountryTheme theme;
  final List<HeroSlide> slides;
  final Animation<double> anim;
  final String flag;
  final String title;
  final String motto;
  final String locationLabel;
  final String ctaLabel;
  final List<StatLine> stats;
  final VoidCallback onCta;

  const CountryHeroCard({
    super.key,
    required this.theme,
    required this.slides,
    required this.anim,
    required this.flag,
    required this.title,
    required this.motto,
    required this.locationLabel,
    required this.ctaLabel,
    required this.stats,
    required this.onCta,
  });

  @override
  State<CountryHeroCard> createState() => _CountryHeroCardState();
}

class _CountryHeroCardState extends State<CountryHeroCard> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && widget.slides.length > 1) {
        setState(() => _i = (_i + 1) % widget.slides.length);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Widget _background() {
    final th = widget.theme;
    final has = widget.slides.isNotEmpty;
    final url = has ? widget.slides[_i % widget.slides.length].imageUrl : null;
    if ((url ?? '').startsWith('http')) {
      return KenBurns(
        child: CachedNetworkImage(
          imageUrl: url!,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => _gradientBg(th),
        ),
      );
    }
    return _gradientBg(th);
  }

  Widget _gradientBg(CountryTheme th) {
    final hasEmblem = (th.emblemUrl ?? '').startsWith('http');
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [th.primary, th.night],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        CustomPaint(painter: PatternPainter(widget.anim, Colors.white.withOpacity(0.08))),
        Positioned(
          right: -40,
          top: -20,
          child: Transform.rotate(
            angle: 0.6,
            child: Container(width: 260, height: 34, color: th.accent.withOpacity(0.35)),
          ),
        ),
        Positioned(
          right: 24,
          top: 40,
          child: hasEmblem
              ? CachedNetworkImage(imageUrl: th.emblemUrl!, height: 90, fit: BoxFit.contain)
              : Opacity(opacity: 0.2, child: Text(widget.flag, style: const TextStyle(fontSize: 96))),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    final w = MediaQuery.of(context).size.width - 32;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 262,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 800),
              child: KeyedSubtree(key: ValueKey(_i), child: _background()),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.black.withOpacity(0.55), Colors.black.withOpacity(0.05)],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.55)],
                  stops: const [0.45, 1],
                ),
              ),
            ),
            if (widget.slides.isNotEmpty && widget.slides[_i % widget.slides.length].onTap != null)
              Positioned.fill(
                child: GestureDetector(onTap: widget.slides[_i % widget.slides.length].onTap),
              ),
            Positioned(
              left: 14,
              top: 12,
              child: Transform.rotate(
                angle: -0.08,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3))],
                  ),
                  child: Text(widget.flag, style: const TextStyle(fontSize: 40)),
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded, color: th.accent, size: 14),
                    const SizedBox(width: 4),
                    Text(widget.locationLabel,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5)),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 30,
              width: w * 0.52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, height: 1.05),
                    ),
                  ),
                  const SizedBox(height: 6),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(width: 3, color: th.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.motto,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.25),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: widget.onCta,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white, width: 1.5),
                        color: Colors.black.withOpacity(0.25),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 15),
                          const SizedBox(width: 5),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(widget.ctaLabel,
                                  maxLines: 1,
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 12,
              bottom: 30,
              width: 136,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    color: Colors.black.withOpacity(0.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.stats.length; i++) ...[
                          if (i > 0) const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(widget.stats[i].icon, color: th.accent, size: 14),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.stats[i].label,
                                        style: const TextStyle(color: Colors.white70, fontSize: 8.5)),
                                    Text(
                                      widget.stats[i].value,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                          height: 1.15),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.slides.length > 1)
              Positioned(
                left: 16,
                bottom: 10,
                child: Row(
                  children: List.generate(
                    widget.slides.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(right: 5),
                      width: i == _i ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _i ? th.accent : Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
