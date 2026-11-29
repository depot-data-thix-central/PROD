// lib/presentation/home/widgets/home_header_delegate.dart
//
// ✅ MISE À JOUR : la recherche du header résout désormais les THIX ID
//    BUSINESS ET LEURS NOMS avec suggestions (autocomplete).
// 🆕 OTA : double canal de mise à jour — patch Dart Shorebird (prioritaire,
//    appliqué au redémarrage) + release native Play Store (existant).
// 🎨 THIX HUB : icônes du haut SANS cadre (juste l'icône + halo), couleur
//    suivant le voile de l'accueil (HubTone) pour rester lisibles partout.
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/nav.dart';
import 'package:thix_id/presentation/common/notifications_sheet.dart';
import 'package:thix_id/presentation/certification/widgets/certification_name_badge.dart';
import 'package:thix_id/widgets/language_sheet.dart';
import 'package:thix_id/l10n/locale_controller.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/services/notification_counters_service.dart';
import 'package:thix_id/services/app_update_service.dart';
import 'package:thix_id/services/ota_update_service.dart'; // 🆕 OTA
import 'package:thix_id/core/theme/thix_design_policy.dart';

// ✅ FIX : module portfolio business
import 'package:thix_id/presentation/thix_portfolio/core/thix_business_id.dart';
import 'package:thix_id/presentation/thix_portfolio/data/business_repository.dart';

import 'app_update_sheet.dart';
import 'app_update_strings.dart';
import 'ota_update_sheet.dart'; // 🆕 OTA
import 'home_hub_settings.dart'; // 🎨 HubSettings / HubTone
import 'home_theme.dart';

const double _kHeaderHeight = 58.0;
const int _kMaxDisplayNameLength = 30;
const int _kMaxBadgeDisplay = 9;
const int _kMaxSearchLength = 100;

class _HeaderValidators {
  _HeaderValidators._();

  static String sanitizeDisplayName(String? input) {
    if (input == null || input.trim().isEmpty) return '';
    final doc = html_parser.parse(input);
    var s = doc.body?.text ?? input;
    s = s
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    return s.length > _kMaxDisplayNameLength
        ? s.substring(0, _kMaxDisplayNameLength)
        : s;
  }

  static String formatBadgeCount(int total) {
    if (total <= 0) return '';
    return total > _kMaxBadgeDisplay ? '$_kMaxBadgeDisplay+' : '$total';
  }
}

int _calculateTotalNotifications(SectionBadgeCounts c) {
  return c.messages +
      c.opportunities +
      c.jobs +
      c.events +
      c.formations +
      c.info +
      c.market +
      c.media +
      c.network +
      c.health +
      c.money +
      c.monPays +
      c.reservation;
}

/// Halo dans la couleur du voile : lisible sur photo claire comme sombre.
List<Shadow> _halo(HubSettings tone) => [
      Shadow(color: tone.veilColor.withOpacity(0.9), blurRadius: 6),
      Shadow(color: tone.veilColor.withOpacity(0.7), blurRadius: 12),
    ];

