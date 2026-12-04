/// ============================================================================
/// THIX SOS — HOMEPAGE « INSTITUTIONNELLE » (Light Premium)
/// ----------------------------------------------------------------------------
/// Charte inspirée du Système de Design de l'État (DSFR) :
///  • Bleu France #000091      → confiance, navigation, actions
///  • Rouge Marianne #E1000F   → strictement réservé à l'urgence
///  • Fonds clairs, surfaces blanches, bordures 1px, ombres douces
///  • Grille 8pt, rayons 4/8/12, typographie hiérarchisée
///  • Contrastes WCAG AA, Semantics complets, InkWell + haptique
/// ✅ Logique métier inchangée (listeners, providers, navigation)
/// ✅ GlassBox : API conservée pour compatibilité, rendu « carte » sans flou
/// ============================================================================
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
// DESIGN SYSTEM — CHARTE INSTITUTIONNELLE (tokens centralisés)
// À terme : déplacer cette classe dans core/theme/thix_design_policy.dart
// ============================================================================
class ThixDS {
  const ThixDS._();

  // ─── Couleurs : neutres ───
  static const Color bg = Color(0xFFF4F5F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF6F7FB);
  static const Color ink = Color(0xFF161616);
  static const Color inkSoft = Color(0xFF3A3A3A);
  static const Color inkMuted = Color(0xFF666666);
  static const Color border = Color(0xFFE3E5EC);
  static const Color borderStrong = Color(0xFFD0D3DC);

  // ─── Couleurs : institution ───
  static const Color primary = Color(0xFF000091); // Bleu France
  static const Color primarySoft = Color(0xFFE3E3FD);

  // ─── Couleurs : urgence (usage exclusif SOS / crise) ───
  static const Color danger = Color(0xFFCE0500);
  static const Color dangerStrong = Color(0xFFE1000F); // Rouge Marianne
  static const Color dangerSoft = Color(0xFFFFE9E9);
  static const Color dangerBorder = Color(0xFFF5B7B5);

  // ─── Couleurs : fonctionnelles ───
  static const Color success = Color(0xFF18753C);
  static const Color successSoft = Color(0xFFE3F5E9);
  static const Color info = Color(0xFF0063CB);
  static const Color infoSoft = Color(0xFFE8EDFF);
  static const Color warning = Color(0xFFB34000);
  static const Color warningSoft = Color(0xFFFFE9E6);
  static const Color violet = Color(0xFFA558A0);
  static const Color violetSoft = Color(0xFFFEE7FC);

  // ─── Espacements : grille 8pt ───
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s10 = 10;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;

  // ─── Rayons : sobres et « carrés » ───
  static const double rXs = 4;
  static const double rSm = 8;
  static const double rMd = 12;
  static const double rLg = 16;
  static const double rFull = 999;

  // ─── Paddings cartes ───
  static const EdgeInsets cardPadding = EdgeInsets.all(s16);
  static const EdgeInsets cardPaddingLarge = EdgeInsets.all(s20);

  // ─── Ombres : douces, professionnelles ───
  static const List<BoxShadow> shadowSm = [
    BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D101828), blurRadius: 8, offset: Offset(0, 2)),
  ];

  // ─── Typographie : hiérarchie claire ───
  static const TextStyle display = TextStyle(
      fontSize: 26, fontWeight: FontWeight.w800, height: 1.15,
      letterSpacing: -0.5, color: ink);
  static const TextStyle h1 = TextStyle(
      fontSize: 22, fontWeight: FontWeight.w700, height: 1.2,
      letterSpacing: -0.3, color: ink);
  static const TextStyle h2 = TextStyle(
      fontSize: 18, fontWeight: FontWeight.w700, height: 1.25,
      letterSpacing: -0.2, color: ink);
  static const TextStyle title = TextStyle(
      fontSize: 16, fontWeight: FontWeight.w700, height: 1.3, color: ink);
  static const TextStyle body = TextStyle(
      fontSize: 14, fontWeight: FontWeight.w400, height: 1.5, color: ink);
  static const TextStyle bodySmall = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w400, height: 1.45, color: ink);
  static const TextStyle label = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w600, height: 1.3, color: ink);
  static const TextStyle caption = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w500, height: 1.4, color: ink);
  static const TextStyle micro = TextStyle(
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: ink);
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
// CARTE DE SURFACE (ex-GlassBox — API conservée pour compatibilité)
// Le paramètre `blur` est ignoré : la charte institutionnelle n'utilise
// plus de flou (meilleures performances, lisibilité maximale).
// ============================================================================
class GlassBox extends StatelessWidget {
  final Widget child;
  final double blur; // Conservé pour compatibilité descendante (ignoré)
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;
  final List<BoxShadow>? boxShadow;

