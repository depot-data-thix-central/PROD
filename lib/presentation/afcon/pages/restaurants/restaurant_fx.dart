// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/restaurants/restaurant_fx.dart
// ✨ Animations : pluie d'emojis · bandeau défilant · anneaux rotatifs ·
//    reflets · rebond · tremblement · flottement · compteurs · boutons admin
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hotels/hotel_repository.dart' show isAdminProvider;
import '../hotels/hotel_ui.dart';
import 'restaurant_repository.dart';
import 'restaurant_ui.dart';

// ─── Apparition échelonnée avec rebond ───
class RxReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Offset from;
  const RxReveal({super.key, required this.child, this.index = 0, this.from = const Offset(0, 30)});
  @override
  State<RxReveal> createState() => _RxRevealState();
}

class _RxRevealState extends State<RxReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
  late final Animation<double> _f = CurvedAnimation(parent: _c, curve: const Interval(0, 0.55, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 80 * widget.index.clamp(0, 10)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final v = _a.value;
        return Opacity(
          opacity: _f.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(widget.from.dx * (1 - v), widget.from.dy * (1 - v)),
            child: Transform.scale(scale: 0.9 + 0.1 * v, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ─── Pression « élastique » ───
class RxPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const RxPress({super.key, required this.child, this.onTap});
  @override
  State<RxPress> createState() => _RxPressState();
}

class _RxPressState extends State<RxPress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.93 : 1,
        duration: Duration(milliseconds: _down ? 110 : 420),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

// ─── Flottement continu ───
class RxFloat extends StatefulWidget {
  final Widget child;
  final double amplitude;
  const RxFloat({super.key, required this.child, this.amplitude = 5});
  @override
  State<RxFloat> createState() => _RxFloatState();
}

class _RxFloatState extends State<RxFloat> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (_, child) => Transform.translate(offset: Offset(0, -widget.amplitude * _t.value), child: child),
      child: widget.child,
    );
  }
}

// ─── Tremblement périodique (badge « Spécial ») ───
class RxWiggle extends StatefulWidget {
  final Widget child;
  const RxWiggle({super.key, required this.child});
  @override
  State<RxWiggle> createState() => _RxWiggleState();
}

class _RxWiggleState extends State<RxWiggle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final p = _c.value;
        final a = p < 0.35 ? math.sin(p / 0.35 * math.pi * 4) * 0.16 : 0.0;
        final s = p < 0.35 ? 1 + 0.06 * math.sin(p / 0.35 * math.pi) : 1.0;
        return Transform.rotate(angle: a, child: Transform.scale(scale: s, child: child));
      },
      child: widget.child,
    );
  }
}

// ─── Reflet qui traverse (promos) ───
class RxShimmer extends StatefulWidget {
  final Widget child;
  const RxShimmer({super.key, required this.child});
  @override
  State<RxShimmer> createState() => _RxShimmerState();
}

class _RxShimmerState extends State<RxShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment(_c.value * 4 - 2, -0.3),
          end: Alignment(_c.value * 4 - 1, 0.3),
          colors: [Colors.white.withOpacity(0), Colors.white.withOpacity(0.7), Colors.white.withOpacity(0)],
        ).createShader(r),
        child: child,
      ),
      child: widget.child,
    );
  }
}

// ─── Anneau dégradé qui tourne autour d'un cercle ───
class RxSpinRing extends StatefulWidget {
  final double size;
  final Widget child;
  final double thickness;
  final bool active;
  final List<Color> colors;
  const RxSpinRing({
    super.key,
    required this.size,
    required this.child,
    this.thickness = 3.5,
    this.active = true,
    this.colors = const [HC.green, HC.yellow, HC.red, HC.orange, HC.green],
  });
  @override
  State<RxSpinRing> createState() => _RxSpinRingState();
}

class _RxSpinRingState extends State<RxSpinRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final inner = s - widget.thickness * 2;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RotationTransition(
            turns: _c,
            child: Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.active
                    ? SweepGradient(colors: widget.colors)
                    : LinearGradient(colors: [HC.green.withOpacity(0.2), HC.green.withOpacity(0.2)]),
              ),
            ),
          ),
          Container(
            width: inner,
            height: inner,
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
            child: ClipOval(child: widget.child),
          ),
        ],
      ),
    );
  }
}

// ─── Pluie d'emojis gourmands ───
class _P {
  final String emoji;
  final double x, phase, size, sway;
  final int k;
  const _P(this.emoji, this.x, this.phase, this.size, this.sway, this.k);
}

class RxEmojiRain extends StatefulWidget {
  final List<String> emojis;
  final int count;
  final double minSize, maxSize;
  const RxEmojiRain({super.key, required this.emojis, this.count = 14, this.minSize = 16, this.maxSize = 30});
  @override
  State<RxEmojiRain> createState() => _RxEmojiRainState();
}