// ============================================================================
// DELEGATE
// ============================================================================
class HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double safeTop;
  final String displayName;
  final String? photoUrl;
  final bool isAuthenticated;
  final Stream<SectionBadgeCounts> badgeCountsStream;
  final VoidCallback onProfileTap;
  final VoidCallback onAccountRequest;

  final TextEditingController? searchController;
  final bool isSearching;
  final VoidCallback? onVerify;

  HomeHeaderDelegate({
    required this.safeTop,
    required this.displayName,
    required this.photoUrl,
    required this.isAuthenticated,
    required this.badgeCountsStream,
    required this.onProfileTap,
    required this.onAccountRequest,
    this.searchController,
    this.isSearching = false,
    this.onVerify,
  });

  double _headerExtent() => safeTop + _kHeaderHeight;

  @override
  double get maxExtent => _headerExtent();

  @override
  double get minExtent => _headerExtent();

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final content = _PremiumHeader(
      safeTop: safeTop,
      displayName: _HeaderValidators.sanitizeDisplayName(displayName),
      isAuthenticated: isAuthenticated,
      badgeCountsStream: badgeCountsStream,
      onProfileTap: onProfileTap,
      onAccountRequest: onAccountRequest,
      searchController: searchController,
      isSearching: isSearching,
      onVerify: onVerify,
    );

    if (!overlapsContent) return RepaintBoundary(child: content);

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: ValueListenableBuilder<HubSettings>(
            valueListenable: HubTone.current,
            builder: (_, tone, __) => Container(
              decoration: BoxDecoration(
                // 🎨 Fond de l'en-tête au scroll : couleur du voile (pas blanc fixe)
                color: tone.veilColor.withOpacity(0.72),
                border: Border(
                    bottom: BorderSide(color: HomeTheme.line.withOpacity(0.9))),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant HomeHeaderDelegate old) {
    return safeTop != old.safeTop ||
        displayName != old.displayName ||
        photoUrl != old.photoUrl ||
        isAuthenticated != old.isAuthenticated ||
        searchController != old.searchController ||
        isSearching != old.isSearching ||
        onVerify != old.onVerify;
  }
}

// ============================================================================
// HEADER PREMIUM (recherche rétractable + auto-complete)
// ============================================================================
class _PremiumHeader extends StatefulWidget {
  final double safeTop;
  final String displayName;
  final bool isAuthenticated;
  final Stream<SectionBadgeCounts> badgeCountsStream;
  final VoidCallback onProfileTap;
  final VoidCallback onAccountRequest;
  final TextEditingController? searchController;
  final bool isSearching;
  final VoidCallback? onVerify;

  const _PremiumHeader({
    required this.safeTop,
    required this.displayName,
    required this.isAuthenticated,
    required this.badgeCountsStream,
    required this.onProfileTap,
    required this.onAccountRequest,
    this.searchController,
    this.isSearching = false,
    this.onVerify,
  });

  @override
  State<_PremiumHeader> createState() => _PremiumHeaderState();
}

class _PremiumHeaderState extends State<_PremiumHeader> {
  final FocusNode _searchFocus = FocusNode();
  bool _searchOpen = false;
  bool _resolvingBusiness = false;

  // 🆕 OTA : verrou anti-empilement — un seul sheet de mise à jour par
  // lancement (OTA ou Play Store), jamais les deux en même temps.
  bool _updateSheetOpen = false;

  // ✅ AUTOCOMPLETE VARIABLES
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  List<Map<String, dynamic>> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initUpdateCheck());
    widget.searchController?.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.searchController?.removeListener(_onTextChanged);
    _debounce?.cancel();
    _hideSuggestions();
    _searchFocus.dispose();
    super.dispose();
  }

  // 🆕 OTA : orchestration des deux canaux, en parallèle et non bloquant.
  Future<void> _initUpdateCheck() async {
    // Canal 1 — OTA Shorebird (patch Dart déjà téléchargé → « Redémarrer »).
    unawaited(_initOtaCheck());
    // Canal 2 — Play Store (release native), logique existante inchangée.
    await _initStoreCheck();
  }

  // 🆕 OTA : propose le redémarrage si un patch est prêt (throttle 24 h).
  Future<void> _initOtaCheck() async {
    final ota = OtaUpdateService.instance;
    await ota.checkAndDownload();
    if (!mounted || _updateSheetOpen) return;
    if (!ota.patchReadyToRestart.value) return;
    if (!await ota.shouldPromptRestart()) return;
    if (!mounted || _updateSheetOpen) return;
    _updateSheetOpen = true;
    await OtaUpdateSheet.show(context);
    _updateSheetOpen = false;
  }

  Future<void> _initStoreCheck() async {
    final svc = AppUpdateService.instance;
    await svc.checkForUpdate();
    if (!mounted || _updateSheetOpen || !svc.updateAvailable.value) return;
    if (!await svc.shouldPromptNow()) return;
    if (!mounted || _updateSheetOpen) return;
    _updateSheetOpen = true;
    await AppUpdateSheet.show(context);
    _updateSheetOpen = false;
  }

  void _openUpdateSheet() {
    HapticFeedback.selectionClick();
    AppUpdateSheet.show(context);
  }

  // 🆕 OTA : ouverture manuelle depuis le badge « PATCH → Redémarrer ».
  // force: true → le tap explicite de l'utilisateur ignore le throttle 24 h
  // (même comportement que _openUpdateSheet côté Play Store).
  void _openOtaSheet() {
    HapticFeedback.selectionClick();
    OtaUpdateSheet.show(context, force: true);
  }

  void _openSearch() {
    HapticFeedback.selectionClick();
    setState(() => _searchOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    HapticFeedback.selectionClick();
    _searchFocus.unfocus();
    _hideSuggestions();
    if (mounted) setState(() => _searchOpen = false);
  }

  void _closeSearchSilent() {
    _searchFocus.unfocus();
    _hideSuggestions();
    if (mounted) setState(() => _searchOpen = false);
  }

  // ✅ GESTION DE L'AUTOCOMPLETE
  void _onTextChanged() {
    if (!_searchOpen || widget.searchController == null) return;

    final query = widget.searchController!.text.trim();

    if (query.isEmpty) {
      _hideSuggestions();
      return;
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final repo = BusinessRepository(Supabase.instance.client);
        // ⚠️ Assure-toi d'avoir ajouté la méthode searchBusinessesByName au repo (voir plus haut)
        final results = await repo.searchBusinessesByName(query);
        if (mounted) {
          setState(() => _suggestions = results);
          _showSuggestions();
        }
      } catch (e) {
        debugPrint('Error fetching suggestions: $e');
      }
    });
  }

  void _showSuggestions() {
    _hideSuggestions();
    if (_suggestions.isEmpty) return;

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          width: MediaQuery.of(context).size.width - 100,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(48, 42), // Aligné sous la barre de recherche
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
              shadowColor: Colors.black26,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 250),
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: _suggestions.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final s = _suggestions[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.business_rounded, color: Colors.blueGrey, size: 20),
                      title: Text(
                        s['name'] ?? 'Sans nom',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        s['thix_id'] ?? '',
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      onTap: () => _selectSuggestion(s['thix_id']),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideSuggestions() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _selectSuggestion(String thixId) {
    _hideSuggestions();
    widget.searchController?.text = ''; // Reset
    _closeSearch();
    context.push('/b/$thixId');
  }

  // ✅ SOUMISSION MISE À JOUR (ID → Nom → Perso)
  Future<void> _submit(String value) async {
    if (!mounted || widget.isSearching || _resolvingBusiness) return;
    final raw = value.trim();
    if (raw.isEmpty) return;

    _hideSuggestions();

    // 1) Validation FORMAT THIX ID OFFLINE
    final parsed = ThixBusinessId.tryParse(raw);
    if (parsed != null) {
      setState(() => _resolvingBusiness = true);
      try {
        final repo = BusinessRepository(Supabase.instance.client);
        final bundle = await repo.fetchPublicBundle(parsed.raw);
        if (!mounted) return;
        setState(() => _resolvingBusiness = false);
        _closeSearchSilent();
        HapticFeedback.mediumImpact();
        context.push('/b/${bundle.business.thixId}');
      } catch (_) {
        if (!mounted) return;
        setState(() => _resolvingBusiness = false);
        _showNotFound(raw);
      }
      return;
    }

    // 2) Validation PAR NOM (via les suggestions ou recherche directe)
    if (_suggestions.isNotEmpty) {
      // Si l'utilisateur a tapé un nom exact qui est dans les suggestions
      final exactMatch = _suggestions.firstWhere(
        (s) => (s['name'] as String).toLowerCase() == raw.toLowerCase(),
        orElse: () => _suggestions.first,
      );
      _selectSuggestion(exactMatch['thix_id']);
      return;
    }

    // 3) Fallback : Recherche personnelle classique
    widget.onVerify?.call();
  }

  void _showNotFound(String raw) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(l10n.t('home_biz_not_found', args: [raw])),
      backgroundColor: ThixPolicy.danger,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final localeCode =
        context.select<LocaleController, String>((c) => c.locale.languageCode);
    final canSearch = widget.searchController != null;

    return ValueListenableBuilder<HubSettings>(
      valueListenable: HubTone.current,
      builder: (context, tone, _) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
              ThixPolicy.s16, widget.safeTop + 8, ThixPolicy.s16, 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position:
                    Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero)
                        .animate(anim),
                child: child,
              ),
            ),
            child: (_searchOpen && canSearch)
                ? _buildSearchRow(tone)
                : _buildIdleRow(localeCode, canSearch, tone),
          ),
        );
      },
    );
  }

  // ── ÉTAT REPLIÉ ──────
  Widget _buildIdleRow(String localeCode, bool canSearch, HubSettings tone) {
    return Row(
      key: const ValueKey('header_idle'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🆕 OTA : badge double canal (PATCH prioritaire sur MAJ store).
              _UpdateHint(
                localeCode: localeCode,
                onTap: _openUpdateSheet,
                onOtaTap: _openOtaSheet,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.displayName.isEmpty ? '—' : widget.displayName,
                      style: ThixPolicy.labelStyle.copyWith(
                        color: tone.textColor,
                        fontSize: 14,
                        fontWeight: ThixPolicy.bold,
                        letterSpacing: -0.3,
                        shadows: _halo(tone),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.isAuthenticated)
                    const CertificationNameBadge(
                        iconSize: 12, padding: EdgeInsets.only(left: 4)),
                ],
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canSearch) ...[
              _HeaderIconButton(
                icon: Icons.search_rounded,
                semantics: 'Rechercher',
                tone: tone,
                onTap: _openSearch,
              ),
              const SizedBox(width: 4),
            ],
            _LanguageButton(
              localeCode: localeCode,
              tone: tone,
              onTap: () => _openLanguageSheet(context),
            ),
            const SizedBox(width: 4),
            _NotificationsButton(
              badgeCountsStream: widget.badgeCountsStream,
              isAuthenticated: widget.isAuthenticated,
              tone: tone,
              onTap: () => _handleNotificationsTap(context),
            ),
          ],
        ),
      ],
    );
  }

  // ── ÉTAT DÉPLOYÉ (Barre de recherche) ─────────────────────────────────────
  Widget _buildSearchRow(HubSettings tone) {
    final l10n = AppLocalizations.of(context);
    return Row(
      key: const ValueKey('header_search'),
      children: [
        _HeaderIconButton(
          icon: Icons.arrow_back_rounded,
          semantics: l10n.t('common_close'),
          tone: tone,
          onTap: _closeSearch,
        ),
        const SizedBox(width: 8),
        Expanded(
          // ✅ On enveloppe avec CompositedTransformTarget pour l'Overlay
          child: CompositedTransformTarget(
            link: _layerLink,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.94),
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                    color: HomeTheme.sky.withOpacity(0.55), width: 1.2),
                boxShadow: HomeTheme.softShadow(0.10),
              ),
              child: TextField(
                controller: widget.searchController,
                focusNode: _searchFocus,
                enabled: !widget.isSearching && !_resolvingBusiness,
                textAlignVertical: TextAlignVertical.center,
                textInputAction: TextInputAction.search,
                onSubmitted: _submit,
                onTapOutside: (_) {
                  _searchFocus.unfocus();
                  _hideSuggestions();
                },
                maxLength: _kMaxSearchLength,
                style: ThixPolicy.labelStyle.copyWith(
                  color: HomeTheme.ink,
                  fontSize: 13,
                  fontWeight: ThixPolicy.semiBold,
                  letterSpacing: 0.3,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  counterText: '',
                  // ✅ Hint modifié
                  hintText: l10n.t('Rechercher (Entreprise ou THIX ID)…'),
                  hintStyle: ThixPolicy.captionStyle.copyWith(
                    color: HomeTheme.inkSoft.withOpacity(0.8),
                    fontSize: 12,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _HeaderVerifyButton(
          semanticsLabel: l10n.t('home_verify_id'),
          isLoading: widget.isSearching || _resolvingBusiness,
          onTap: () {
            if (!widget.isSearching && !_resolvingBusiness) {
              _submit(widget.searchController?.text ?? '');
            }
          },
        ),
      ],
    );
  }

  void _openLanguageSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const LanguageSheet(),
    );
  }

  void _handleNotificationsTap(BuildContext context) {
    HapticFeedback.lightImpact();
    if (widget.isAuthenticated) {
      NotificationsSheet.show(context);
    } else {
      context.push(AppRoutes.login);
    }
  }
}

