// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/widgets/afcon_ui_kit.dart
// 🧱 Composants communs du hub CAN 2027 — design clair officiel
// Palette · langues (EN FR SW PT AR) · fond 3 pays · verre dépoli · hero banner
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../core/afcon_hero_settings.dart';

typedef AfcStrings = Map<String, Map<String, String>>;

class AfcColors {
  AfcColors._();
  static const green = Color(0xFF006B3F);
  static const greenDeep = Color(0xFF0B4D33);
  static const lime = Color(0xFF1FCF4A);
  static const yellow = Color(0xFFFFD500);
  static const red = Color(0xFFE5322D);
  static const orange = Color(0xFFFF8F1F);
  static const cyan = Color(0xFF19B9E8);
  static const text = Color(0xFF0B3B2B);
  static const muted = Color(0xFF4A6A5C);
  static const faint = Color(0xFF8AA196);
  static const glass = Color(0xB8FFFFFF);
  static const glassBorder = Color(0xE6FFFFFF);
  static const line = Color(0x1F006B3F);
}

// ───────────────────────────── LANGUES ─────────────────────────────

const _kHosts = <String, List<String>>{
  'en': ['Nairobi · Kenya', 'Dar es Salaam · Tanzania', 'Kampala · Uganda'],
  'fr': ['Nairobi · Kenya', 'Dar es Salaam · Tanzanie', 'Kampala · Ouganda'],
  'sw': ['Nairobi · Kenya', 'Dar es Salaam · Tanzania', 'Kampala · Uganda'],
  'pt': ['Nairobi · Quénia', 'Dar es Salaam · Tanzânia', 'Kampala · Uganda'],
  'ar': ['نيروبي · كينيا', 'دار السلام · تنزانيا', 'كمبالا · أوغندا'],
};

const _kHostsLine = <String, String>{
  'en': 'Kenya · Tanzania · Uganda',
  'fr': 'Kenya · Tanzanie · Ouganda',
  'sw': 'Kenya · Tanzania · Uganda',
  'pt': 'Quénia · Tanzânia · Uganda',
  'ar': 'كينيا · تنزانيا · أوغندا',
};

class AfcLang {
  final String code;
  final String localeTag;
  const AfcLang._(this.code, this.localeTag);

  static const supported = {'en', 'fr', 'sw', 'pt', 'ar'};

  /// Langue de l'app (= langue du système si « Par défaut du système »).
  factory AfcLang.of(BuildContext context) {
    final loc = Localizations.localeOf(context);
    final code = supported.contains(loc.languageCode) ? loc.languageCode : 'en';
    return AfcLang._(code, loc.toString());
  }

  bool get isRtl => code == 'ar';
  TextDirection get dir => isRtl ? TextDirection.rtl : TextDirection.ltr;
  List<String> get hosts => _kHosts[code]!;
  String get hostsLine => _kHostsLine[code]!;

  String tr(AfcStrings table, String key, {Map<String, String> args = const {}}) {
    var v = table[code]?[key] ?? table['en']?[key] ?? key;
    args.forEach((k, val) => v = v.replaceAll('{$k}', val));
    return v;
  }

  String date(String pattern, DateTime d) {
    for (final loc in [localeTag, code]) {
      try {
        return DateFormat(pattern, loc).format(d);
      } catch (_) {}
    }
    return DateFormat(pattern).format(d);
  }
}

// ───────────────────────────── FOND 3 PAYS ─────────────────────────────

class AfcPageBackground extends StatelessWidget {
  const AfcPageBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _TriNationPainter(), size: Size.infinite)));
  }
}

