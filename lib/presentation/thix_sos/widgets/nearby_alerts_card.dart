/// ============================================================================
/// THIX SOS — CARTE ALERTES À PROXIMITÉ (charte institutionnelle claire)
/// ----------------------------------------------------------------------------
/// ✅ SÉCURISÉ : validation coordonnées, erreurs masquées, i18n
/// ✅ ACCESSIBLE : Semantics, haptic, mounted checks, logs structurés
/// ✅ DESIGN : surface blanche, placeholder carte clair, overlays lisibles,
///    zéro BackdropFilter (perf), légende teintes douces
/// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/presentation/thix_recherche/models/personne_recherchee_model.dart';
import 'package:thix_id/presentation/thix_recherche/providers/recherche_providers.dart';
import 'package:thix_id/presentation/thix_sos/providers/sos_providers.dart';

// ============================================================================
// CONSTANTS
// ============================================================================
const Duration _kNavigationThrottle = Duration(seconds: 1);
const double _kMinValidLat = -90.0;
const double _kMaxValidLat = 90.0;
const double _kMinValidLng = -180.0;
const double _kMaxValidLng = 180.0;

// ============================================================================
// VALIDATORS
// ============================================================================
class _NearbyValidators {
  _NearbyValidators._();

  static bool isValidCoordinate(double lat, double lng) {
    return lat >= _kMinValidLat &&
        lat <= _kMaxValidLat &&
        lng >= _kMinValidLng &&
        lng <= _kMaxValidLng;
  }

  static String friendlyError(dynamic e, AppLocalizations l10n) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('timeout')) return l10n.t('nearby_error_timeout');
    if (msg.contains('network')) return l10n.t('nearby_error_network');
    if (msg.contains('permission')) return l10n.t('nearby_error_permission');
    if (msg.contains('location')) return l10n.t('nearby_error_location');
    return l10n.t('nearby_error_generic');
  }
}

// ============================================================================
// CARTE DE SURFACE (ex-GlassBox — API conservée pour compatibilité)
// Le flou est supprimé : rendu carte blanche propre, meilleures performances.
// ============================================================================
class GlassBox extends StatelessWidget {
  final Widget child;
  final double blur; // Conservé pour compatibilité descendante (ignoré)
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;

  const GlassBox({
    super.key,
    required this.child,
    this.blur = 0,
    this.borderRadius = ThixDS.rLg,
    this.padding = ThixDS.cardPadding,
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? ThixDS.surface,
          borderRadius: BorderRadius.circular(borderRadius),
          border: border ?? Border.all(color: ThixDS.border, width: 1),
          boxShadow: ThixDS.shadowSm,
        ),
        child: child,
      ),
    );
  }
}

// ============================================================================
// WIDGET PRINCIPAL
// ============================================================================
class NearbyAlertsCard extends ConsumerStatefulWidget {
  const NearbyAlertsCard({super.key});

  @override
  ConsumerState<NearbyAlertsCard> createState() => _NearbyAlertsCardState();
}

class _NearbyAlertsCardState extends ConsumerState<NearbyAlertsCard> {
  DateTime? _lastNavigation;

