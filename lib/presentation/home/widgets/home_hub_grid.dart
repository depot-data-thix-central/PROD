// lib/presentation/home/widgets/home_hub_grid.dart
//
// Grille THIX HUB : 3 + 3 + 2 — petits CERCLES monocouleur en VERRE DÉPOLI
// (flou de l'arrière-plan), icône + libellé dessous, comme « Tous les services ».
// Halo dans la couleur du voile pour rester lisible sur la photo.
//
// ✅ AFCON 2027 : autonome, centré tout en haut, avec bouton de visibilité (Admin).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/notification_counters_service.dart';

import 'home_hub_more_sheet.dart';
import 'home_hub_settings.dart';
import 'home_theme.dart';

const double _kTileIconSize = 18.0;
const double _kCircleSize = 38.0;
const double _kTileLabelSize = 10.0;
const double _kTileHeight = 68.0;
const double _kGap = 12.0;
const int _kMaxBadge = 99;
const int _kColumns = 3;

const double _kGlassBlur = 14.0;
const double _kGlassTintOpacity = 0.22;

class _TileData {
  final String key;
  final IconData icon;
  final String label;
  final int badge;
  const _TileData(this.key, this.icon, this.label, this.badge);
}

class HomeHubGrid extends StatelessWidget {
  final SectionBadgeCounts counts;
  final HubSettings settings;

  /// ✅ NOUVEAUX PARAMÈTRES POUR LA VISIBILITÉ AFCON
  final bool isAdmin;
  final bool isAfconVisible;
  final VoidCallback onToggleAfcon;

  /// Clés : pro, afcon, thidia, sos, chat, market, events, sona, more
  final ValueChanged<String> onTap;
  final ValueChanged<String> onMoreAction;

  const HomeHubGrid({
    super.key,
    required this.counts,
    required this.settings,
    required this.onTap,
    required this.onMoreAction,
    required this.isAdmin,
    required this.isAfconVisible,
    required this.onToggleAfcon,
  });

  int get _moreBadge =>
      counts.formations +
      counts.opportunities +
      counts.jobs +
      counts.info +
      counts.health +
      counts.money +
      counts.monPays +
      counts.reservation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // 1. AFCON 2027 : Bouton autonome en haut
    const afconItem = _TileData('afcon', Icons.sports_soccer, 'AFCON 2027', 0);

    // 2. Reste de la grille (disposition identique à la photo)
    final gridItems = <_TileData>[
      // ─── LIGNE 1 ───
      _TileData('pro', Icons.groups_outlined, 'THIX Pro', counts.network),
      _TileData('chat', Icons.chat_bubble_outline, 'THIX Chat', counts.messages),
      _TileData('thidia', Icons.video_library_outlined, 'Thidia', counts.media),
      // ─── LIGNE 2 ───
      _TileData('sos', Icons.emergency_outlined, 'THIX SOS', 0),
      _TileData('market', Icons.shopping_cart_outlined, 'THIX Market', counts.market),
      _TileData('events', Icons.calendar_month_outlined, 'THIX Events', counts.events),
      // ─── LIGNE 3 ───
      const _TileData('sona', Icons.memory, 'SONA AI', 0),
      _TileData('more', Icons.more_horiz, hubTr(l10n, 'home_more', 'More…'), _moreBadge),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - _kGap * (_kColumns - 1)) / _kColumns;

        // Découpage automatique en lignes de 3 pour la grille principale
        final rows = <List<int>>[];
        for (var i = 0; i < gridItems.length; i += _kColumns) {
          rows.add([
            for (var j = i; j < i + _kColumns && j < gridItems.length; j++) j,
          ]);
        }