class _TriNationPainter extends CustomPainter {
  const _TriNationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final haze = Rect.fromLTWH(0, 0, w, h * 0.45);
    canvas.drawRect(
      haze,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AfcColors.green.withOpacity(0.08), Colors.white.withOpacity(0)]).createShader(haze),
    );

    // 🇰🇪 Kenya — bouclier masaï
    canvas.save();
    canvas.translate(w * 0.92, h * 0.12);
    canvas.rotate(-0.45);
    final shield = Rect.fromCenter(center: Offset.zero, width: w * 0.66, height: h * 0.20);
    canvas.drawOval(shield, Paint()..color = AfcColors.red.withOpacity(0.11));
    canvas.drawOval(shield.deflate(w * 0.045), Paint()..color = AfcColors.green.withOpacity(0.10));
    canvas.drawOval(shield.deflate(w * 0.11), Paint()..color = Colors.white.withOpacity(0.55));
    canvas.restore();

    // 🇹🇿 Tanzanie — bande diagonale
    canvas.save();
    canvas.translate(-w * 0.15, h * 0.46);
    canvas.rotate(-0.38);
    canvas.drawRect(Rect.fromLTWH(0, 0, w * 1.4, h * 0.045), Paint()..color = AfcColors.lime.withOpacity(0.11));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.045, w * 1.4, h * 0.010), Paint()..color = AfcColors.yellow.withOpacity(0.20));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.055, w * 1.4, h * 0.045), Paint()..color = AfcColors.cyan.withOpacity(0.11));
    canvas.restore();

    // 🇺🇬 Ouganda — rayures + cercle
    canvas.save();
    canvas.translate(-w * 0.05, h * 0.80);
    canvas.rotate(0.09);
    final stripes = <Color>[AfcColors.yellow.withOpacity(0.16), AfcColors.red.withOpacity(0.11), AfcColors.green.withOpacity(0.09), AfcColors.yellow.withOpacity(0.12)];
    for (var i = 0; i < stripes.length; i++) {
      canvas.drawRect(Rect.fromLTWH(0, i * h * 0.026, w * 1.2, h * 0.026), Paint()..color = stripes[i]);
    }
    canvas.restore();
    final c = Offset(w * 0.86, h * 0.90);
    canvas.drawCircle(c, w * 0.17, Paint()..color = AfcColors.yellow.withOpacity(0.10));
    canvas.drawCircle(c, w * 0.17, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = AfcColors.red.withOpacity(0.12));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ───────────────────────────── VERRE DÉPOLI ─────────────────────────────

class AfcGlass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color tint;
  final Color border;
  final Gradient? gradient;

  const AfcGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 22,
    this.blur = 18,
    this.tint = AfcColors.glass,
    this.border = AfcColors.glassBorder,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(color: gradient == null ? tint : null, gradient: gradient, borderRadius: r, border: Border.all(color: border, width: 1.2)),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.07), blurRadius: 24, offset: const Offset(0, 8))]),
      child: ClipRRect(
        borderRadius: r,
        child: blur <= 0 ? panel : BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: panel),
      ),
    );
  }
}

class AfcSheetShell extends StatelessWidget {
  final Widget child;
  final double? heightFactor;
  const AfcSheetShell({super.key, required this.child, this.heightFactor});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Directionality(
      textDirection: AfcLang.of(context).dir,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: heightFactor != null ? h * heightFactor! : null,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), border: const Border(top: BorderSide(color: AfcColors.line))),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AfcSheetHandle extends StatelessWidget {
  const AfcSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(child: Container(margin: const EdgeInsets.symmetric(vertical: 10), width: 38, height: 4, decoration: BoxDecoration(color: AfcColors.green.withOpacity(0.25), borderRadius: BorderRadius.circular(2))));
  }
}

// ───────────────────────────── BARRE D'EN-TÊTE ─────────────────────────────

Widget afcGlassFlex() {
  return ClipRect(
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.74), border: const Border(bottom: BorderSide(color: AfcColors.line)))),
    ),
  );
}

Widget afcBarTitle(String title, String subtitle) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontWeight: FontWeight.w900, fontSize: 15.5, letterSpacing: 0.2)),
      Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.green, fontWeight: FontWeight.w700, fontSize: 9.5, letterSpacing: 0.5)),
    ],
  );
}

class AfcCardHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const AfcCardHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AfcColors.green.withOpacity(0.12), AfcColors.yellow.withOpacity(0.14), AfcColors.red.withOpacity(0.07)]),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
        border: const Border(bottom: BorderSide(color: AfcColors.line)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AfcColors.text, fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: 0.3))),
          if (actionLabel != null)
            GestureDetector(onTap: onAction, child: Text(actionLabel!, style: const TextStyle(color: AfcColors.green, fontSize: 11, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}

class AfcSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const AfcSectionHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 4, height: 30, decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AfcColors.green, AfcColors.yellow, AfcColors.red]), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: AfcColors.text, fontSize: 15, fontWeight: FontWeight.w900)),
              if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AfcColors.faint, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── ICÔNE EN CERCLE (sans cadre carré) ─────────────────────────────

class AfcDot extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool selected;
  final int badge;
  final double size;

  const AfcDot({super.key, required this.icon, required this.label, required this.color, required this.onTap, this.selected = false, this.badge = 0, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? color : null,
                  gradient: selected ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withOpacity(0.10), color.withOpacity(0.22)]),
                  border: Border.all(color: color.withOpacity(selected ? 0.9 : 0.28), width: selected ? 2 : 1),
                ),
                child: Icon(icon, color: selected ? Colors.white : color, size: size * 0.48),
              ),
              if (badge > 0)
                PositionedDirectional(
                  top: -4,
                  end: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(color: AfcColors.red, borderRadius: BorderRadius.circular(8)),
                    child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(color: selected ? color : AfcColors.text, fontSize: 9.5, fontWeight: FontWeight.w800, height: 1.15)),
        ],
      ),
    );
  }
}

class AfcSegmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const AfcSegmented({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return AfcGlass(
      radius: 24,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(color: i == index ? AfcColors.green : Colors.transparent, borderRadius: BorderRadius.circular(20)),
                  child: Center(child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: i == index ? Colors.white : AfcColors.muted, fontSize: 11, fontWeight: FontWeight.w800))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AfcStatRing extends StatelessWidget {
  final double value;
  final double max;
  final String label;
  final Color color;
  final String? display;
  const AfcStatRing({super.key, required this.value, required this.max, required this.label, this.color = AfcColors.green, this.display});

  @override
  Widget build(BuildContext context) {
    final frac = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: 88,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 66,
            height: 66,
            child: CustomPaint(
              painter: _RingPainter(frac, color),
              child: Center(child: Text(display ?? value.toStringAsFixed(0), style: const TextStyle(color: AfcColors.text, fontSize: 15, fontWeight: FontWeight.w900))),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(color: AfcColors.muted, fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.2)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double frac;
  final Color color;
  const _RingPainter(this.frac, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(5, 5) & Size(size.width - 10, size.height - 10);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = color.withOpacity(0.14);
    final arc = Paint()..style = PaintingStyle.stroke..strokeWidth = 6..strokeCap = StrokeCap.round..color = color;
    canvas.drawArc(rect, 0, 6.2832, false, base);
    if (frac > 0) canvas.drawArc(rect, -1.5708, 6.2832 * frac, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.frac != frac || old.color != color;
}

// ───────────────────────────── HERO BANNER AUTO-SCROLL ─────────────────────────────

class AfcHeroBanner extends StatefulWidget {
  final AfconHeroController hero;
  final String title;
  final String subtitle;
  final List<String> defaultSubtitles; // 3 lignes (Kenya · Tanzanie · Ouganda)
  final String badge;
  final String editLabel;
  final VoidCallback onEdit;
  final double height;

  const AfcHeroBanner({super.key, required this.hero, required this.title, required this.subtitle, required this.defaultSubtitles, required this.badge, required this.editLabel, required this.onEdit, this.height = 180});

  @override
  State<AfcHeroBanner> createState() => _AfcHeroBannerState();
}

class _AfcHeroBannerState extends State<AfcHeroBanner> with WidgetsBindingObserver {
  final PageController _pc = PageController();
  Timer? _timer;
  int _page = 0;
  bool _visible = true;
  int _lastCount = -1;
  int _lastInterval = -1;

  int get _count {
    final n = widget.hero.settings.images.length;
    return n == 0 ? 3 : n;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  @override
  void didUpdateWidget(covariant AfcHeroBanner old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    _restart();
  }

  void _sync() {
    final count = _count;
    final interval = widget.hero.settings.intervalSeconds;
    if (count == _lastCount && interval == _lastInterval) return;
    _lastCount = count;
    _lastInterval = interval;
    if (_page >= count) {
      _page = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pc.hasClients) _pc.jumpToPage(0);
      });
    }
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = null;
    final count = _count;
    if (!_visible || count < 2) return;
    _timer = Timer.periodic(Duration(seconds: widget.hero.settings.intervalSeconds), (_) {
      if (!mounted || !_pc.hasClients) return;
      _pc.animateToPage((_page + 1) % count, duration: const Duration(milliseconds: 750), curve: Curves.easeInOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.hero.settings;
    final count = _count;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: AfcColors.green.withOpacity(0.22), blurRadius: 24, offset: const Offset(0, 10))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pc,
                itemCount: count,
                onPageChanged: (i) {
                  setState(() => _page = i);
                  _restart();
                },
                itemBuilder: (_, i) {
                  final photo = s.images.isNotEmpty;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      photo ? _PhotoSlide(url: s.images[i], contain: s.fitContain) : CustomPaint(painter: _FlagArtPainter(i % 3)),
                      const _Shade(),
                      PositionedDirectional(
                        start: 16,
                        end: 16,
                        bottom: 24,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1.05)),
                            const SizedBox(height: 3),
                            Text(photo ? widget.subtitle : '${widget.subtitle}\n${widget.defaultSubtitles[i % 3]}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.92), fontSize: 11, fontWeight: FontWeight.w600, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              PositionedDirectional(
                top: 10,
                start: 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.80), borderRadius: BorderRadius.circular(16), border: Border.all(color: AfcColors.glassBorder)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, color: AfcColors.green, size: 12),
                          const SizedBox(width: 4),
                          Text(widget.badge, style: const TextStyle(color: AfcColors.text, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.hero.isAdmin)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: Semantics(
                    button: true,
                    label: widget.editLabel,
                    child: GestureDetector(
                      onTap: widget.onEdit,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.88), shape: BoxShape.circle, border: Border.all(color: AfcColors.glassBorder)),
                        child: const Icon(Icons.add_photo_alternate_rounded, color: AfcColors.green, size: 19),
                      ),
                    ),
                  ),
                ),
              if (count > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < count; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == _page ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(color: i == _page ? AfcColors.yellow : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(3)),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shade extends StatelessWidget {
  const _Shade();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.30, 1.0], colors: [AfcColors.greenDeep.withOpacity(0), AfcColors.greenDeep.withOpacity(0.86)])),
      ),
    );
  }
}