// ============================================================================
// WIDGETS DU HEADER (_UpdateHint double canal 🆕, _HeaderIconButton, etc.)
// ============================================================================

class _UpdateHint extends StatelessWidget {
  final String localeCode;
  final VoidCallback onTap;
  final VoidCallback onOtaTap; // 🆕 OTA
  const _UpdateHint({
    required this.localeCode,
    required this.onTap,
    required this.onOtaTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppUpdateStrings.of(localeCode);
    final otaStrings = _OtaHintStrings(localeCode); // 🆕 OTA
    final store = AppUpdateService.instance;
    final ota = OtaUpdateService.instance; // 🆕 OTA

    // 🆕 OTA : écoute les deux canaux. Le patch OTA (déjà téléchargé,
    // instantané, sans données mobiles) est prioritaire sur la release store.
    return AnimatedBuilder(
      animation: Listenable.merge([
        store.updateAvailable,
        ota.patchReadyToRestart,
      ]),
      builder: (context, _) {
        final otaReady = ota.patchReadyToRestart.value;
        final available = otaReady || store.updateAvailable.value;

        final tag = otaReady ? otaStrings.tag : t.hintTag;
        final action = otaReady ? otaStrings.action : t.hintAction;
        final semanticsLabel =
            otaReady ? otaStrings.semantics : t.hintAction;
        final handleTap = otaReady ? onOtaTap : onTap;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SizeTransition(
                sizeFactor: anim, axisAlignment: -1, child: child),
          ),
          child: available
              ? Semantics(
                  key: ValueKey(otaReady ? 'ota_hint' : 'update_hint'),
                  button: true,
                  label: semanticsLabel,
                  child: GestureDetector(
                    onTap: handleTap,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 17,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: HomeTheme.skySoft,
                              border: Border.all(
                                  color: HomeTheme.sky.withOpacity(0.25)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tag,
                              style: ThixPolicy.microStyle.copyWith(
                                color: HomeTheme.skyDeep,
                                fontSize: 8,
                                fontWeight: ThixPolicy.bold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            action,
                            style: ThixPolicy.captionStyle.copyWith(
                              color: HomeTheme.skyDeep,
                              fontSize: 11,
                              fontWeight: ThixPolicy.bold,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            otaReady
                                ? Icons.restart_alt_rounded
                                : Icons.chevron_right_rounded,
                            size: 14,
                            color: HomeTheme.skyDeep,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('no_update')),
        );
      },
    );
  }
}

// 🆕 OTA — chaînes du badge (fr / en, fallback en pour les autres langues).
// Fusionnable plus tard dans AppUpdateStrings / vos fichiers l10n.
class _OtaHintStrings {
  const _OtaHintStrings(this.localeCode);
  final String localeCode;
  bool get _fr => localeCode == 'fr';

  String get tag => 'PATCH';
  String get action => _fr ? 'Redémarrer' : 'Restart';
  String get semantics => _fr
      ? 'Mise à jour prête. Redémarrer pour appliquer.'
      : 'Update ready. Restart to apply.';
}

/// 🎨 Bouton d'en-tête SANS cadre : juste l'icône + halo (zone tactile 36×36).
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String semantics;
  final HubSettings tone;
  final VoidCallback onTap;
  const _HeaderIconButton({
    required this.icon,
    required this.semantics,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 21, color: tone.textColor, shadows: _halo(tone)),
        ),
      ),
    );
  }
}