  const GlassBox({
    super.key,
    required this.child,
    this.blur = 0,
    this.borderRadius = ThixDS.rMd,
    this.padding = ThixDS.cardPadding,
    this.color,
    this.border,
    this.boxShadow,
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
          boxShadow: boxShadow ?? ThixDS.shadowSm,
        ),
        child: child,
      ),
    );
  }
}

// ============================================================================
// CARTE CLIQUABLE RÉUTILISABLE (ripple + sémantique + haptique gérée par l'appelant)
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
    this.padding = ThixDS.cardPadding,
    this.color,
    this.border,
    this.borderRadius = ThixDS.rMd,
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
            splashColor: ThixDS.primary.withOpacity(0.06),
            highlightColor: ThixDS.primary.withOpacity(0.04),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PILULE DE STATUT
// ============================================================================
class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _StatusPill({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: ThixDS.s8, vertical: ThixDS.s4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(ThixDS.rXs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: ThixDS.s6),
          Text(label, style: ThixDS.micro.copyWith(color: color)),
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
  final Color background;
  final String? actionText;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
    required this.background,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(ThixDS.rSm),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: ThixDS.s10),
        Expanded(
          child: Text(title,
              style: ThixDS.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (actionText != null)
          Semantics(
            button: true,
            label: actionText,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(ThixDS.rSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: ThixDS.s12, vertical: ThixDS.s8),
                  decoration: BoxDecoration(
                    color: ThixDS.surface,
                    border: Border.all(color: ThixDS.borderStrong),
                    borderRadius: BorderRadius.circular(ThixDS.rSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(actionText!,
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
      backgroundColor: ThixDS.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: RefreshIndicator(
                color: ThixDS.primary,
                backgroundColor: ThixDS.surface,
                onRefresh: () async {
                  ref.invalidate(sosContactsProvider);
                  ref.invalidate(activeSosProvider);
                  ref.invalidate(sosHistoryProvider);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(
                      ThixDS.s16, ThixDS.s20, ThixDS.s16, ThixDS.s24),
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
                      const SizedBox(height: ThixDS.s32),

                      // ─── 2. MES SECOURS ───
                      _SectionHeader(
                        title: l10n.t('sos_my_rescuers'),
                        icon: Icons.shield_rounded,
                        color: ThixDS.primary,
                        background: ThixDS.primarySoft,
                        actionText: l10n.t('common_manage'),
                        onAction: () => _navigateToMesSecours(context),
                      ),
                      const SizedBox(height: ThixDS.s12),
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
                                const SizedBox(height: ThixDS.s12),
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
                          onRetry: () => ref.invalidate(sosContactsProvider),
                        ),
                      ),
                      const SizedBox(height: ThixDS.s32),

                      // ─── 3. ALERTES À PROXIMITÉ ───
                      const RepaintBoundary(child: NearbyAlertsCard()),
                      const SizedBox(height: ThixDS.s32),

                      // ─── 4. ACTIONS RAPIDES (grille 2×2 alignée) ───
                      _SectionHeader(
                        title: l10n.t('sos_quick_actions'),
                        icon: Icons.bolt_rounded,
                        color: ThixDS.warning,
                        background: ThixDS.warningSoft,
                      ),
                      const SizedBox(height: ThixDS.s12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _QuickActionTile(
                                icon: Icons.location_on_rounded,
                                label: l10n.t('sos_share_location'),
                                color: ThixDS.success,
                                background: ThixDS.successSoft,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_share_location')),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s12),
                            Expanded(
                              child: _QuickActionTile(
                                icon: Icons.timer_rounded,
                                label: l10n.t('sos_safe_check'),
                                color: ThixDS.violet,
                                background: ThixDS.violetSoft,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_safe_check')),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ThixDS.s12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _QuickActionTile(
                                icon: Icons.route_rounded,
                                label: l10n.t('sos_my_routes'),
                                color: ThixDS.warning,
                                background: ThixDS.warningSoft,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_my_routes')),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s12),
                            Expanded(
                              child: _QuickActionTile(
                                icon: Icons.campaign_rounded,
                                label: l10n.t('sos_report'),
                                color: ThixDS.primary,
                                background: ThixDS.primarySoft,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_report')),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ThixDS.s32),

                      // ─── 5. MODULES ───
                      _CrisisRoomCard(activeAsync: activeAsync),
                      const SizedBox(height: ThixDS.s12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _NavCardCompact(
                                icon: Icons.search_rounded,
                                title: l10n.t('sos_thix_search'),
                                subtitle: l10n.t('sos_search_subtitle'),
                                color: ThixDS.info,
                                background: ThixDS.infoSoft,
                                onTap: () =>
                                    _soon(context, l10n.t('sos_thix_search')),
                              ),
                            ),
                            const SizedBox(width: ThixDS.s12),
                            Expanded(
                              child: _NavCardCompact(
                                icon: Icons.folder_special_rounded,
                                title: l10n.t('sos_my_incidents'),
                                subtitle: l10n.t('sos_incidents_subtitle'),
                                color: ThixDS.success,
                                background: ThixDS.successSoft,
                                onTap: () => _navigateToMesIncidents(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ThixDS.s32),

                      // ─── 6. PIED INSTITUTIONNEL ───
                      const _InstitutionalFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── AppBar claire, alignée à gauche, hairline basse ───
  Widget _buildAppBar() {
    return RepaintBoundary(
      child: Semantics(
        header: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: ThixDS.s16, vertical: ThixDS.s12),
          decoration: const BoxDecoration(
            color: ThixDS.surface,
            border: Border(bottom: BorderSide(color: ThixDS.border, width: 1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: ThixDS.s8, vertical: ThixDS.s4),
                decoration: BoxDecoration(
                  color: ThixDS.dangerStrong,
                  borderRadius: BorderRadius.circular(ThixDS.rXs),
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
              const SizedBox(width: ThixDS.s8),
              const Text(
                'THIX',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ThixDS.ink,
                    letterSpacing: 1.2),
              ),
              const SizedBox(width: ThixDS.s12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: ThixDS.s8, vertical: ThixDS.s4),
                    decoration: BoxDecoration(
                      color: ThixDS.surfaceMuted,
                      border: Border.all(color: ThixDS.border),
                      borderRadius: BorderRadius.circular(ThixDS.rXs),
                    ),
                    child: Text(
                      'CONNECTER • PROTÉGER • AGIR',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixDS.micro.copyWith(color: ThixDS.inkMuted),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Déclenchement SOS (logique inchangée, feedback clair) ───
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
                const SizedBox(width: ThixDS.s12),
                Expanded(
                  child: Text(
                    err?.toString() ??
                        AppLocalizations.of(context).t('sos_trigger_error'),
                    style: ThixDS.body.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: ThixDS.danger,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ThixDS.rSm)),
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
            const SizedBox(width: ThixDS.s12),
            Expanded(
              child: Text(
                '$label — bientôt disponible',
                style: ThixDS.body.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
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
}

// ============================================================================
// BLOC URGENCE (héros) — statut, bouton SOS, réassurance
// ============================================================================
class _SosHeroCard extends StatelessWidget {
  final bool enabled;
  final bool isLoading;
  final String instruction;
  final String semanticLabel;
  final VoidCallback onTriggered;

  const _SosHeroCard({
    required this.enabled,
    required this.isLoading,
    required this.instruction,
    required this.semanticLabel,
    required this.onTriggered,
  });

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      padding: const EdgeInsets.fromLTRB(
          ThixDS.s20, ThixDS.s16, ThixDS.s20, ThixDS.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ThixDS.dangerSoft,
                  borderRadius: BorderRadius.circular(ThixDS.rSm),
                ),
                child: const Icon(Icons.emergency_share_rounded,
                    size: 20, color: ThixDS.danger),
              ),
              const SizedBox(width: ThixDS.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alerte d’urgence', style: ThixDS.title),
                    const SizedBox(height: 2),
                    Text(
                      'Déclenchement du réseau de secours',
                      style: ThixDS.caption
                          .copyWith(color: ThixDS.inkMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ThixDS.s8),
              _StatusPill(
                label: isLoading ? 'TRANSMISSION…' : 'VEILLE ACTIVE',
                color: isLoading ? ThixDS.warning : ThixDS.success,
                background:
                    isLoading ? ThixDS.warningSoft : ThixDS.successSoft,
              ),
            ],
          ),
          const SizedBox(height: ThixDS.s16),
          const Divider(height: 1, color: ThixDS.border),
          const SizedBox(height: ThixDS.s24),
          Center(
            child: Semantics(
              button: true,
              label: semanticLabel,
              child: SosButton(
                enabled: enabled,
                isLoading: isLoading,
                onTriggered: onTriggered,
              ),
            ),
          ),
          const SizedBox(height: ThixDS.s12),
          Text(
            instruction,
            textAlign: TextAlign.center,
            style: ThixDS.label.copyWith(color: ThixDS.inkMuted),
          ),
          const SizedBox(height: ThixDS.s20),
          Container(
            padding: const EdgeInsets.all(ThixDS.s12),
            decoration: BoxDecoration(
              color: ThixDS.surfaceMuted,
              border: Border.all(color: ThixDS.border),
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 16, color: ThixDS.inkMuted),
                const SizedBox(width: ThixDS.s8),
                Expanded(
                  child: Text(
                    'Votre position n’est partagée qu’avec vos secours, uniquement pendant l’alerte.',
                    style:
                        ThixDS.caption.copyWith(color: ThixDS.inkSoft),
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
      child: Material(
        color: ThixDS.warningSoft,
        borderRadius: BorderRadius.circular(ThixDS.rSm),
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(ThixDS.rSm),
          child: Container(
            padding: const EdgeInsets.all(ThixDS.s12),
            decoration: BoxDecoration(
              border: Border.all(color: ThixDS.warning.withOpacity(0.35)),
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    size: 20, color: ThixDS.warning),
                const SizedBox(width: ThixDS.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cercle prioritaire à compléter',
                          style: ThixDS.label),
                      const SizedBox(height: 2),
                      Text(
                        'Ajoutez un proche de confiance pour garantir une alerte efficace.',
                        style: ThixDS.caption
                            .copyWith(color: ThixDS.inkSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ThixDS.s8),
                const Icon(Icons.chevron_right_rounded,
                    size: 22, color: ThixDS.warning),
              ],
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
                    strokeWidth: 3, color: ThixDS.primary),
              ),
              const SizedBox(height: ThixDS.s12),
              Text('Chargement de vos secours…',
                  style: ThixDS.caption.copyWith(color: ThixDS.inkMuted)),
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

    // Réagit aux changements d'alerte pour piloter l'animation
    ref.listen<RescueAlert?>(sosRescueAlertProvider, (prev, next) {
      _updateAnimationState();
    });
    final alert = ref.watch(sosRescueAlertProvider);

    // ─── État : alerte de secours active (pulse sobre et professionnel) ───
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
                  color: ThixDS.dangerSoft,
                  borderRadius: BorderRadius.circular(ThixDS.rMd),
                  border: Border.all(
                    color: ThixDS.danger.withOpacity(0.35 + 0.35 * v),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ThixDS.danger.withOpacity(0.08 + 0.14 * v),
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
                borderRadius: BorderRadius.circular(ThixDS.rMd),
                child: Padding(
                  padding: ThixDS.cardPaddingLarge,
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: ThixDS.danger,
                              borderRadius:
                                  BorderRadius.circular(ThixDS.rSm),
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
                                color: ThixDS.dangerStrong,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: ThixDS.surface, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: ThixDS.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.t('sos_active_crisis'),
                                style: ThixDS.title),
                            const SizedBox(height: 4),
                            Text(
                              '${alert.publicId}'
                              '${alert.victimName != null ? ' • ${alert.victimName}' : ''}',
                              style: ThixDS.bodySmall.copyWith(
                                  color: ThixDS.inkSoft,
                                  fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.t('sos_rescue_instructions'),
                              style: ThixDS.caption
                                  .copyWith(color: ThixDS.inkMuted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: ThixDS.s8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: ThixDS.s12, vertical: ThixDS.s8),
                        decoration: BoxDecoration(
                          color: ThixDS.danger,
                          borderRadius: BorderRadius.circular(ThixDS.rSm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.t('common_open'),
                              style: ThixDS.label.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700),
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
      padding: ThixDS.cardPaddingLarge,
      border: Border.all(color: ThixDS.dangerBorder, width: 1),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ThixDS.dangerSoft,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: const Icon(Icons.shield_rounded,
                color: ThixDS.danger, size: 24),
          ),
          const SizedBox(width: ThixDS.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.t('sos_crisis_room'), style: ThixDS.title),
                const SizedBox(height: 4),
                Text(
                  l10n.t('sos_crisis_room_subtitle'),
                  style:
                      ThixDS.bodySmall.copyWith(color: ThixDS.inkMuted),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded,
              color: ThixDS.inkMuted, size: 14),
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
          const Divider(height: 1, indent: 68, color: ThixDS.border),
          _buildRow(context, 2, l10n.t('sos_circle_2'), contactsByCircle[2]!),
          const Divider(height: 1, indent: 68, color: ThixDS.border),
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
          splashColor: ThixDS.primary.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: ThixDS.s16, vertical: ThixDS.s16),
            child: Row(
              children: [
                _CircleBadge(level: level),
                const SizedBox(width: ThixDS.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: ThixDS.body
                              .copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? l10n.t('sos_no_rescuers')
                            : '$count ${l10n.t('sos_rescuers')}',
                        style: ThixDS.caption.copyWith(
                          color: count == 0
                              ? ThixDS.danger
                              : ThixDS.inkMuted,
                          fontWeight: count == 0
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (count > 0) _buildAvatars(circleContacts),
                if (count > 0) const SizedBox(width: ThixDS.s12),
                const Icon(Icons.chevron_right_rounded,
                    color: ThixDS.inkMuted, size: 22),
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
                border: Border.all(color: ThixDS.surface, width: 2),
              ),
              child: CircleAvatar(
                radius: (avatarSize / 2) - 2,
                backgroundColor: ThixDS.primarySoft,
                backgroundImage:
                    isValidImage ? NetworkImage(imageUrl!) : null,
                child: !isValidImage
                    ? const Icon(Icons.person_rounded,
                        size: 14, color: ThixDS.primary)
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
        bg = ThixDS.danger;
        fg = Colors.white;
        border = null;
        shadow = [
          BoxShadow(
            color: ThixDS.danger.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ];
        break;
      case 2:
        bg = ThixDS.primarySoft;
        fg = ThixDS.primary;
        border = null;
        shadow = null;
        break;
      default:
        bg = ThixDS.surfaceMuted;
        fg = ThixDS.inkSoft;
        border = Border.all(color: ThixDS.borderStrong);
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
          style: ThixDS.title.copyWith(color: fg),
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
  final Color background;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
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
      padding: const EdgeInsets.all(ThixDS.s12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: ThixDS.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ThixDS.label,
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
  final Color background;
  final VoidCallback onTap;

  const _NavCardCompact({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: ThixDS.s12),
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ThixDS.label.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ThixDS.caption.copyWith(color: ThixDS.inkMuted)),
          const Spacer(),
          const SizedBox(height: ThixDS.s8),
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
      color: ThixDS.dangerSoft,
      border: Border.all(color: ThixDS.dangerBorder),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: ThixDS.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: ThixDS.danger, size: 28),
          ),
          const SizedBox(height: ThixDS.s12),
          Text(message,
              style: ThixDS.body, textAlign: TextAlign.center),
          const SizedBox(height: ThixDS.s16),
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
                backgroundColor: ThixDS.danger,
                foregroundColor: Colors.white,
                elevation: 0,
                textStyle:
                    ThixDS.label.copyWith(fontWeight: FontWeight.w700),
                padding: const EdgeInsets.symmetric(
                    horizontal: ThixDS.s20, vertical: ThixDS.s12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ThixDS.rSm),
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
// PIED DE PAGE INSTITUTIONNEL
// ============================================================================
class _InstitutionalFooter extends StatelessWidget {
  const _InstitutionalFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, color: ThixDS.border),
        const SizedBox(height: ThixDS.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined,
                size: 14, color: ThixDS.inkMuted),
            const SizedBox(width: ThixDS.s6),
            Flexible(
              child: Text(
                'THIX SOS — Plateforme de sécurité citoyenne',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ThixDS.caption.copyWith(color: ThixDS.inkMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: ThixDS.s4),
        Text(
          'DÉMONSTRATION INSTITUTIONNELLE',
          style: ThixDS.micro.copyWith(
            color: ThixDS.inkMuted.withOpacity(0.8),
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
