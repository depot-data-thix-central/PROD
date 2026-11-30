// lib/presentation/home/widgets/home_hub_grid.dart
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/notification_counters_service.dart';

import 'home_hub_more_sheet.dart';
import 'home_hub_settings.dart';
import 'home_theme.dart';

const double _kCircleSize = 46.0;
const double _kCenterCircleSize = 110.0; // Plus grand pour le centre
const double _kTileIconSize = 22.0;
const double _kCenterIconSize = 40.0;
const double _kTileLabelSize = 10.5;
const int _kMaxBadge = 99;

// Verre dépoli
const double _kGlassBlur = 14.0;
const double _kGlassTintOpacity = 0.22;

class _TileData {
  final String key;
  final IconData icon;
  final String label;
  final int badge;
  const _TileData(this.key, this.icon, this.label, this.badge);
}

class HomeHubGrid extends StatefulWidget {
  final SectionBadgeCounts counts;
  final HubSettings settings;
  final ValueChanged<String> onTap;
  final ValueChanged<String> onMoreAction;

  const HomeHubGrid({
    super.key,
    required this.counts,
    required this.settings,
    required this.onTap,
    required this.onMoreAction,
  });

  @override
  State<HomeHubGrid> createState() => _HomeHubGridState();
}

class _HomeHubGridState extends State<HomeHubGrid> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;
  double _currentRotation = 0.0;
  double _lastPanAngle = 0.0;
  bool _isDragging = false;

  int get _moreBadge =>
      widget.counts.formations +
      widget.counts.opportunities +
      widget.counts.jobs +
      widget.counts.info +
      widget.counts.health +
      widget.counts.money +
      widget.counts.monPays +
      widget.counts.reservation;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  // Calcul de l'angle à partir de la position du doigt
  double _getAngle(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = localPosition - center;
    return math.atan2(delta.dy, delta.dx);
  }

  void _onPanStart(DragStartDetails details, Size size) {
    _rotationController.stop();
    _isDragging = true;
    _lastPanAngle = _getAngle(details.localPosition, size);
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    final currentAngle = _getAngle(details.localPosition, size);
    setState(() {
      _currentRotation += currentAngle - _lastPanAngle;
    });
    _lastPanAngle = currentAngle;
  }

  void _onPanEnd(DragEndDetails details) {
    _isDragging = false;
    // Optionnel : Ajouter une inertie ou un "snap" ici si nécessaire
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Configuration des éléments (le centre sera THIX Pro)
    final centerItem = _TileData('pro', Icons.groups_rounded, 'THIX Pro', widget.counts.network);
    
    final outerItems = <_TileData>[
      const _TileData('afcon', Icons.sports_soccer_rounded, 'CAN 2027', 0),
      _TileData('thidia', Icons.video_library_rounded, 'Thidia', widget.counts.media),
      _TileData('sos', Icons.emergency_rounded, 'THIX SOS', 0),
      _TileData('chat', Icons.chat_bubble_rounded, 'THIX Chat', widget.counts.messages),
      _TileData('market', Icons.shopping_cart_rounded, 'THIX Market', widget.counts.market),
      _TileData('events', Icons.calendar_month_rounded, 'THIX Events', widget.counts.events),
      const _TileData('sona', Icons.memory_rounded, 'SONA AI', 0),
      _TileData('more', Icons.more_horiz_rounded, hubTr(l10n, 'home_more', 'Plus...'), _moreBadge),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight > 0 ? constraints.maxHeight : 350);
        final center = Offset(size.width / 2, size.height / 2);
        final radius = math.min(size.width, size.height) * 0.38;

        return GestureDetector(
          onPanStart: (d) => _onPanStart(d, size),
          onPanUpdate: (d) => _onPanUpdate(d, size),
          onPanEnd: _onPanEnd,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 350, // Hauteur fixe pour la roue
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 1. Ligne pointillée de l'orbite (Glassmorphism)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OrbitPainter(
                      radius: radius,
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ),
                ),

                // 2. Éléments en orbite
                ...List.generate(outerItems.length, (index) {
                  final item = outerItems[index];
                  // Calcul de l'angle pour chaque élément
                  final angle = _currentRotation + (index * 2 * math.pi / outerItems.length) - (math.pi / 2);
                  
                  // Position finale
                  final dx = center.dx + radius * math.cos(angle);
                  final dy = center.dy + radius * math.sin(angle);

                  return AnimatedPositioned(
                    duration: _isDragging ? Duration.zero : const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: dx - (_kCircleSize / 2),
                    top: dy - (_kCircleSize / 2),
                    child: _WheelTile(
                      data: item,
                      settings: widget.settings,
                      isCenter: false,
                      onTap: () => _handleTap(item.key),
                    ),
                  );
                }),

                // 3. Élément Central (THIX Pro)
                Positioned(
                  left: center.dx - (_kCenterCircleSize / 2),
                  top: center.dy - (_kCenterCircleSize / 2),
                  child: _WheelTile(
                    data: centerItem,
                    settings: widget.settings,
                    isCenter: true,
                    onTap: () => _handleTap(centerItem.key),
                  ),
                ),

                // 4. Texte indicateur en bas
                Positioned(
                  bottom: 10,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(outerItems.length, (index) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: index == 0 ? widget.settings.primary : Colors.grey.withOpacity(0.3),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Faites glisser pour explorer",
                        style: TextStyle(
                          color: widget.settings.textColor.withOpacity(0.6),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleTap(String key) {
    HapticFeedback.selectionClick();
    if (key == 'more') {
      HubMoreSheet.show(
        context,
        counts: widget.counts,
        primary: widget.settings.primary,
        onAction: widget.onMoreAction,
      );
    } else {
      widget.onTap(key);
    }
  }
}

// --- WIDGETS ---

class _WheelTile extends StatefulWidget {
  final _TileData data;
  final HubSettings settings;
  final bool isCenter;
  final VoidCallback onTap;

  const _WheelTile({
    required this.data,
    required this.settings,
    required this.isCenter,
    required this.onTap,
  });

  @override
  State<_WheelTile> createState() => _WheelTileState();
}

class _WheelTileState extends State<_WheelTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final s = widget.settings;
    final badgeText = d.badge > _kMaxBadge ? '$_kMaxBadge+' : '${d.badge}';

    final circleSize = widget.isCenter ? _kCenterCircleSize : _kCircleSize;
    final iconSize = widget.isCenter ? _kCenterIconSize : _kTileIconSize;
    
    // Couleurs : Le centre est bleu uni, les extérieurs sont en verre
    final iconColor = widget.isCenter ? Colors.white : s.primary;
    final bgColor = widget.isCenter 
        ? s.primary.withOpacity(0.9) 
        : s.veilColor.withOpacity(_kGlassTintOpacity);

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Le cercle en verre dépoli
                ClipOval(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: _kGlassBlur,
                      sigmaY: _kGlassBlur,
                    ),
                    child: Container(
                      width: circleSize,
                      height: circleSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: bgColor,
                        border: Border.all(
                          color: Colors.white.withOpacity(widget.isCenter ? 0.0 : 0.6),
                          width: widget.isCenter ? 0 : 1.5,
                        ),
                        boxShadow: widget.isCenter ? [
                          BoxShadow(
                            color: s.primary.withOpacity(0.4),
                            blurRadius: 20,
                            spreadRadius: 2,
                          )
                        ] : null,
                      ),
                      alignment: Alignment.center,
                      child: Icon(d.icon, size: iconSize, color: iconColor),
                    ),
                  ),
                ),
                // Badge
                if (d.badge > 0)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      decoration: BoxDecoration(
                        color: HomeTheme.alert,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        badgeText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
              ],
            ),
            if (!widget.isCenter) ...[
              const SizedBox(height: 6),
              Text(
                d.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.textColor,
                  fontSize: _kTileLabelSize,
                  fontWeight: FontWeight.w800,
                  shadows: [
                    Shadow(color: s.veilColor.withOpacity(0.9), blurRadius: 4),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --- CUSTOM PAINTER POUR L'ORBITE POINTILLÉE ---
class _OrbitPainter extends CustomPainter {
  final double radius;
  final Color color;

  _OrbitPainter({required this.radius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Dessiner un cercle en pointillés
    final path = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    
    const dashWidth = 6.0;
    const dashSpace = 6.0;
    double distance = 0.0;

    for (ui.PathMetric pathMetric in path.computeMetrics()) { // Utilisation de ui.PathMetric
      while (distance < pathMetric.length) {
        canvas.drawPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
      distance = 0.0; // Reset pour le prochain metric
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