class _PhotoSlide extends StatelessWidget {
  final String url;
  final bool contain;
  const _PhotoSlide({required this.url, required this.contain});

  Widget _img(BoxFit fit) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      filterQuality: FilterQuality.high,
      fadeInDuration: const Duration(milliseconds: 300),
      placeholder: (_, __) => Container(color: AfcColors.green.withOpacity(0.10)),
      errorWidget: (_, __, ___) => Container(color: AfcColors.green.withOpacity(0.10), child: const Icon(Icons.broken_image_rounded, color: AfcColors.faint)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!contain) return _img(BoxFit.cover);
    return Stack(
      fit: StackFit.expand,
      children: [
        Transform.scale(scale: 1.12, child: ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26), child: _img(BoxFit.cover))),
        _img(BoxFit.contain),
      ],
    );
  }
}

/// Aplats inspirés des drapeaux — SANS noir (vert profond à la place).
class _FlagArtPainter extends CustomPainter {
  final int index; // 0 Kenya · 1 Tanzanie · 2 Ouganda
  const _FlagArtPainter(this.index);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint p(Color c) => Paint()..color = c;
    const deep = AfcColors.greenDeep;
    if (index == 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.34), p(deep));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.34, w, h * 0.32), p(AfcColors.red));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.66, w, h * 0.34), p(const Color(0xFF00A650)));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.325, w, h * 0.02), p(Colors.white));
      canvas.drawRect(Rect.fromLTWH(0, h * 0.655, w, h * 0.02), p(Colors.white));
      final c = Offset(w * 0.74, h * 0.45);
      final shield = Rect.fromCenter(center: c, width: w * 0.20, height: h * 0.66);
      canvas.drawOval(shield, p(Colors.white));
      canvas.drawOval(shield.deflate(5), p(AfcColors.red));
      canvas.drawOval(Rect.fromCenter(center: c, width: w * 0.08, height: h * 0.30), p(deep));
    } else if (index == 1) {
      canvas.drawRect(Offset.zero & size, p(const Color(0xFF1EB53A)));
      canvas.drawPath(Path()..moveTo(w, 0)..lineTo(w, h)..lineTo(0, h)..close(), p(const Color(0xFF00A3DD)));
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      final a = Offset(-w * 0.05, h * 1.05);
      final b = Offset(w * 1.05, -h * 0.05);
      canvas.drawLine(a, b, Paint()..color = AfcColors.yellow..strokeWidth = h * 0.62);
      canvas.drawLine(a, b, Paint()..color = deep..strokeWidth = h * 0.46);
      canvas.restore();
    } else {
      final cols = <Color>[deep, AfcColors.yellow, AfcColors.red, deep, AfcColors.yellow, AfcColors.red];
      for (var i = 0; i < 6; i++) {
        canvas.drawRect(Rect.fromLTWH(0, i * h / 6, w, h / 6), p(cols[i]));
      }
      final c = Offset(w * 0.74, h * 0.46);
      canvas.drawCircle(c, h * 0.30, p(Colors.white));
      canvas.drawCircle(c, h * 0.255, p(const Color(0xFFEDEDED)));
      final bird = Path()
        ..moveTo(c.dx - h * 0.10, c.dy + h * 0.12)
        ..quadraticBezierTo(c.dx - h * 0.12, c.dy - h * 0.14, c.dx + h * 0.02, c.dy - h * 0.12)
        ..lineTo(c.dx + h * 0.16, c.dy - h * 0.04)
        ..lineTo(c.dx + h * 0.02, c.dy - h * 0.02)
        ..quadraticBezierTo(c.dx + h * 0.04, c.dy + h * 0.08, c.dx + h * 0.02, c.dy + h * 0.16)
        ..close();
      canvas.drawPath(bird, p(deep));
    }
  }

  @override
  bool shouldRepaint(covariant _FlagArtPainter old) => old.index != index;
}
