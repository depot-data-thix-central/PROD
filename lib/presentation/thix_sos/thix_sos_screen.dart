/// ============================================================================
/// THIX SOS — HOMEPAGE (Rouge · Blanc · Glass flou)
/// ----------------------------------------------------------------------------
///  • Fond blanc + halos rouges très doux
///  • Glass flou réel (BackdropFilter) : AppBar, héros, cartes, tuiles
///  • Rouge = identité + urgence, encre sombre pour la hiérarchie
///  • Anneaux pulsés autour du bouton SOS, rail « Dispositifs avancés »
///  • Contrastes AA, Semantics, InkWell + haptique
/// ✅ Logique métier inchangée (listeners, providers, navigation)
/// ✅ GlassBox : API conservée pour compatibilité (blur actif)
/// ============================================================================
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'models/sos_models.dart';
import 'pages/sos_actif_page.dart';
import 'pages/mes_secours_page.dart';
import 'pages/mes_incidents_page.dart';
import 'pages/chambre_crise_page.dart';
import 'pages/chambre_crise_secours_page.dart';
import 'pages/ajouter_secours_page.dart';
import 'providers/sos_providers.dart';
import 'providers/sos_rescue_alert_provider.dart';
import 'widgets/sos_button.dart';
import 'widgets/nearby_alerts_card.dart';

// ============================================================================
// DESIGN TOKENS LOCAUX (rouge · blanc · glass)
// ============================================================================
class _Af {
  _Af._();

  // Surfaces
  static const Color bg = Color(0xFFFAF7F7);
  static const Color white = Color(0xFFFFFFFF);

  // Encres
  static const Color ink = Color(0xFF14131A);
  static const Color inkSoft = Color(0xFF45434F);
  static const Color inkMuted = Color(0xFF6E6B78);
  static const Color slate = Color(0xFF1F2A44);
  static const Color line = Color(0x1A14131A);

  // Rouge (identité + urgence)
  static const Color primary = Color(0xFFE1000F);
  static const Color danger = Color(0xFFE1000F);
  static const Color dangerDeep = Color(0xFFB3000C);
  static const Color rose = Color(0xFFFF6B77);

  // États
  static const Color green = Color(0xFF0E9F5A);
  static const Color gold = Color(0xFFF5A800);

  // Espacements (grille 8pt)
  static const double s4 = 4, s6 = 6, s8 = 8, s10 = 10, s12 = 12;
  static const double s16 = 16, s20 = 20, s24 = 24, s32 = 32;

  // Rayons
  static const double rXs = 8, rSm = 12, rMd = 18, rLg = 24;

  static const EdgeInsets cardPad = EdgeInsets.all(16);
  static const EdgeInsets cardPadLg = EdgeInsets.all(18);

