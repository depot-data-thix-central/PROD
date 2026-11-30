// lib/presentation/home/widgets/home_hub_grid.dart
//
// ROUE THIX HUB — ancien design « constellation » :
// • Route (anneau) en VERRE DÉPOLI BLANC autour de laquelle les services tournent
// • Petits cercles blancs + icônes monocouleur + badges rouge
// • Gros cercle central dégradé = service sélectionné (tap = ouvrir)
// • Glisser pour faire tourner (inertie + snap), dots + « Faites glisser pour explorer »
//
// ✅ Tous les services du « More… » sont sur la roue (Scan QR supprimé).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/notification_counters_service.dart';

import 'home_hub_settings.dart';
import 'home_services_constellation.dart' show ThixWedLogo;
import 'home_theme.dart';

const double _kIcon = 22.0;
const double _kMaxSide = 360.0;
const double _kGlassBlur = 14.0;
const int _kMaxBadge = 99;

class _WheelItem {
  final String key;
  final IconData icon;
  final String label;
  final Color color;
  final int badge;
  final bool customLogo;
  final bool suspended;
  const _WheelItem(
    this.key,
    this.icon,
    this.label,
    this.color, {
    this.badge = 0,
    this.customLogo = false,
    this.suspended = false,
  });
}

class HomeHubGrid extends StatefulWidget {
  final SectionBadgeCounts counts;
  final HubSettings settings;

  /// Clés : pro, afcon, thidia, sos, chat, market, events, sona,
  /// vault, thixWed, formations, opportunites, thixInfo, reservation,
  /// monPays, thixMoney, thixSante
  final ValueChanged<String> onTap;

  /// Ancien callback du panneau « More… » — conservé pour compatibilité.
  /// Tous les services sont désormais sur la roue.
  final ValueChanged<String>? onMoreAction;

  const HomeHubGrid({
    super.key,
    required this.counts,
    required this.settings,
    required this.onTap,
    this.onMoreAction,
  });

  @override
  State<HomeHubGrid> createState() => _HomeHubGridState();
}