class _RxEmojiRainState extends State<RxEmojiRain> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  late final List<_P> _ps = List.generate(widget.count, (i) {
    final r = math.Random(i * 31 + 7);
    return _P(
      widget.emojis[i % widget.emojis.length],
      r.nextDouble(),
      r.nextDouble(),
      widget.minSize + r.nextDouble() * (widget.maxSize - widget.minSize),
      6 + r.nextDouble() * 14,
      1 + i % 3,
    );
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _one(_P p, BoxConstraints box) {
    final f = (_c.value * p.k + p.phase) % 1.0;
    final y = box.maxHeight * (1.05 - f * 1.2);
    final o = math.sin(f * math.pi);
    final x = p.x * box.maxWidth + math.sin((f * 2 + p.phase) * math.pi * 2) * p.sway;
    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: (o * 0.85).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: math.sin(f * math.pi * 2 + p.phase * 6) * 0.5,
          child: Text(p.emoji, style: TextStyle(fontSize: p.size)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (_, box) => AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Stack(children: [for (final p in _ps) _one(p, box)]),
        ),
      ),
    );
  }
}

// ─── Bandeau défilant infini ───
class RxMarquee extends StatefulWidget {
  final List<Widget> items;
  final double itemWidth, height;
  final Duration duration;
  const RxMarquee({super.key, required this.items, this.itemWidth = 170, this.height = 38, this.duration = const Duration(seconds: 24)});
  @override
  State<RxMarquee> createState() => _RxMarqueeState();
}

class _RxMarqueeState extends State<RxMarquee> with SingleTickerProviderStateMixin {
  final _sc = ScrollController();
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)
    ..addListener(() {
      if (_sc.hasClients) _sc.jumpTo(_c.value * widget.items.length * widget.itemWidth);
    })
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: ListView.builder(
        controller: _sc,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemExtent: widget.itemWidth,
        itemBuilder: (_, i) => widget.items[i % widget.items.length],
      ),
    );
  }
}

// ─── Compteur animé ───
class RxCountUp extends StatelessWidget {
  final num value;
  final TextStyle style;
  const RxCountUp({super.key, required this.value, required this.style});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.round()}', style: style),
    );
  }
}

// ─── Boutons ADMIN : ★ « À l'affiche » et ❤ « Les plus populaires » ───
// Visibles uniquement des admins ; verrouillés aussi côté base (triggers).
class RxFlags extends ConsumerWidget {
  final bool isDish, spotlight, popular;
  final String id;
  final double size;
  const RxFlags({
    super.key,
    required this.isDish,
    required this.id,
    required this.spotlight,
    required this.popular,
    this.size = 32,
  });

  Future<void> _set(BuildContext context, WidgetRef ref, String field, bool v, String msg) async {
    HapticFeedback.mediumImpact();
    try {
      await RestaurantRepo.setFlag(isDish, id, field, v);
      refreshRestaurants(ref);
      ref.invalidate(restaurantProvider);
      if (context.mounted) hSnack(context, msg);
    } catch (e) {
      if (context.mounted) hSnack(context, RL.of(context).t('err_generic', a: {'e': '$e'}));
    }
  }

  Widget _btn(IconData icon, bool on, Color c, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? c : Colors.white.withOpacity(0.92),
            border: Border.all(color: on ? Colors.white : c.withOpacity(0.5), width: 1.4),
            boxShadow: [BoxShadow(color: c.withOpacity(on ? 0.5 : 0.15), blurRadius: on ? 12 : 5)],
          ),
          child: Icon(icon, size: size * 0.58, color: on ? Colors.white : c),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider).valueOrNull ?? false;
    if (!isAdmin) return const SizedBox.shrink();
    final l = RL.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.star_rounded, spotlight, HC.yellow, l.t('tt_spot'),
            () => _set(context, ref, 'is_spotlight', !spotlight, l.t(spotlight ? 'flag_spot_off' : 'flag_spot_on'))),
        const SizedBox(width: 6),
        _btn(Icons.favorite_rounded, popular, HC.red, l.t('tt_pop'),
            () => _set(context, ref, 'is_popular', !popular, l.t(popular ? 'flag_pop_off' : 'flag_pop_on'))),
      ],
    );
  }
}
// ─── Animation de pulsation (Pulse) ───
class HPulse extends StatefulWidget {
  final Widget child;
  final bool fade;
  final Duration duration;

  const HPulse({
    super.key,
    required this.child,
    this.fade = false,
    this.duration = const Duration(milliseconds: 1200),
  });

  @override
  State<HPulse> createState() => _HPulseState();
}

class _HPulseState extends State<HPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat(reverse: true);

  late final Animation<double> _a = Tween<double>(begin: 0.4, end: 1.0).animate(
    CurvedAnimation(parent: _c, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.fade) {
      return FadeTransition(opacity: _a, child: widget.child);
    }
    return ScaleTransition(
      scale: Tween<double>(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _c, curve: Curves.easeInOut),
      ),
      child: widget.child,
    );
  }
}