  // Typographie
  static const TextStyle h2 = TextStyle(
      fontSize: 17, fontWeight: FontWeight.w800, color: ink, letterSpacing: -0.2);
  static const TextStyle title = TextStyle(
      fontSize: 15.5, fontWeight: FontWeight.w800, color: ink, letterSpacing: -0.1);
  static const TextStyle body = TextStyle(
      fontSize: 14, fontWeight: FontWeight.w500, color: ink, height: 1.35);
  static const TextStyle bodySmall = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w500, color: ink, height: 1.35);
  static const TextStyle label = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w700, color: ink, height: 1.25);
  static const TextStyle caption = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w500, color: inkMuted, height: 1.3);
  static const TextStyle micro = TextStyle(
      fontSize: 10.5, fontWeight: FontWeight.w800, color: inkMuted, letterSpacing: 0.6);

  static List<BoxShadow> get shadow => [
        BoxShadow(
          color: const Color(0xFF14131A).withValues(alpha: 0.07),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: const Color(0xFF14131A).withValues(alpha: 0.04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
}

// ============================================================================
// HELPERS DE VALIDATION
// ============================================================================
class _ImageValidator {
  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}

// ============================================================================
// FOND — blanc + halos rouges doux (dégradés radiaux, sans coût GPU)
// ============================================================================
class _SosBackdrop extends StatelessWidget {
  const _SosBackdrop();

  Widget _halo(Color c, double size, {double a = 0.18}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [c.withValues(alpha: a), c.withValues(alpha: 0)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFFFFF), Color(0xFFFAF3F3)],
                ),
              ),
            ),
            Positioned(top: -100, left: -90, child: _halo(_Af.danger, 340, a: 0.16)),
            Positioned(top: 90, right: -120, child: _halo(_Af.rose, 320, a: 0.20)),
            Positioned(top: 420, left: -130, child: _halo(_Af.rose, 340, a: 0.16)),
            Positioned(top: 700, right: -110, child: _halo(_Af.danger, 300, a: 0.10)),
            Positioned(bottom: -130, left: -70, child: _halo(_Af.danger, 340, a: 0.12)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CARTE GLASS FLOU (GlassBox — API conservée, `blur` actif)
// ============================================================================
class GlassBox extends StatelessWidget {
  final Widget child;
  final double blur;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;
  final List<BoxShadow>? boxShadow;

  const GlassBox({
    super.key,
    required this.child,
    this.blur = 18,
    this.borderRadius = _Af.rMd,
    this.padding = _Af.cardPad,
    this.color,
    this.border,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow ?? _Af.shadow,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: color,
                gradient: color == null
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.82),
                          Colors.white.withValues(alpha: 0.52),
                        ],
                      )
                    : null,
                borderRadius: radius,
                border: border ??
                    Border.all(
                        color: Colors.white.withValues(alpha: 0.85), width: 1),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CARTE CLIQUABLE RÉUTILISABLE (ripple + sémantique)
// ============================================================================
class _PressableCard extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;
  final double borderRadius;
  final String? semanticLabel;

  const _PressableCard({
    required this.onTap,
    required this.child,
    this.padding = _Af.cardPad,
    this.color,
    this.border,
    this.borderRadius = _Af.rMd,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GlassBox(
        padding: EdgeInsets.zero,
        color: color,
        border: border,
        borderRadius: borderRadius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            splashColor: _Af.primary.withValues(alpha: 0.08),
            highlightColor: _Af.primary.withValues(alpha: 0.05),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PUCE ICÔNE GLASS
// ============================================================================
class _IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  const _IconChip({
    required this.icon,
    required this.color,
    this.size = 36,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_Af.rSm),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.07),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.22), width: 1),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

// ============================================================================
// PILULE DE STATUT
// ============================================================================
class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _Af.s8, vertical: _Af.s4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(_Af.rXs),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: _Af.s6),
          Text(label, style: _Af.micro.copyWith(color: color)),
        ],
      ),
    );
  }
}

