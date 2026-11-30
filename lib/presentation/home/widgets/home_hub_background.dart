// lib/presentation/home/widgets/home_hub_background.dart
//
// Fond THIX HUB : photos en défilement automatique, fondu enchaîné NET
// (aucun zoom / rééchantillonnage → qualité d'origine conservée),
// voile dégradé dans la couleur choisie par l'admin (0 % = aucun voile).
// Mode « photo entière » : image intacte au centre + version floutée derrière.
// Publie sa teinte dans HubTone pour l'en-tête.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'home_hub_settings.dart';

class HomeHubBackground extends StatefulWidget {
  final HomeHubController controller;
  const HomeHubBackground({super.key, required this.controller});

  @override
  State<HomeHubBackground> createState() => _HomeHubBackgroundState();
}

class _HomeHubBackgroundState extends State<HomeHubBackground>
    with WidgetsBindingObserver {
  int _index = 0;
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onChanged);
    _restartTimer();
    _publishTone();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onChanged);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    _restartTimer();
  }

  void _publishTone() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HubTone.current.value = widget.controller.settings;
    });
  }

  void _onChanged() {
    if (!mounted) return;
    _restartTimer();
    _publishTone();
    setState(() {});
  }

  void _prefetch(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final imgs = widget.controller.settings.images;
      if (imgs.isEmpty) return;
      precacheImage(
        CachedNetworkImageProvider(imgs[index % imgs.length]),
        context,
      ).catchError((_) {});
    });
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = null;
    final s = widget.controller.settings;
    if (s.images.length > 1) _prefetch(_index + 1);
    if (!_visible || !s.autoScroll || s.images.length < 2) return;

    _timer = Timer.periodic(Duration(seconds: s.intervalSeconds), (_) {
      if (!mounted) return;
      final imgs = widget.controller.settings.images;
      if (imgs.length < 2) return;
      final next = (_index + 1) % imgs.length;
      setState(() => _index = next);
      _prefetch(next + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.settings;
    final imgs = s.images;
    final i = imgs.isEmpty ? 0 : _index % imgs.length;
    final tone = s.veilColor; // couleur du voile (modifiable par l'admin)

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(tone, s.primary, 0.20)!,
                  Color.lerp(tone, s.primary, 0.07)!,
                  tone,
                ],
              ),
            ),
          ),
          if (imgs.isNotEmpty)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 1100),
              switchInCurve: Curves.easeOut,
              child: _Slide(
                key: ValueKey<String>('${i}_${imgs[i]}_${s.fitContain}'),
                url: imgs[i],
                contain: s.fitContain,
              ),
            ),
            
          // ─── VERRE DÉPOLI + VOILE OPACITÉ JUSQU'À 100% ───
          IgnorePointer(
            child: ClipRect( // Obligatoire pour éviter que le flou ne déborde de l'écran
              child: BackdropFilter(
                // Le flou s'intensifie proportionnellement au curseur (max 20 de blur à 100%)
                filter: ui.ImageFilter.blur(
                  sigmaX: s.veil * 20, 
                  sigmaY: s.veil * 20,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.30, 0.52, 0.82, 1.0],
                      colors: [
                        // À 100% de voile, le haut et le bas sont opaques,
                        // le centre est légèrement transparent pour laisser deviner la photo floutée.
                        tone.withOpacity((s.veil * 1.0).clamp(0.0, 1.0)),
                        tone.withOpacity((s.veil * 0.70).clamp(0.0, 1.0)),
                        tone.withOpacity((s.veil * 0.45).clamp(0.0, 1.0)),
                        tone.withOpacity((s.veil * 0.80).clamp(0.0, 1.0)),
                        tone.withOpacity((s.veil * 1.0).clamp(0.0, 1.0)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo à sa résolution d'origine : aucun zoom, aucun redimensionnement
/// mémoire, meilleur filtre de rendu.
class _Slide extends StatelessWidget {
  final String url;
  final bool contain;
  const _Slide({super.key, required this.url, required this.contain});

  Widget _img(BoxFit fit) => CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        fadeInDuration: const Duration(milliseconds: 350),
        placeholder: (_, __) => const SizedBox.shrink(),
        errorWidget: (_, __, ___) => const SizedBox.shrink(),
      );

  @override
  Widget build(BuildContext context) {
    if (!contain) return SizedBox.expand(child: _img(BoxFit.cover));

    // Photo entière : version floutée en fond, image intacte au centre.
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.scale(
            scale: 1.12,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: _img(BoxFit.cover),
            ),
          ),
          _img(BoxFit.contain),
        ],
      ),
    );
  }
}