class _HeaderVerifyButton extends StatelessWidget {
  final String semanticsLabel;
  final bool isLoading;
  final VoidCallback onTap;
  const _HeaderVerifyButton(
      {required this.semanticsLabel, required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      enabled: !isLoading,
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [HomeTheme.sky, HomeTheme.skyDeep],
            ),
            boxShadow: [
              BoxShadow(
                  color: HomeTheme.skyDeep.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.person_search_rounded,
                  color: Colors.white, size: 17),
        ),
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  final String localeCode;
  final HubSettings tone;
  final VoidCallback onTap;
  const _LanguageButton({
    required this.localeCode,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: '${l10n.t('header_language_button')}: ${localeCode.toUpperCase()}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.language_rounded,
                  size: 21, color: tone.textColor, shadows: _halo(tone)),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: HomeTheme.skyDeep,
                    borderRadius: BorderRadius.circular(6),
                    // ❌ plus de contour blanc
                  ),
                  child: Text(
                    localeCode.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 6.5,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationsButton extends StatelessWidget {
  final Stream<SectionBadgeCounts> badgeCountsStream;
  final bool isAuthenticated;
  final HubSettings tone;
  final VoidCallback onTap;
  const _NotificationsButton({
    required this.badgeCountsStream,
    required this.isAuthenticated,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<SectionBadgeCounts>(
      stream: badgeCountsStream,
      initialData: SectionBadgeCounts.zero,
      builder: (context, snap) {
        final counts = snap.data ?? SectionBadgeCounts.zero;
        final total = _calculateTotalNotifications(counts);
        final badgeText = _HeaderValidators.formatBadgeCount(total);
        return Semantics(
          button: true,
          label: total > 0
              ? '${l10n.t('header_notifications_button')}, $total ${l10n.t('header_notifications_unread')}'
              : l10n.t('header_notifications_button'),
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 36,
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(Icons.notifications_none_rounded,
                      size: 22, color: tone.textColor, shadows: _halo(tone)),
                  if (total > 0)
                    Positioned(
                      right: -1,
                      top: -1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1.5),
                        constraints:
                            const BoxConstraints(minWidth: 16, minHeight: 16),
                        decoration: BoxDecoration(
                          color: HomeTheme.alert,
                          borderRadius: BorderRadius.circular(8),
                          // ❌ plus de contour blanc
                        ),
                        child: Text(
                          badgeText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