// ============================================================================
// EN-TÊTE DE SECTION
// ============================================================================
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? actionText;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconChip(icon: icon, color: color, size: 32, iconSize: 18),
        const SizedBox(width: _Af.s10),
        Expanded(
          child: Text(title,
              style: _Af.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (actionText != null)
          Semantics(
            button: true,
            label: actionText,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(_Af.rSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: _Af.s12, vertical: _Af.s8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    border: Border.all(color: _Af.primary.withValues(alpha: 0.28)),
                    borderRadius: BorderRadius.circular(_Af.rSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(actionText!,
                          style: _Af.label.copyWith(
                              color: _Af.primary, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 14, color: _Af.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// ÉCRAN PRINCIPAL
// ============================================================================
class ThixSosScreen extends ConsumerStatefulWidget {
  const ThixSosScreen({super.key});

  @override
  ConsumerState<ThixSosScreen> createState() => _ThixSosScreenState();
}

class _ThixSosScreenState extends ConsumerState<ThixSosScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contactsAsync = ref.watch(sosContactsProvider);
    final activeAsync = ref.watch(activeSosProvider);
    final triggerState = ref.watch(triggerSosProvider);
    final isTriggering = triggerState.isLoading;

    // ─── Listener : incident actif → chambre de crise (inchangé) ───
    ref.listen<AsyncValue<SosIncident?>>(activeSosProvider, (prev, next) {
      final incident = next.valueOrNull;
      if (incident != null && incident.isActive && mounted) {
        Future.microtask(() {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => ChambreCrisePage(
                  incidentId: incident.id,
                  conversationId: incident.chatConversationId,
                ),
              ),
            );
          }
        });
      }
    });

    // ─── Listener : alerte secours entrante (inchangé) ───
    ref.listen<RescueAlert?>(sosRescueAlertProvider, (prev, next) {
      if (next == null || !mounted) return;
      if (prev != null && prev.incidentId == next.incidentId) return;

      Future.microtask(() {
        if (mounted) {
          HapticFeedback.heavyImpact();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChambreCriseSecoursPage(
                incidentId: next.incidentId,
                victimUserId: next.victimId,
              ),
            ),
          );
        }
      });
    });

    return Scaffold(
      backgroundColor: _Af.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: _SosBackdrop()),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: RefreshIndicator(
                    color: _Af.primary,
                    backgroundColor: Colors.white,
                    onRefresh: () async {
                      ref.invalidate(sosContactsProvider);
                      ref.invalidate(activeSosProvider);
                      ref.invalidate(sosHistoryProvider);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(
                          _Af.s16, _Af.s16, _Af.s16, _Af.s24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ─── 1. BLOC URGENCE (héros) ───
                          _SosHeroCard(
                            enabled: !_isProcessing && !isTriggering,
                            isLoading: _isProcessing || isTriggering,
                            instruction: l10n.t('sos_hold_instruction'),
                            semanticLabel: l10n.t('sos_trigger_button'),
                            onTriggered: () => _handleSosTrigger(context, ref),
                          ),
                          const SizedBox(height: _Af.s32),

                          // ─── 2. MES SECOURS ───
                          _SectionHeader(
                            title: l10n.t('sos_my_rescuers'),
                            icon: Icons.shield_rounded,
                            color: _Af.primary,
                            actionText: l10n.t('common_manage'),
                            onAction: () => _navigateToMesSecours(context),
                          ),
                          const SizedBox(height: _Af.s12),
                          contactsAsync.when(
                            data: (contacts) {
                              final hasPriority =
                                  contacts.any((c) => c.circle == 1);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!hasPriority) ...[
                                    _SetupBanner(
                                      onTap: () =>
                                          _handleCircleTap(context, ref, 1),
                                    ),
                                    const SizedBox(height: _Af.s12),
                                  ],
                                  _UnifiedSecoursCard(
                                    contacts: contacts,
                                    onCircleTap: (circle) =>
                                        _handleCircleTap(context, ref, circle),
                                  ),
                                ],
                              );
                            },
                            loading: () => const _LoadingCard(),
                            error: (e, _) => _ErrorRetryWidget(
                              message: l10n.t('sos_load_error'),
                              onRetry: () =>
                                  ref.invalidate(sosContactsProvider),
                            ),
                          ),
                          const SizedBox(height: _Af.s32),

                          // ─── 3. ALERTES À PROXIMITÉ ───
                          const RepaintBoundary(child: NearbyAlertsCard()),
                          const SizedBox(height: _Af.s32),

                          // ─── 4. ACTIONS RAPIDES (grille 2×2) ───
                          _SectionHeader(
                            title: l10n.t('sos_quick_actions'),
                            icon: Icons.bolt_rounded,
                            color: _Af.slate,
                          ),
                          const SizedBox(height: _Af.s12),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _QuickActionTile(
                                    icon: Icons.location_on_rounded,
                                    label: l10n.t('sos_share_location'),
                                    color: _Af.primary,
                                    onTap: () => _soon(
                                        context, l10n.t('sos_share_location')),
                                  ),
                                ),
                                const SizedBox(width: _Af.s12),
                                Expanded(
                                  child: _QuickActionTile(
                                    icon: Icons.timer_rounded,
                                    label: l10n.t('sos_safe_check'),
                                    color: _Af.slate,
                                    onTap: () =>
                                        _soon(context, l10n.t('sos_safe_check')),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: _Af.s12),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _QuickActionTile(
                                    icon: Icons.route_rounded,
                                    label: l10n.t('sos_my_routes'),
                                    color: _Af.slate,
                                    onTap: () =>
                                        _soon(context, l10n.t('sos_my_routes')),
                                  ),
                                ),
                                const SizedBox(width: _Af.s12),
                                Expanded(
                                  child: _QuickActionTile(
                                    icon: Icons.campaign_rounded,
                                    label: l10n.t('sos_report'),
                                    color: _Af.primary,
                                    onTap: () =>
                                        _soon(context, l10n.t('sos_report')),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: _Af.s32),

                          // ─── 5. DISPOSITIFS AVANCÉS (rail horizontal) ───
                          const _SectionHeader(
                            title: 'Dispositifs avancés',
                            icon: Icons.auto_awesome_rounded,
                            color: _Af.primary,
                          ),
                          const SizedBox(height: _Af.s12),
                          _AdvancedFeaturesRail(
                            onTap: (label) => _soon(context, label),
                          ),
                          const SizedBox(height: _Af.s32),

                          // ─── 6. MODULES ───
                          _CrisisRoomCard(activeAsync: activeAsync),
                          const SizedBox(height: _Af.s12),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _NavCardCompact(
                                    icon: Icons.search_rounded,
                                    title: l10n.t('sos_thix_search'),
                                    subtitle: l10n.t('sos_search_subtitle'),
                                    color: _Af.slate,
                                    onTap: () => _soon(
                                        context, l10n.t('sos_thix_search')),
                                  ),
                                ),
                                const SizedBox(width: _Af.s12),
                                Expanded(
                                  child: _NavCardCompact(
                                    icon: Icons.folder_special_rounded,
                                    title: l10n.t('sos_my_incidents'),
                                    subtitle: l10n.t('sos_incidents_subtitle'),
                                    color: _Af.primary,
                                    onTap: () =>
                                        _navigateToMesIncidents(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: _Af.s32),

                          // ─── 7. PIED DE PAGE ───
                          const _InstitutionalFooter(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── AppBar glass flou ───
  Widget _buildAppBar() {
    return RepaintBoundary(
      child: Semantics(
        header: true,
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: _Af.s16, vertical: _Af.s12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.62),
                border: Border(
                  bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.9), width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: _Af.s8, vertical: _Af.s4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_Af.danger, _Af.dangerDeep],
                      ),
                      borderRadius: BorderRadius.circular(_Af.rXs),
                      boxShadow: [
                        BoxShadow(
                          color: _Af.danger.withValues(alpha: 0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Text(
                      'SOS',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 1.0),
                    ),
                  ),
                  const SizedBox(width: _Af.s8),
                  const Text(
                    'THIX',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _Af.ink,
                        letterSpacing: 1.2),
                  ),
                  const SizedBox(width: _Af.s12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: _Af.s10, vertical: _Af.s6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.75),
                          border: Border.all(color: _Af.line),
                          borderRadius: BorderRadius.circular(_Af.rSm),
                        ),
                        child: Text(
                          'CONNECTER • PROTÉGER • AGIR',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _Af.micro.copyWith(color: _Af.inkSoft),
                        ),
                      ),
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

  // ─── Déclenchement SOS (logique inchangée) ───
  Future<void> _handleSosTrigger(BuildContext context, WidgetRef ref) async {
    if (_isProcessing || !mounted) return;

    setState(() => _isProcessing = true);
    HapticFeedback.heavyImpact();

    try {
      final incident = await ref.read(triggerSosProvider.notifier).trigger();

      if (incident != null && mounted) {
        ref.read(sosHeartbeatControllerProvider.notifier).start(incident.id);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ChambreCrisePage(
              incidentId: incident.id,
              conversationId: incident.chatConversationId,
            ),
          ),
        );
      } else if (mounted) {
        final err = ref.read(triggerSosProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: _Af.s12),
                Expanded(
                  child: Text(
                    err?.toString() ??
                        AppLocalizations.of(context).t('sos_trigger_error'),
                    style: _Af.body.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: _Af.danger,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_Af.rSm)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _handleCircleTap(BuildContext context, WidgetRef ref, int circle) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AjouterSecoursPage(initialCircle: circle)),
    ).then((ok) {
      if (ok == true && mounted) ref.invalidate(sosContactsProvider);
    });
  }

  void _navigateToMesSecours(BuildContext context) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MesSecoursPage()),
    );
  }

  void _navigateToMesIncidents(BuildContext context) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MesIncidentsPage()),
    );
  }

  static void _soon(BuildContext context, String label) {
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.hourglass_empty_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: _Af.s12),
            Expanded(
              child: Text(
                '$label — bientôt disponible',
                style: _Af.body
                    .copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: _Af.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_Af.rSm)),
      ),
    );
  }
}