class _HomeHubGridState extends State<HomeHubGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snap;
  Animation<double>? _snapAnim;

  double _rotation = 0.0;
  double _lastAngle = 0.0;
  double _lastRadius = 80.0;
  double _side = 0.0;
  int _selected = 0;
  List<_WheelItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _snap = AnimationController(vsync: this);
    _snap.addListener(() {
      final a = _snapAnim;
      if (a != null) _setRotation(a.value);
    });
    _snap.addStatusListener((s) {
      // Normalisation silencieuse (cos/sin identiques → aucun saut visuel).
      if (s == AnimationStatus.completed) _rotation %= 2 * math.pi;
    });
  }

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  // ───────────────────────── Helpers angulaires ─────────────────────────

  double get _step => 2 * math.pi / math.max(_items.length, 1);

  static double _wrapPi(double a) {
    const twoPi = 2 * math.pi;
    a = (a + math.pi) % twoPi;
    if (a < 0) a += twoPi;
    return a - math.pi;
  }

  int _indexAtTop() {
    final n = _items.length;
    if (n == 0) return 0;
    var i = (-_rotation / _step).round() % n;
    if (i < 0) i += n;
    return i;
  }

  void _setRotation(double r) {
    final sel = _indexAtTop();
    final changed = sel != _selected;
    setState(() {
      _rotation = r;
      _selected = sel;
    });
    if (changed) HapticFeedback.selectionClick();
  }

  void _animateTo(double target, {int? ms}) {
    _snap.stop();
    final dist = (target - _rotation).abs();
    final dur = ms ?? (300 + (dist / _step) * 70).round().clamp(280, 720);
    _snap.duration = Duration(milliseconds: dur);
    _snapAnim = Tween<double>(begin: _rotation, end: target)
        .animate(CurvedAnimation(parent: _snap, curve: Curves.easeOutCubic));
    _snap.forward(from: 0);
  }

  void _snapToNearest() {
    if (_items.isEmpty) return;
    _animateTo((_rotation / _step).round() * _step);
  }

  // ───────────────────────── Gestes de rotation ─────────────────────────

  void _onPanDown(DragDownDetails _) => _snap.stop();

  void _onPanStart(DragStartDetails d) {
    _snap.stop();
    final r = d.localPosition - Offset(_side / 2, _side / 2);
    _lastAngle = math.atan2(r.dy, r.dx);
    _lastRadius = math.max(r.distance, 60.0);
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final r = d.localPosition - Offset(_side / 2, _side / 2);
    final a = math.atan2(r.dy, r.dx);
    final delta = _wrapPi(a - _lastAngle);
    _lastAngle = a;
    _lastRadius = math.max(r.distance, 60.0);
    _setRotation(_rotation + delta);
  }

  void _onPanEnd(DragEndDetails d) {
    if (_items.isEmpty) return;
    // Vitesse angulaire ≈ composante tangentielle / rayon.
    final v = d.velocity.pixelsPerSecond;
    final t = Offset(-math.sin(_lastAngle), math.cos(_lastAngle));
    final omega = (v.dx * t.dx + v.dy * t.dy) / _lastRadius;
    final extra = (omega * 0.14).clamp(-_step * 4, _step * 4);
    final target = ((_rotation + extra) / _step).round() * _step;
    _animateTo(target);
  }

  // ───────────────────────── Actions ─────────────────────────

  void _openSelected() {
    if (_items.isEmpty) return;
    HapticFeedback.selectionClick();
    widget.onTap(_items[_selected].key);
  }

  void _onTileTap(int i) {
    if (i == _selected) {
      _openSelected();
      return;
    }
    final pos = _wrapPi(i * _step + _rotation);
    _animateTo(_rotation - pos, ms: 420);
  }

  // ───────────────────────── Données ─────────────────────────

  List<_WheelItem> _buildItems(AppLocalizations l10n, HubSettings s) {
    final c = widget.counts;
    return [
      _WheelItem('pro', Icons.groups_rounded, 'THIX Pro', s.primary,
          badge: c.network),
      _WheelItem('monPays', Icons.flag_rounded,
          'Thix ${l10n.t('svc_country')}', ThixPolicy.primaryDeep,
          badge: c.monPays),
      _WheelItem('thixInfo', Icons.newspaper_rounded,
          'Thix ${l10n.t('svc_news')}', s.primary,
          badge: c.info),
      _WheelItem('events', Icons.calendar_month_rounded, 'THIX Events',
          ThixPolicy.gold,
          badge: c.events),
      _WheelItem('thixSante', Icons.local_hospital_rounded,
          'Thix ${l10n.t('svc_health')}', ThixPolicy.danger,
          badge: c.health, suspended: true),
      _WheelItem('thixMoney', Icons.account_balance_wallet_rounded,
          'Thix ${l10n.t('svc_money')}', ThixPolicy.gold,
          badge: c.money, suspended: true),
      _WheelItem('market', Icons.storefront_rounded, 'THIX Market',
          const Color(0xFFF57C00),
          badge: c.market),
      _WheelItem('thidia', Icons.video_library_rounded, 'Thidia',
          const Color(0xFF7C4DFF),
          badge: c.media),
      _WheelItem('reservation', Icons.confirmation_number_rounded,
          'Thix ${l10n.t('svc_booking')}', s.primary,
          badge: c.reservation),
      const _WheelItem(
          'thixWed', Icons.favorite_rounded, 'THIX WED', Color(0xFFD9667A),
          customLogo: true),
      _WheelItem('formations', Icons.school_rounded,
          'Thix ${l10n.t('svc_learning')}', ThixPolicy.domainLearning,
          badge: c.formations),
      _WheelItem('opportunites', Icons.lightbulb_rounded,
          'Thix ${l10n.t('svc_opps')}', ThixPolicy.gold,
          badge: c.opportunities),
      const _WheelItem(
          'afcon', Icons.sports_soccer_rounded, 'CAN 2027', Color(0xFF2E7D32)),
      const _WheelItem(
          'sona', Icons.memory_rounded, 'SONA AI', Color(0xFF00897B)),
      _WheelItem('chat', Icons.chat_bubble_rounded, 'THIX Chat', s.primary,
          badge: c.messages),
      _WheelItem('sos', Icons.emergency_rounded, 'THIX SOS', ThixPolicy.danger),
      _WheelItem('vault', Icons.folder_shared_rounded, 'Thix Doc', s.primary),
      // ❌ Scan QR supprimé.
    ];
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = widget.settings;
    final items = _buildItems(l10n, s);
    _items = items;
    final n = items.length;
    if (_selected >= n) _selected = 0;
    final selected = items[_selected];

    final halo = <Shadow>[
      Shadow(color: s.veilColor.withOpacity(0.95), blurRadius: 6),
      Shadow(color: s.veilColor.withOpacity(0.75), blurRadius: 14),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final side = math.min(c.maxWidth, _kMaxSide);
        _side = side;
        final double tile = (side * 0.128).clamp(40.0, 48.0).toDouble();
        final band = tile + 12.0;
        final radius = side / 2 - band / 2 - 2;
        final centerD = side * 0.44;
        final cc = Offset(side / 2, side / 2);

        Widget tileAt(int i) {
          final a = -math.pi / 2 + i * _step + _rotation;
          final p = cc + Offset(math.cos(a), math.sin(a)) * radius;
          return Positioned(
            left: p.dx - tile / 2,
            top: p.dy - tile / 2,
            child: _WheelTile(
              item: items[i],
              size: tile,
              selected: i == _selected,
              ring: s.primary,
              onTap: () => _onTileTap(i),
            ),
          );
        }

        final wheel = SizedBox(
          width: side,
          height: side,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: _onPanDown,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: _snapToNearest,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // ── ROUTE : anneau en verre dépoli BLANC (un seul flou) ──
                RepaintBoundary(
                  child: ClipPath(
                    clipper: _RingClipper(radius: radius, band: band),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: _kGlassBlur,
                        sigmaY: _kGlassBlur,
                      ),
                      child: Container(
                        width: side,
                        height: side,
                        color: Colors.white.withOpacity(0.16),
                      ),
                    ),
                  ),
                ),
                // Bords de l'anneau + pointillés médians (ancien design).
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size(side, side),
                    painter: _TrackPainter(radius: radius, band: band),
                  ),
                ),
                for (var i = 0; i < n; i++) tileAt(i),
                // ── CERCLE CENTRAL : service sélectionné ──
                Positioned(
                  left: cc.dx - centerD / 2,
                  top: cc.dy - centerD / 2,
                  child: _CenterButton(
                    item: selected,
                    diameter: centerD,
                    primary: s.primary,
                    onTap: _openSelected,
                  ),
                ),
              ],
            ),
          ),
        );

        final hint =
            hubTr(l10n, 'home_swipe_explore', 'Faites glisser pour explorer');
        final activeDot = s.darkVeil ? Colors.white : s.primary;

        return RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => Opacity(
              opacity: v,
              child: Transform.scale(scale: 0.94 + 0.06 * v, child: child),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                wheel,
                const SizedBox(height: 12),
                // ── Dots de pagination ──
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < n; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _selected ? 14 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: i == _selected
                              ? activeDot
                              : s.textColor.withOpacity(0.30),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: s.textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                    shadows: halo,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────── Petit cercle de la roue ─────────────────────────

class _WheelTile extends StatelessWidget {
  final _WheelItem item;
  final double size;
  final bool selected;
  final Color ring;
  final VoidCallback onTap;

  const _WheelTile({
    required this.item,
    required this.size,
    required this.selected,
    required this.ring,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = item.badge > _kMaxBadge ? '$_kMaxBadge+' : '${item.badge}';

    return Semantics(
      button: true,
      label: item.badge > 0 ? '${item.label}, ${item.badge}' : item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: selected ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: Opacity(
            opacity: item.suspended ? 0.55 : 1,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.94),
                    border: selected
                        ? Border.all(color: ring, width: 2.6)
                        : Border.all(
                            color: Colors.white.withOpacity(0.65), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: item.customLogo
                      ? ThixWedLogo(
                          color: item.color, size: size * 0.6, stroke: 6)
                      : Icon(item.icon, size: _kIcon, color: item.color),
                ),
                if (item.badge > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1.5),
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      decoration: BoxDecoration(
                        color: HomeTheme.alert,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      child: Text(
                        badgeText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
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

// ───────────────────────── Cercle central ─────────────────────────

class _CenterButton extends StatelessWidget {
  final _WheelItem item;
  final double diameter;
  final Color primary;
  final VoidCallback onTap;

  const _CenterButton({
    required this.item,
    required this.diameter,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = item.badge > _kMaxBadge ? '$_kMaxBadge+' : '${item.badge}';

    return Semantics(
      button: true,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: diameter,
          height: diameter,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(primary, Colors.white, 0.16)!,
                Color.lerp(primary, Colors.black, 0.28)!,
              ],
            ),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: primary.withOpacity(0.40),
                blurRadius: 24,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.86, end: 1).animate(anim),
                child: child,
              ),
            ),
            child: Opacity(
              key: ValueKey(item.key),
              opacity: item.suspended ? 0.75 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  item.customLogo
                      ? ThixWedLogo(
                          color: Colors.white, size: 30, stroke: 6)
                      : Icon(item.icon, size: 30, color: Colors.white),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        height: 1.15,
                      ),
                    ),
                  ),
                  if (item.badge > 0) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: HomeTheme.alert,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Anneau verre dépoli ─────────────────────────

class _RingClipper extends CustomClipper<Path> {
  final double radius;
  final double band;
  const _RingClipper({required this.radius, required this.band});

  @override
  Path getClip(Size size) {
    final c = size.center(Offset.zero);
    final outer = Path()
      ..addOval(Rect.fromCircle(center: c, radius: radius + band / 2));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: c, radius: radius - band / 2));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  @override
  bool shouldReclip(_RingClipper old) =>
      old.radius != radius || old.band != band;
}

class _TrackPainter extends CustomPainter {
  final double radius;
  final double band;
  const _TrackPainter({required this.radius, required this.band});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withOpacity(0.38);
    canvas.drawCircle(c, radius + band / 2, edge);
    canvas.drawCircle(c, radius - band / 2, edge);

    // Pointillés médians, comme l'ancien design.
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(0.50);
    final path = Path()
      ..addOval(Rect.fromCircle(center: c, radius: radius));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), dash);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.radius != radius || old.band != band;
}