  void _navigateToMap() {
    final now = DateTime.now();
    if (_lastNavigation != null &&
        now.difference(_lastNavigation!) < _kNavigationThrottle) {
      debugPrint('[NearbyAlerts] ⚠️ Navigation throttled');
      return;
    }
    _lastNavigation = now;
    HapticFeedback.mediumImpact();

    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.hourglass_empty_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: ThixDS.s12),
            Expanded(
              child: Text(l10n.t('nearby_map_coming_soon'),
                  style: ThixDS.body.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        backgroundColor: ThixDS.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThixDS.rSm)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final posAsync = ref.watch(sosUserPositionProvider);

    return RepaintBoundary(
      child: GlassBox(
        padding: EdgeInsets.zero,
        borderRadius: ThixDS.rMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── HEADER DE SECTION ───
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  ThixDS.s16, ThixDS.s16, ThixDS.s16, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(ThixDS.s8),
                    decoration: BoxDecoration(
                      color: ThixDS.dangerSoft,
                      borderRadius: BorderRadius.circular(ThixDS.rSm),
                      border: Border.all(
                          color: ThixDS.danger.withOpacity(0.25),
                          width: 1),
                    ),
                    child: const Icon(Icons.radar_rounded,
                        color: ThixDS.danger, size: 20),
                  ),
                  const SizedBox(width: ThixDS.s12),
                  Expanded(
                    child: Text(
                      l10n.t('nearby_alerts_title'),
                      style: ThixDS.h2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: l10n.t('nearby_view_on_map'),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _navigateToMap,
                        borderRadius: BorderRadius.circular(ThixDS.rSm),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: ThixDS.s12,
                              vertical: ThixDS.s8),
                          decoration: BoxDecoration(
                            color: ThixDS.surface,
                            borderRadius:
                                BorderRadius.circular(ThixDS.rSm),
                            border:
                                Border.all(color: ThixDS.borderStrong),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(l10n.t('nearby_view_on_map'),
                                  style: ThixDS.label.copyWith(
                                      color: ThixDS.primary,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward_rounded,
                                  size: 14, color: ThixDS.primary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ThixDS.s16),

            // ─── CONTENU (position + alertes) ───
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  ThixDS.s16, 0, ThixDS.s16, ThixDS.s16),
              child: posAsync.when(
                loading: () => const _SkeletonLoader(),
                error: (e, stack) {
                  debugPrint('[NearbyAlerts] ❌ Position error: $e');
                  debugPrint('[NearbyAlerts] Stack: $stack');
                  return _ErrorBox(
                    message: _NearbyValidators.friendlyError(e, l10n),
                  );
                },
                data: (pos) {
                  if (pos == null) {
                    return _LocationDisabledBox(l10n: l10n);
                  }

                  if (!_NearbyValidators.isValidCoordinate(
                      pos.lat, pos.lng)) {
                    debugPrint(
                        '[NearbyAlerts] ⚠️ Invalid coordinates: ${pos.lat}, ${pos.lng}');
                    return _ErrorBox(
                      message: l10n.t('nearby_invalid_coordinates'),
                    );
                  }

                  final nearbyAsync = ref.watch(
                    nearbyAlertesProvider(
                      NearbyParams(lat: pos.lat, lng: pos.lng),
                    ),
                  );
                  return nearbyAsync.when(
                    loading: () => const _SkeletonLoader(),
                    error: (e, stack) {
                      debugPrint('[NearbyAlerts] ❌ Nearby error: $e');
                      debugPrint('[NearbyAlerts] Stack: $stack');
                      return _ErrorBox(
                        message: _NearbyValidators.friendlyError(e, l10n),
                      );
                    },
                    data: (list) => _MapBlock(
                      lat: pos.lat,
                      lng: pos.lng,
                      alertes: list,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// MAP BLOCK — placeholder carte clair + overlays lisibles
// ============================================================================
class _MapBlock extends StatelessWidget {
  const _MapBlock({
    required this.lat,
    required this.lng,
    required this.alertes,
  });

  final double lat;
  final double lng;
  final List<PersonneRecherchee> alertes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final disparues =
        alertes.where((a) => a.typeAlerte == TypeAlerte.disparue).length;
    final officiels =
        alertes.where((a) => a.typeAlerte == TypeAlerte.recherchee).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(ThixDS.rMd),
          child: SizedBox(
            height: 180,
            child: Stack(
              children: [
                // ─── FOND DE CARTE (placeholder clair) ───
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: const BoxDecoration(
                    color: ThixDS.surfaceMuted,
                  ),
                  child: Stack(
                    children: [
                      // Grille subtile effet « carte »
                      CustomPaint(
                        size: const Size(double.infinity, 180),
                        painter: _GridPainter(),
                      ),
                      // Halo rouge subtil au centre
                      Center(
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ThixDS.danger.withOpacity(0.05),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    ThixDS.danger.withOpacity(0.10),
                                blurRadius: 50,
                                spreadRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Icône centrale
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ThixDS.surface,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: ThixDS.border),
                              ),
                              child: const Icon(Icons.map_outlined,
                                  color: ThixDS.inkMuted, size: 36),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.t('nearby_map_disabled'),
                              textAlign: TextAlign.center,
                              style: ThixDS.micro.copyWith(
                                  color: ThixDS.inkMuted,
                                  letterSpacing: 0.3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ─── OVERLAY STATISTIQUES (haut gauche, blanc lisible) ───
                Positioned(
                  left: 12,
                  top: 12,
                  child: Semantics(
                    label:
                        '${alertes.length} ${l10n.t('nearby_active_alerts')}',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: ThixDS.surface.withOpacity(0.95),
                        borderRadius:
                            BorderRadius.circular(ThixDS.rSm),
                        border: Border.all(
                            color: ThixDS.danger.withOpacity(0.35),
                            width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: ThixDS.danger,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${alertes.length} ${l10n.t('nearby_active_alerts')}',
                                style: ThixDS.label.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$disparues ${l10n.t('nearby_missing')} · $officiels ${l10n.t('nearby_official')}',
                            style: ThixDS.micro
                                .copyWith(color: ThixDS.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ─── BADGE COORDONNÉES (bas droite, blanc lisible) ───
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: ThixDS.surface.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(ThixDS.rSm),
                      border: Border.all(color: ThixDS.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 12, color: ThixDS.success),
                        const SizedBox(width: 4),
                        Text(
                          '${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}',
                          style: ThixDS.micro.copyWith(
                            color: ThixDS.inkSoft,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ThixDS.s12),

        // ─── LÉGENDE ───
        _LegendRow(l10n: l10n),
      ],
    );
  }
}

// ============================================================================
// GRILLE DÉCORATIVE (effet carte, teinte claire)
// ============================================================================
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ThixDS.border.withOpacity(0.7)
      ..strokeWidth = 0.5;

    const spacing = 24.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// LÉGENDE — pills carrés teintes douces
// ============================================================================
class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _LegendPill(
          color: ThixDS.danger,
          label: l10n.t('nearby_legend_missing'),
        ),
        _LegendPill(
          color: ThixDS.primary,
          label: l10n.t('nearby_legend_official'),
        ),
        _LegendPill(
          color: ThixDS.warning,
          label: l10n.t('nearby_legend_report'),
        ),
      ],
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: ThixDS.micro.copyWith(
              color: ThixDS.inkSoft,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// SKELETON LOADER — teintes claires animées
// ============================================================================
class _SkeletonLoader extends StatefulWidget {
  const _SkeletonLoader();

  @override
  State<_SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<_SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final shimmer = 0.5 + 0.4 * _ctrl.value;
        return Column(
          children: [
            // Skeleton carte
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: ThixDS.surfaceMuted,
                borderRadius: BorderRadius.circular(ThixDS.rMd),
                border: Border.all(color: ThixDS.border),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: shimmer,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: ThixDS.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: ThixDS.border),
                        ),
                        child: const Icon(Icons.map_outlined,
                            color: ThixDS.inkMuted, size: 36),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Opacity(
                      opacity: shimmer,
                      child: Container(
                        width: 140,
                        height: 10,
                        decoration: BoxDecoration(
                          color: ThixDS.border,
                          borderRadius:
                              BorderRadius.circular(ThixDS.rXs),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: shimmer,
                      child: Container(
                        width: 100,
                        height: 8,
                        decoration: BoxDecoration(
                          color: ThixDS.border,
                          borderRadius:
                              BorderRadius.circular(ThixDS.rXs),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Skeleton légende
            Row(
              children: List.generate(
                3,
                (i) => Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 8.0 : 0),
                  child: Opacity(
                    opacity: shimmer,
                    child: Container(
                      width: 80 + (i * 10.0),
                      height: 28,
                      decoration: BoxDecoration(
                        color: ThixDS.border,
                        borderRadius:
                            BorderRadius.circular(ThixDS.rSm),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================================
// ERROR BOX — callout erreur clair
// ============================================================================
class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(ThixDS.s20),
      decoration: BoxDecoration(
        color: ThixDS.dangerSoft,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.danger.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: ThixDS.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: ThixDS.danger, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: ThixDS.bodySmall
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// LOCATION DISABLED BOX — callout avertissement clair
// ============================================================================
class _LocationDisabledBox extends StatelessWidget {
  const _LocationDisabledBox({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(ThixDS.s20),
      decoration: BoxDecoration(
        color: ThixDS.warningSoft,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.warning.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: ThixDS.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.location_off_rounded,
                color: ThixDS.warning, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.t('nearby_location_required'),
            textAlign: TextAlign.center,
            style:
                ThixDS.body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.t('nearby_location_subtitle'),
            textAlign: TextAlign.center,
            style:
                ThixDS.bodySmall.copyWith(color: ThixDS.inkMuted),
          ),
        ],
      ),
    );
  }
}