// ============================================================================
// BLOC URGENCE (héros) — statut, anneaux pulsés, bouton SOS, réassurance
// ============================================================================
class _SosHeroCard extends StatefulWidget {
  final bool enabled;
  final bool isLoading;
  final String instruction;
  final String semanticLabel;
  final Future<void> Function() onTriggered;

  const _SosHeroCard({
    required this.enabled,
    required this.isLoading,
    required this.instruction,
    required this.semanticLabel,
    required this.onTriggered,
  });

  @override
  State<_SosHeroCard> createState() => _SosHeroCardState();
}

class _SosHeroCardState extends State<_SosHeroCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring;

  @override
  void initState() {
    super.initState();
    _ring = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  Widget _ringWidget(double phase) {
    final size = 190 + 96 * phase;
    final opacity = 0.28 * (1 - phase);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: _Af.danger.withValues(alpha: opacity), width: 2),
        color: _Af.danger.withValues(alpha: opacity * 0.18),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      blur: 22,
      borderRadius: _Af.rLg,
      padding: const EdgeInsets.fromLTRB(
          _Af.s20, _Af.s16, _Af.s20, _Af.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _IconChip(
                  icon: Icons.emergency_share_rounded, color: _Af.danger),
              const SizedBox(width: _Af.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Alerte d’urgence', style: _Af.title),
                    const SizedBox(height: 2),
                    Text(
                      'Déclenchement du réseau de secours',
                      style: _Af.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _Af.s8),
              _StatusPill(
                label: widget.isLoading ? 'TRANSMISSION…' : 'VEILLE ACTIVE',
                color: widget.isLoading ? _Af.gold : _Af.green,
              ),
            ],
          ),
          const SizedBox(height: _Af.s16),
          const Divider(height: 1, color: _Af.line),
          const SizedBox(height: _Af.s16),
          SizedBox(
            height: 290,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _ring,
                    builder: (context, _) {
                      final t = _ring.value;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          _ringWidget(t),
                          _ringWidget((t + 0.5) % 1.0),
                        ],
                      );
                    },
                  ),
                ),
                Semantics(
                  button: true,
                  label: widget.semanticLabel,
                  child: SosButton(
                    enabled: widget.enabled,
                    isLoading: widget.isLoading,
                    onTriggered: widget.onTriggered,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: _Af.s4),
          Text(
            widget.instruction,
            textAlign: TextAlign.center,
            style: _Af.label.copyWith(color: _Af.inkSoft),
          ),
          const SizedBox(height: _Af.s16),
          Container(
            padding: const EdgeInsets.all(_Af.s12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
              borderRadius: BorderRadius.circular(_Af.rSm),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 16, color: _Af.inkMuted),
                const SizedBox(width: _Af.s8),
                Expanded(
                  child: Text(
                    'Votre position n’est partagée qu’avec vos secours, uniquement pendant l’alerte.',
                    style: _Af.caption.copyWith(color: _Af.inkSoft),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// RAIL « DISPOSITIFS AVANCÉS » — 5 fonctionnalités (aperçu)
// ============================================================================
class _AdvancedFeature {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _AdvancedFeature({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });
}

class _AdvancedFeaturesRail extends StatelessWidget {
  final void Function(String label) onTap;
  const _AdvancedFeaturesRail({required this.onTap});

  static const List<_AdvancedFeature> _features = [
    _AdvancedFeature(
      icon: Icons.sensors_rounded,
      color: _Af.primary,
      title: 'Zones sécurisées',
      subtitle: 'Mode renforcé automatique à l’entrée d’un lieu à forte affluence.',
    ),
    _AdvancedFeature(
      icon: Icons.groups_rounded,
      color: _Af.slate,
      title: 'Radar de foule',
      subtitle: 'Densité en temps réel et sorties les moins saturées.',
    ),
    _AdvancedFeature(
      icon: Icons.translate_rounded,
      color: _Af.primary,
      title: 'SOS multilingue',
      subtitle: 'Message d’urgence traduit automatiquement pour les secours locaux.',
    ),
    _AdvancedFeature(
      icon: Icons.directions_walk_rounded,
      color: _Af.slate,
      title: 'Retour sécurisé',
      subtitle: 'Trajet partagé en direct, alerte si déviation ou arrêt prolongé.',
    ),
    _AdvancedFeature(
      icon: Icons.qr_code_2_rounded,
      color: _Af.primary,
      title: 'Carte vitale QR',
      subtitle: 'Infos médicales et contacts lisibles hors ligne par un secouriste.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 168,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          itemCount: _features.length,
          separatorBuilder: (_, __) => const SizedBox(width: _Af.s12),
          itemBuilder: (context, i) {
            final f = _features[i];
            return SizedBox(
              width: 212,
              child: _PressableCard(
                semanticLabel: f.title,
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap(f.title);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _IconChip(icon: f.icon, color: f.color),
                        const Spacer(),
                        _StatusPill(label: 'BIENTÔT', color: f.color),
                      ],
                    ),
                    const SizedBox(height: _Af.s12),
                    Text(f.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _Af.label.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        f.subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _Af.caption,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================================
// BANDEAU DE CONFIGURATION (cercle prioritaire vide)
// ============================================================================
class _SetupBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _SetupBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Configurer le cercle prioritaire',
      child: GlassBox(
        padding: EdgeInsets.zero,
        borderRadius: _Af.rSm,
        color: _Af.gold.withValues(alpha: 0.14),
        border: Border.all(color: _Af.gold.withValues(alpha: 0.40)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            borderRadius: BorderRadius.circular(_Af.rSm),
            child: Padding(
              padding: const EdgeInsets.all(_Af.s12),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      size: 22, color: _Af.gold),
                  const SizedBox(width: _Af.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cercle prioritaire à compléter',
                            style: _Af.label),
                        const SizedBox(height: 2),
                        Text(
                          'Ajoutez un proche de confiance pour garantir une alerte efficace.',
                          style: _Af.caption.copyWith(color: _Af.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: _Af.s8),
                  const Icon(Icons.chevron_right_rounded,
                      size: 22, color: _Af.gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CARTE DE CHARGEMENT
// ============================================================================
class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      child: SizedBox(
        height: 140,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    strokeWidth: 3, color: _Af.primary),
              ),
              const SizedBox(height: _Af.s12),
              Text('Chargement de vos secours…', style: _Af.caption),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CARTE CHAMBRE DE CRISE (animation pilotée par cycle de vie — conservée)
// ============================================================================
class _CrisisRoomCard extends ConsumerStatefulWidget {
  final AsyncValue<SosIncident?> activeAsync;
  const _CrisisRoomCard({required this.activeAsync});

  @override
  ConsumerState<_CrisisRoomCard> createState() => _CrisisRoomCardState();
}

class _CrisisRoomCardState extends ConsumerState<_CrisisRoomCard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulse;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _updateAnimationState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _isVisible = state == AppLifecycleState.resumed;
    });
    _updateAnimationState();
  }

  void _updateAnimationState() {
    final alert = ref.read(sosRescueAlertProvider);
    if (alert != null && _isVisible && mounted) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void didUpdateWidget(_CrisisRoomCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateAnimationState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    ref.listen<RescueAlert?>(sosRescueAlertProvider, (prev, next) {
      _updateAnimationState();
    });
    final alert = ref.watch(sosRescueAlertProvider);

    // ─── État : alerte de secours active ───
    if (alert != null) {
      return Semantics(
        button: true,
        label: '${l10n.t('sos_open_crisis_room')} ${alert.publicId}',
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final v = _pulse.value;
              return Container(
                decoration: BoxDecoration(
                  color: _Af.danger.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(_Af.rMd),
                  border: Border.all(
                    color: _Af.danger.withValues(alpha: 0.35 + 0.35 * v),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _Af.danger.withValues(alpha: 0.08 + 0.14 * v),
                      blurRadius: 10 + 10 * v,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openRescueRoom(context, alert),
                borderRadius: BorderRadius.circular(_Af.rMd),
                child: Padding(
                  padding: _Af.cardPadLg,
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _Af.danger,
                              borderRadius: BorderRadius.circular(_Af.rSm),
                            ),
                            child: const Icon(Icons.shield_rounded,
                                color: Colors.white, size: 24),
                          ),
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _Af.dangerDeep,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: _Af.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.t('sos_active_crisis'), style: _Af.title),
                            const SizedBox(height: 4),
                            Text(
                              '${alert.publicId}'
                              '${alert.victimName != null ? ' • ${alert.victimName}' : ''}',
                              style: _Af.bodySmall.copyWith(
                                  color: _Af.inkSoft,
                                  fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.t('sos_rescue_instructions'),
                              style: _Af.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: _Af.s8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: _Af.s12, vertical: _Af.s8),
                        decoration: BoxDecoration(
                          color: _Af.danger,
                          borderRadius: BorderRadius.circular(_Af.rSm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.t('common_open'),
                              style: _Af.label.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 14, color: Colors.white),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // ─── État : repos ───
    return _PressableCard(
      semanticLabel: l10n.t('sos_crisis_room'),
      onTap: () => _handleCrisisRoomTap(context),
      padding: _Af.cardPadLg,
      border: Border.all(color: _Af.danger.withValues(alpha: 0.28), width: 1),
      child: Row(
        children: [
          const _IconChip(
              icon: Icons.shield_rounded,
              color: _Af.danger,
              size: 44,
              iconSize: 24),
          const SizedBox(width: _Af.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.t('sos_crisis_room'), style: _Af.title),
                const SizedBox(height: 4),
                Text(
                  l10n.t('sos_crisis_room_subtitle'),
                  style: _Af.bodySmall.copyWith(color: _Af.inkMuted),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded,
              color: _Af.inkMuted, size: 14),
        ],
      ),
    );
  }

  void _handleCrisisRoomTap(BuildContext context) {
    if (!mounted) return;
    HapticFeedback.lightImpact();

    final incident = widget.activeAsync.valueOrNull;
    if (incident != null && incident.isActive) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ChambreCrisePage(incidentId: incident.id)),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MesIncidentsPage()),
      );
    }
  }

  void _openRescueRoom(BuildContext context, RescueAlert alert) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChambreCriseSecoursPage(
          incidentId: alert.incidentId,
          victimUserId: alert.victimId,
        ),
      ),
    );
  }
}

// ============================================================================
// CARTE « MES SECOURS » — 3 cercles, avatars, badge numéroté
// ============================================================================
class _UnifiedSecoursCard extends HookConsumerWidget {
  final List<dynamic> contacts;
  final Function(int) onCircleTap;

  const _UnifiedSecoursCard({
    required this.contacts,
    required this.onCircleTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsByCircle = useMemoized(() {
      return {
        1: contacts.where((c) => c.circle == 1).toList(),
        2: contacts.where((c) => c.circle == 2).toList(),
        3: contacts.where((c) => c.circle == 3).toList(),
      };
    }, [contacts]);

    final l10n = AppLocalizations.of(context);

    return GlassBox(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildRow(context, 1, l10n.t('sos_circle_1'), contactsByCircle[1]!),
          const Divider(height: 1, indent: 68, color: _Af.line),
          _buildRow(context, 2, l10n.t('sos_circle_2'), contactsByCircle[2]!),
          const Divider(height: 1, indent: 68, color: _Af.line),
          _buildRow(context, 3, l10n.t('sos_circle_3'), contactsByCircle[3]!),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, int level, String title,
      List<dynamic> circleContacts) {
    final count = circleContacts.length;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: Colors.transparent,
      child: Semantics(
        button: true,
        label: '$title, $count ${l10n.t('sos_rescuers')}',
        child: InkWell(
          onTap: () => onCircleTap(level),
          splashColor: _Af.primary.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: _Af.s16, vertical: _Af.s16),
            child: Row(
              children: [
                _CircleBadge(level: level),
                const SizedBox(width: _Af.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: _Af.body.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? l10n.t('sos_no_rescuers')
                            : '$count ${l10n.t('sos_rescuers')}',
                        style: _Af.caption.copyWith(
                          color: count == 0 ? _Af.danger : _Af.inkMuted,
                          fontWeight:
                              count == 0 ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (count > 0) _buildAvatars(circleContacts),
                if (count > 0) const SizedBox(width: _Af.s12),
                const Icon(Icons.chevron_right_rounded,
                    color: _Af.inkMuted, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatars(List<dynamic> circleContacts) {
    final displayContacts = circleContacts.take(3).toList();
    const double avatarSize = 28.0;
    const double overlap = 14.0;

    return SizedBox(
      width: avatarSize + (displayContacts.length - 1) * overlap,
      height: avatarSize,
      child: Stack(
        children: List.generate(displayContacts.length, (index) {
          final contact = displayContacts[index];

          String? imageUrl;
          try {
            imageUrl = contact.avatarUrl ?? contact.photoUrl;
          } catch (_) {}

          final isValidImage = _ImageValidator.isValidUrl(imageUrl);

          return Positioned(
            right: index * overlap,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: CircleAvatar(
                radius: (avatarSize / 2) - 2,
                backgroundColor: _Af.primary.withValues(alpha: 0.12),
                backgroundImage: isValidImage ? NetworkImage(imageUrl!) : null,
                child: !isValidImage
                    ? const Icon(Icons.person_rounded,
                        size: 14, color: _Af.primary)
                    : null,
              ),
            ),
          );
        }).reversed.toList(),
      ),
    );
  }
}

// ─── Badge numéroté de cercle ───
class _CircleBadge extends StatelessWidget {
  final int level;
  const _CircleBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Border? border;
    final List<BoxShadow>? shadow;

    switch (level) {
      case 1:
        bg = _Af.danger;
        fg = Colors.white;
        border = null;
        shadow = [
          BoxShadow(
            color: _Af.danger.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ];
        break;
      case 2:
        bg = _Af.primary.withValues(alpha: 0.10);
        fg = _Af.primary;
        border = Border.all(color: _Af.primary.withValues(alpha: 0.25));
        shadow = null;
        break;
      default:
        bg = Colors.white.withValues(alpha: 0.8);
        fg = _Af.inkSoft;
        border = Border.all(color: _Af.line);
        shadow = null;
    }

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: border,
        boxShadow: shadow,
      ),
      child: Center(
        child: Text(
          level.toString(),
          style: _Af.title.copyWith(color: fg),
        ),
      ),
    );
  }
}

// ============================================================================
// ACTION RAPIDE — tuile de grille 2×2
// ============================================================================
class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableCard(
      semanticLabel: label,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      padding: const EdgeInsets.all(_Af.s12),
      child: Row(
        children: [
          _IconChip(icon: icon, color: color),
          const SizedBox(width: _Af.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _Af.label,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CARTE DE NAVIGATION COMPACTE (hauteurs égalisées via IntrinsicHeight)
// ============================================================================
class _NavCardCompact extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _NavCardCompact({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableCard(
      semanticLabel: title,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconChip(icon: icon, color: color, size: 40, iconSize: 22),
          const SizedBox(height: _Af.s12),
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _Af.label.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: _Af.caption),
          const Spacer(),
          const SizedBox(height: _Af.s8),
          Icon(Icons.arrow_forward_rounded, size: 16, color: color),
        ],
      ),
    );
  }
}

// ============================================================================
// ERREUR + RETRY
// ============================================================================
class _ErrorRetryWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRetryWidget({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassBox(
      color: _Af.danger.withValues(alpha: 0.08),
      border: Border.all(color: _Af.danger.withValues(alpha: 0.28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: _Af.danger, size: 28),
          ),
          const SizedBox(height: _Af.s12),
          Text(message, style: _Af.body, textAlign: TextAlign.center),
          const SizedBox(height: _Af.s16),
          Semantics(
            button: true,
            label: l10n.t('common_retry'),
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                onRetry();
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(l10n.t('common_retry')),
              style: ElevatedButton.styleFrom(
                backgroundColor: _Af.danger,
                foregroundColor: Colors.white,
                elevation: 0,
                textStyle: _Af.label.copyWith(fontWeight: FontWeight.w800),
                padding: const EdgeInsets.symmetric(
                    horizontal: _Af.s20, vertical: _Af.s12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_Af.rSm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// PIED DE PAGE
// ============================================================================
class _InstitutionalFooter extends StatelessWidget {
  const _InstitutionalFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, color: _Af.line),
        const SizedBox(height: _Af.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined,
                size: 14, color: _Af.inkMuted),
            const SizedBox(width: _Af.s6),
            Flexible(
              child: Text(
                'THIX SOS — Plateforme de sécurité citoyenne',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _Af.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: _Af.s4),
        Text(
          'THIX HUB',
          style: _Af.micro.copyWith(
            color: _Af.inkMuted.withValues(alpha: 0.85),
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