        return RepaintBoundary(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── BOUTON AFCON 2027 (AUTONOME EN HAUT) ───
              // ✅ AFFICHÉ SI VISIBLE POUR TOUS OU SI C'EST L'ADMIN
              if (isAfconVisible || isAdmin) ...[
                _Reveal(
                  index: 0,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _HubTile(
                        width: w,
                        data: afconItem,
                        settings: settings,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTap(afconItem.key);
                        },
                      ),
                      // ✅ LE BOUTON TOGGLE POUR L'ADMIN UNIQUEMENT
                      if (isAdmin)
                        Positioned(
                          top: -8,
                          right: (w - _kCircleSize) / 2 - 8, // Centré au-dessus du cercle
                          child: GestureDetector(
                            onTap: onToggleAfcon,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: isAfconVisible ? HomeTheme.alert : Colors.grey.shade600,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                                boxShadow: const [
                                  BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))
                                ],
                              ),
                              child: Icon(
                                isAfconVisible ? Icons.visibility : Icons.visibility_off,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: _kGap),
              ],

              // ─── LE RESTE DE LA GRILLE (3+3+2) ───
              for (var r = 0; r < rows.length; r++) ...[
                if (r > 0) const SizedBox(height: _kGap),
                Row(
                  mainAxisAlignment: rows[r].length == _kColumns
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    for (var k = 0; k < rows[r].length; k++) ...[
                      if (k > 0) const SizedBox(width: _kGap),
                      _Reveal(
                        // +1 pour le décalage dû à AFCON (s'il est affiché)
                        index: (r * _kColumns + k) + ((isAfconVisible || isAdmin) ? 1 : 0),
                        child: _HubTile(
                          width: w,
                          data: gridItems[r * _kColumns + k],
                          settings: settings,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final item = gridItems[r * _kColumns + k];
                            if (item.key == 'more') {
                              HubMoreSheet.show(
                                context,
                                counts: counts,
                                primary: settings.primary,
                                onAction: onMoreAction,
                              );
                            } else {
                              onTap(item.key);
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Reveal extends StatelessWidget {
  final int index;
  final Widget child;
  const _Reveal({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>( // ✅ CORRECTION ICI : ajout de <double>
      tween: Tween(begin: 0.0, end: 1.0), // ✅ CORRECTION ICI : 0.0 et 1.0 au lieu de 0 et 1
      duration: Duration(milliseconds: 420 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
      ),
      child: child,
    );
  }
}

class _HubTile extends StatefulWidget {
  final double width;
  final _TileData data;
  final HubSettings settings;
  final VoidCallback onTap;

  const _HubTile({
    required this.width,
    required this.data,
    required this.settings,
    required this.onTap,
  });

  @override
  State<_HubTile> createState() => _HubTileState();
}

class _HubTileState extends State<_HubTile> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (!mounted || _pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final s = widget.settings;
    final badgeText = d.badge > _kMaxBadge ? '$_kMaxBadge+' : '${d.badge}';

    final iconColor = s.darkVeil ? Colors.white : s.primary;
    final halo = <Shadow>[
      Shadow(color: s.veilColor.withOpacity(0.95), blurRadius: 6),
      Shadow(color: s.veilColor.withOpacity(0.75), blurRadius: 14),
    ];

    return Semantics(
      button: true,
      label: d.badge > 0 ? '${d.label}, ${d.badge}' : d.label,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: SizedBox(
            width: widget.width,
            height: _kTileHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // ── CERCLE EN VERRE DÉPOLI (monocouleur) ──
                    ClipOval(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(
                          sigmaX: _kGlassBlur,
                          sigmaY: _kGlassBlur,
                        ),
                        child: Container(
                          width: _kCircleSize,
                          height: _kCircleSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s.veilColor.withOpacity(_kGlassTintOpacity),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.38),
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            d.icon,
                            size: _kTileIconSize,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ),
                    if (d.badge > 0)
                      Positioned(
                        top: -4,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1.5),
                          constraints: const BoxConstraints(
                              minWidth: 16, minHeight: 16),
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
                    letterSpacing: -0.2,
                    shadows: halo,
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
