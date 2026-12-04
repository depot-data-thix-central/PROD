/// THIX SOS — Homepage « Blanc Dépoli »
/// ✅ Charte claire : fond blanc, verre dépoli lumineux, composition centrée
/// ✅ Logique métier inchangée : listeners Riverpod, haptique, lifecycle, sécurité
/// ✅ Fix : pulse de la carte crise déclenché dès l'arrivée de l'alerte (ref.listen)
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thix_id/core/theme/thix_design_policy.dart';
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
// HELPERS DE VALIDATION
// ============================================================================
class _ImageValidator {
  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }
}

// ============================================================================
// VERRE DÉPOLI LUMINEUX (composant réutilisable)
// ============================================================================
class GlassBox extends StatelessWidget {
  final Widget child;
  final double blur;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;
  final List<BoxShadow>? shadow;

  const GlassBox({
    super.key,
    required this.child,
    this.blur = ThixPolicy.glassBlur,
    this.borderRadius = ThixPolicy.rLg,
    this.padding = ThixPolicy.cardPadding,
    this.color,
    this.border,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      // Ombre portée HORS du clip (sinon elle serait coupée)
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: shadow ?? ThixPolicy.shadowSoft,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: color ?? ThixPolicy.glassColor,
                borderRadius: BorderRadius.circular(borderRadius),
                border: border ?? Border.all(color: ThixPolicy.glassBorder),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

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
      backgroundColor: ThixPolicy.canvas,
      body: Stack(
        children: [
          // ─── HALO ROSE CENTRÉ (signal d'urgence, très diffus) ───
          Positioned(
            top: -150,
            left: 0,
            right: 0,
            child: Center(
              child: RepaintBoundary(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ThixPolicy.danger.withOpacity(0.08),
                    boxShadow: [
                      BoxShadow(
                        color: ThixPolicy.danger.withOpacity(0.10),
                        blurRadius: 130,
                        spreadRadius: 60,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // ─── HALO INDIGO BAS (équilibre froid) ───
          Positioned(
            bottom: -140,
            left: 0,
            right: 0,
            child: Center(
              child: RepaintBoundary(
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ThixPolicy.primary.withOpacity(0.06),
                    boxShadow: [
                      BoxShadow(
                        color: ThixPolicy.primary.withOpacity(0.08),
                        blurRadius: 110,
                        spreadRadius: 50,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: RefreshIndicator(
                    color: ThixPolicy.danger,
                    backgroundColor: ThixPolicy.paper,
                    onRefresh: () async {
                      ref.invalidate(sosContactsProvider);
                      ref.invalidate(activeSosProvider);
                      ref.invalidate(sosHistoryProvider);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(
                        ThixPolicy.s16,
                        ThixPolicy.s24,
                        ThixPolicy.s16,
                        ThixPolicy.s40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ─── HÉRO : BOUTON SOS CENTRAL ───
                          Center(
                            child: Semantics(
                              button: true,
                              label: l10n.t('sos_trigger_button'),
                              child: SosButton(
                                enabled: !_isProcessing && !isTriggering,
                                isLoading: _isProcessing || isTriggering,
                                onTriggered: () =>
                                    _handleSosTrigger(context, ref),
                              ),
                            ),
                          ),
                          const SizedBox(height: ThixPolicy.s12),
                          Text(
                            l10n.t('sos_hold_instruction'),
                            textAlign: TextAlign.center,
                            style: ThixPolicy.labelStyle.copyWith(
                              color: ThixPolicy.inkMuted,
                              fontWeight: ThixPolicy.medium,
                            ),
                          ),
                          const SizedBox(height: ThixPolicy.s40),

                          // ─── MES SECOURS (3 tuiles centrées) ───
                          _buildSectionHeader(
                            l10n.t('sos_my_rescuers'),
                            Icons.shield_rounded,
                            accent: ThixPolicy.danger,
                            actionText: l10n.t('common_manage'),
                            onAction: () => _navigateToMesSecours(context),
                          ),
                          const SizedBox(height: ThixPolicy.s16),
                          contactsAsync.when(
                            data: (contacts) => _UnifiedSecoursCard(
                              contacts: contacts,
                              onCircleTap: (circle) =>
                                  _handleCircleTap(context, ref, circle),
                            ),
                            loading: () => Container(
                              height: 160,
                              alignment: Alignment.center,
                              child: const CircularProgressIndicator(
                                  color: ThixPolicy.danger, strokeWidth: 3),
                            ),
                            error: (e, _) => _ErrorRetryWidget(
                              message: l10n.t('sos_load_error'),
                              onRetry: () =>
                                  ref.invalidate(sosContactsProvider),
                            ),
                          ),
                          const SizedBox(height: ThixPolicy.s32),

                          // ─── ALERTES À PROXIMITÉ ───
                          const RepaintBoundary(child: NearbyAlertsCard()),
                          const SizedBox(height: ThixPolicy.s32),

                          // ─── ACTIONS RAPIDES (Wrap centré) ───
                          _buildSectionHeader(
                            l10n.t('sos_quick_actions'),
                            Icons.flash_on_rounded,
                            accent: ThixPolicy.warning,
                          ),
                          const SizedBox(height: ThixPolicy.s16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: ThixPolicy.s10,
                            runSpacing: ThixPolicy.s10,
                            children: [
                              _QuickActionChip(
                                icon: Icons.location_on_rounded,
                                label: l10n.t('sos_share_location'),
                                color: ThixPolicy.success,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_share_location')),
                              ),
                              _QuickActionChip(
                                icon: Icons.timer_rounded,
                                label: l10n.t('sos_safe_check'),
                                color: ThixPolicy.primary,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_safe_check')),
                              ),
                              _QuickActionChip(
                                icon: Icons.route_rounded,
                                label: l10n.t('sos_my_routes'),
                                color: ThixPolicy.warning,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_my_routes')),
                              ),
                              _QuickActionChip(
                                icon: Icons.campaign_rounded,
                                label: l10n.t('sos_report'),
                                color: ThixPolicy.gold,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_report')),
                              ),
                            ],
                          ),
                          const SizedBox(height: ThixPolicy.s32),

                          // ─── MODULES ───
                          _CrisisRoomCard(activeAsync: activeAsync),
                          const SizedBox(height: ThixPolicy.s12),
                          Row(
                            children: [
                              Expanded(
                                child: _NavCardCompact(
                                  icon: Icons.search_rounded,
                                  title: l10n.t('sos_thix_search'),
                                  subtitle: l10n.t('sos_search_subtitle'),
                                  color: ThixPolicy.primary,
                                  onTap: () =>
                                      _soon(context, l10n.t('sos_thix_search')),
                                ),
                              ),
                              const SizedBox(width: ThixPolicy.s12),
                              Expanded(
                                child: _NavCardCompact(
                                  icon: Icons.folder_special_rounded,
                                  title: l10n.t('sos_my_incidents'),
                                  subtitle: l10n.t('sos_incidents_subtitle'),
                                  color: ThixPolicy.success,
                                  onTap: () => _navigateToMesIncidents(context),
                                ),
                              ),
                            ],
                          ),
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

  // ─── EN-TÊTRE CENTRÉ, VERRE LUMINEUX ───
  Widget _buildAppBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
              horizontal: ThixPolicy.s16, vertical: ThixPolicy.s12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withOpacity(0.92),
                Colors.white.withOpacity(0.78),
              ],
            ),
            border: const Border(
              bottom: BorderSide(color: ThixPolicy.hairline),
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: ThixPolicy.s8, vertical: ThixPolicy.s4),
                    decoration: BoxDecoration(
                      color: ThixPolicy.danger,
                      borderRadius: BorderRadius.circular(ThixPolicy.rXs),
                      boxShadow: [
                        BoxShadow(
                          color: ThixPolicy.danger.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text('SOS',
                        style: ThixPolicy.h3Style.copyWith(
                            color: Colors.white,
                            fontWeight: ThixPolicy.bold,
                            letterSpacing: 1.0)),
                  ),
                  const SizedBox(width: ThixPolicy.s6),
                  Text('THIX',
                      style: ThixPolicy.h3Style.copyWith(
                          color: ThixPolicy.ink,
                          fontWeight: ThixPolicy.regular,
                          letterSpacing: 1.5)),
                ],
              ),
              const SizedBox(height: ThixPolicy.s6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: ThixPolicy.s10, vertical: ThixPolicy.s4),
                decoration: BoxDecoration(
                  color: ThixPolicy.canvas,
                  borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                  border: Border.all(color: ThixPolicy.hairline),
                ),
                child: Text('CONNECTER • PROTÉGER • AGIR',
                    style: ThixPolicy.microStyle.copyWith(
                        color: ThixPolicy.inkSoft,
                        fontWeight: ThixPolicy.bold,
                        letterSpacing: 0.8)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── EN-TÊTE DE SECTION CENTRÉ (icône → titre → action) ───
  Widget _buildSectionHeader(String text, IconData icon,
      {Color accent = ThixPolicy.ink,
      String? actionText,
      VoidCallback? onAction}) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: ThixPolicy.tint(accent),
            borderRadius: BorderRadius.circular(ThixPolicy.rSm),
          ),
          child: Icon(icon, size: 18, color: accent),
        ),
        const SizedBox(height: ThixPolicy.s10),
        Text(text,
            textAlign: TextAlign.center,
            style: ThixPolicy.h2Style.copyWith(color: ThixPolicy.ink)),
        if (actionText != null) ...[
          const SizedBox(height: ThixPolicy.s10),
          Semantics(
            button: true,
            label: actionText,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: ThixPolicy.s16, vertical: ThixPolicy.s8),
                  decoration: BoxDecoration(
                    color: ThixPolicy.paper,
                    borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                    border: Border.all(color: ThixPolicy.hairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(actionText,
                          style: ThixPolicy.labelStyle.copyWith(
                              color: ThixPolicy.ink,
                              fontWeight: ThixPolicy.bold)),
                      const SizedBox(width: ThixPolicy.s6),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 12, color: ThixPolicy.inkSoft),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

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
                const Icon(Icons.error_outline_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    err?.toString() ??
                        AppLocalizations.of(context).t('sos_trigger_error'),
                    style: ThixPolicy.bodyStyle.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: ThixPolicy.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThixPolicy.rMd)),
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
                color: ThixPolicy.inkSoft, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text('$label — bientôt disponible',
                  style: ThixPolicy.bodyStyle.copyWith(
                      color: ThixPolicy.ink, fontWeight: ThixPolicy.bold)),
            ),
          ],
        ),
        backgroundColor: ThixPolicy.paper,
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          side: const BorderSide(color: ThixPolicy.hairline),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// CARTE CHAMBRE DE CRISE — centrée, claire (pulse corrigé)
// ─────────────────────────────────────────────────────────────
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
      _pulse.repeat(reverse: true);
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

    // ✅ FIX : démarre/arrête le pulse dès que l'alerte change (pas seulement
    // au didUpdateWidget du parent).
    ref.listen<RescueAlert?>(
        sosRescueAlertProvider, (prev, next) => _updateAnimationState());
    final alert = ref.watch(sosRescueAlertProvider);

    // ─── ÉTAT ALERTE : rose pâle pulsé, contenu centré ───
    if (alert != null) {
      return Semantics(
        button: true,
        label: '${l10n.t('sos_open_crisis_room')} ${alert.publicId}',
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            return GestureDetector(
              onTap: () => _openRescueRoom(context, alert),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: ThixPolicy.cardPaddingLarge,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFFFF1F2),
                      Color.lerp(const Color(0xFFFFF1F2),
                          const Color(0xFFFFE4E6), _pulse.value)!,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(ThixPolicy.rXl),
                  border: Border.all(
                    color: ThixPolicy.danger
                        .withOpacity(0.35 + 0.35 * _pulse.value),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ThixPolicy.danger
                          .withOpacity(0.12 + 0.18 * _pulse.value),
                      blurRadius: 20 + 12 * _pulse.value,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: ThixPolicy.danger,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.shield_rounded,
                              color: Colors.white, size: 26),
                        ),
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: ThixPolicy.danger, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: ThixPolicy.s12),
                    Text(
                      l10n.t('sos_active_crisis'),
                      textAlign: TextAlign.center,
                      style: ThixPolicy.titleStyle.copyWith(
                        color: ThixPolicy.dangerDeep,
                        fontWeight: ThixPolicy.bold,
                      ),
                    ),
                    const SizedBox(height: ThixPolicy.s4),
                    Text(
                      '${alert.publicId}'
                      '${alert.victimName != null ? ' • ${alert.victimName}' : ''}',
                      textAlign: TextAlign.center,
                      style: ThixPolicy.bodySmallStyle
                          .copyWith(color: ThixPolicy.inkSoft),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: ThixPolicy.s2),
                    Text(
                      l10n.t('sos_rescue_instructions'),
                      textAlign: TextAlign.center,
                      style: ThixPolicy.microStyle
                          .copyWith(color: ThixPolicy.inkMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: ThixPolicy.s16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: ThixPolicy.s20, vertical: ThixPolicy.s10),
                      decoration: BoxDecoration(
                        color: ThixPolicy.paper,
                        borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                        boxShadow: ThixPolicy.shadowSoft,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.t('common_open'),
                            style: ThixPolicy.labelStyle.copyWith(
                              color: ThixPolicy.dangerDeep,
                              fontWeight: ThixPolicy.bold,
                            ),
                          ),
                          const SizedBox(width: ThixPolicy.s6),
                          const Icon(Icons.arrow_forward_rounded,
                              size: 14, color: ThixPolicy.dangerDeep),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    // ─── ÉTAT REPOS : verre blanc, colonne centrée ───
    return Semantics(
      button: true,
      label: l10n.t('sos_crisis_room'),
      child: GestureDetector(
        onTap: () => _handleCrisisRoomTap(context),
        child: GlassBox(
          border: Border.all(
              color: ThixPolicy.danger.withOpacity(0.20), width: 1),
          padding: ThixPolicy.cardPaddingLarge,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: ThixPolicy.tint(ThixPolicy.danger),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded,
                    color: ThixPolicy.danger, size: 26),
              ),
              const SizedBox(height: ThixPolicy.s12),
              Text(l10n.t('sos_crisis_room'),
                  textAlign: TextAlign.center,
                  style: ThixPolicy.titleStyle.copyWith(
                      color: ThixPolicy.ink, fontWeight: ThixPolicy.bold)),
              const SizedBox(height: ThixPolicy.s4),
              Text(l10n.t('sos_crisis_room_subtitle'),
                  textAlign: TextAlign.center,
                  style: ThixPolicy.bodySmallStyle
                      .copyWith(color: ThixPolicy.inkSoft)),
              const SizedBox(height: ThixPolicy.s16),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: ThixPolicy.s20, vertical: ThixPolicy.s10),
                decoration: BoxDecoration(
                  color: ThixPolicy.tint(ThixPolicy.danger, 0.06),
                  borderRadius: BorderRadius.circular(ThixPolicy.rFull),
                  border: Border.all(
                      color: ThixPolicy.danger.withOpacity(0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.t('common_open'),
                        style: ThixPolicy.labelStyle.copyWith(
                            color: ThixPolicy.danger,
                            fontWeight: ThixPolicy.bold)),
                    const SizedBox(width: ThixPolicy.s6),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 14, color: ThixPolicy.danger),
                  ],
                ),
              ),
            ],
          ),
        ),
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

// ───────────────────────── MES SECOURS : 3 tuiles centrées ─────────────────────────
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
      padding: const EdgeInsets.symmetric(vertical: ThixPolicy.s16),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
                child: _buildTile(
                    context, 1, l10n.t('sos_circle_1'), contactsByCircle[1]!)),
            const VerticalDivider(
                width: 1, thickness: 1, indent: 8, endIndent: 8,
                color: ThixPolicy.hairline),
            Expanded(
                child: _buildTile(
                    context, 2, l10n.t('sos_circle_2'), contactsByCircle[2]!)),
            const VerticalDivider(
                width: 1, thickness: 1, indent: 8, endIndent: 8,
                color: ThixPolicy.hairline),
            Expanded(
                child: _buildTile(
                    context, 3, l10n.t('sos_circle_3'), contactsByCircle[3]!)),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, int level, String title,
      List<dynamic> circleContacts) {
    final count = circleContacts.length;
    final l10n = AppLocalizations.of(context);
    final isFirst = level == 1;

    return Material(
      color: Colors.transparent,
      child: Semantics(
        button: true,
        label: '$title, $count ${l10n.t('sos_rescuers')}',
        child: InkWell(
          onTap: () => onCircleTap(level),
          borderRadius: BorderRadius.circular(ThixPolicy.rLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: ThixPolicy.s8, vertical: ThixPolicy.s8),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isFirst ? ThixPolicy.danger : ThixPolicy.paper,
                    shape: BoxShape.circle,
                    border: isFirst
                        ? null
                        : Border.all(color: ThixPolicy.hairline),
                    boxShadow: isFirst
                        ? [
                            BoxShadow(
                              color: ThixPolicy.danger.withOpacity(0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      level.toString(),
                      style: ThixPolicy.titleStyle.copyWith(
                        color: isFirst ? Colors.white : ThixPolicy.ink,
                        fontWeight: ThixPolicy.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: ThixPolicy.s10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.labelStyle.copyWith(
                      fontWeight: ThixPolicy.bold, color: ThixPolicy.ink),
                ),
                const SizedBox(height: ThixPolicy.s2),
                Text(
                  count == 0
                      ? l10n.t('sos_no_rescuers')
                      : '$count ${l10n.t('sos_rescuers')}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.captionStyle.copyWith(
                    color: count == 0
                        ? ThixPolicy.danger
                        : ThixPolicy.inkSoft,
                  ),
                ),
                const SizedBox(height: ThixPolicy.s10),
                if (count > 0)
                  _buildAvatars(circleContacts)
                else
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: ThixPolicy.tint(ThixPolicy.ink, 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_add_alt_1_rounded,
                        size: 14, color: ThixPolicy.inkMuted),
                  ),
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
                border: Border.all(color: ThixPolicy.paper, width: 2.5),
              ),
              child: CircleAvatar(
                radius: (avatarSize / 2) - 2.5,
                backgroundColor: ThixPolicy.hairline,
                backgroundImage:
                    isValidImage ? NetworkImage(imageUrl!) : null,
                child: !isValidImage
                    ? const Icon(Icons.person,
                        size: 14, color: ThixPolicy.inkSoft)
                    : null,
              ),
            ),
          );
        }).reversed.toList(),
      ),
    );
  }
}

// ───────────────────────── ACTION RAPIDE (pilule de verre) ─────────────────────────
class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: GlassBox(
          borderRadius: ThixPolicy.rFull,
          padding: const EdgeInsets.symmetric(
              horizontal: ThixPolicy.s16, vertical: ThixPolicy.s10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: ThixPolicy.tint(color, 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 15),
              ),
              const SizedBox(width: ThixPolicy.s8),
              Text(label,
                  style: ThixPolicy.labelStyle.copyWith(
                      color: ThixPolicy.ink,
                      fontWeight: ThixPolicy.semiBold)),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── NAV CARD (verre, centrée) ─────────────────────────
class _NavCardCompact extends StatelessWidget {
  const _NavCardCompact({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: GlassBox(
          padding: ThixPolicy.cardPadding,
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: ThixPolicy.tint(color), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: ThixPolicy.s12),
              Text(title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.labelStyle.copyWith(
                      color: ThixPolicy.ink, fontWeight: ThixPolicy.bold)),
              const SizedBox(height: ThixPolicy.s4),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ThixPolicy.captionStyle
                      .copyWith(color: ThixPolicy.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── ERREUR + RETRY (clair) ─────────────────────────
class _ErrorRetryWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRetryWidget({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassBox(
      color: ThixPolicy.tint(ThixPolicy.danger, 0.05),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ThixPolicy.tint(ThixPolicy.danger),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: ThixPolicy.danger, size: 30),
          ),
          const SizedBox(height: ThixPolicy.s12),
          Text(message,
              style: ThixPolicy.bodyStyle.copyWith(color: ThixPolicy.ink),
              textAlign: TextAlign.center),
          const SizedBox(height: ThixPolicy.s16),
          Semantics(
            button: true,
            label: l10n.t('common_retry'),
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                onRetry();
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.t('common_retry')),
              style: ElevatedButton.styleFrom(
                backgroundColor: ThixPolicy.danger,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                    horizontal: ThixPolicy.s24, vertical: ThixPolicy.s12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ThixPolicy.rMd),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
