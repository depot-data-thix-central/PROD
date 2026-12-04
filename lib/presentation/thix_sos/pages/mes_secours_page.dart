/// ============================================================================
/// THIX SOS — MES SECOURS / 3 CERCLES (charte institutionnelle claire)
/// ----------------------------------------------------------------------------
/// ✅ SÉCURISÉ : validation URL, mounted checks, throttling, i18n, semantics
/// ✅ DESIGN : fond clair, cartes blanches, cercles alignés sur la charte
///    (1 rouge prioritaire / 2 bleu / 3 neutre), zéro débordement
/// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';

import '../models/sos_models.dart';
import '../providers/sos_providers.dart';
import 'ajouter_secours_page.dart';

// ============================================================================
// CONSTANTS
// ============================================================================
const Duration _kOperationThrottle = Duration(seconds: 2);

// ============================================================================
// VALIDATORS
// ============================================================================
class _SecoursValidators {
  _SecoursValidators._();

  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static String safeInitial(String? name, {String fallback = '?'}) {
    if (name == null || name.trim().isEmpty) return fallback;
    return name.trim()[0].toUpperCase();
  }
}

// ============================================================================
// PAGE
// ============================================================================
class MesSecoursPage extends ConsumerStatefulWidget {
  const MesSecoursPage({super.key});

  @override
  ConsumerState<MesSecoursPage> createState() => _MesSecoursPageState();
}

class _MesSecoursPageState extends ConsumerState<MesSecoursPage> {
  DateTime? _lastOperation;
  final Set<String> _pendingDeletes = {};

  Future<bool> _throttleOperation() async {
    if (!mounted) return false;
    final now = DateTime.now();
    if (_lastOperation != null &&
        now.difference(_lastOperation!) < _kOperationThrottle) {
      debugPrint('[MesSecours] ⚠️ Operation throttled');
      return false;
    }
    _lastOperation = now;
    return true;
  }

  Future<void> _refresh() async {
    if (!await _throttleOperation()) return;
    HapticFeedback.lightImpact();
    debugPrint('[MesSecours] 🔄 Refreshing contacts');
    ref.invalidate(sosContactsProvider);
  }

  Future<void> _navigateToAdd(BuildContext context, {int? circle}) async {
    if (!await _throttleOperation()) return;
    HapticFeedback.mediumImpact();
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AjouterSecoursPage(initialCircle: circle ?? 0),
      ),
    );
    if (ok == true && mounted) {
      ref.invalidate(sosContactsProvider);
    }
  }

  Future<void> _confirmDelete(BuildContext context, SosContact contact) async {
    if (!await _throttleOperation()) return;
    if (_pendingDeletes.contains(contact.id)) return;

    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: ThixDS.surface,
        surfaceTintColor: ThixDS.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ThixDS.rMd),
          side: const BorderSide(color: ThixDS.border),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ThixDS.dangerSoft,
                borderRadius: BorderRadius.circular(ThixDS.rXs),
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: ThixDS.danger, size: 20),
            ),
            const SizedBox(width: ThixDS.s12),
            Expanded(
              child: Text(
                l10n.t('sos_delete_rescuer'),
                style: ThixDS.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Text(
          l10n.t('sos_delete_rescuer_confirm'),
          style: ThixDS.body.copyWith(color: ThixDS.inkSoft, height: 1.4),
        ),
        actions: [
          Semantics(
            button: true,
            label: l10n.t('common_cancel'),
            child: TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                l10n.t('common_cancel'),
                style: ThixDS.label.copyWith(color: ThixDS.inkSoft),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: l10n.t('common_delete'),
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                l10n.t('common_delete'),
                style: ThixDS.label.copyWith(
                  color: ThixDS.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() => _pendingDeletes.add(contact.id));
      try {
        await ref.read(sosContactActionsProvider).delete(contact.id);
        if (mounted) {
          ref.invalidate(sosContactsProvider);
          _showSnack(
            l10n.t('sos_rescuer_deleted'),
            background: ThixDS.success,
            icon: Icons.check_circle_rounded,
          );
        }
      } catch (e) {
        debugPrint('[MesSecours] ❌ Delete error: $e');
        if (mounted) {
          _showSnack(
            l10n.t('sos_delete_error'),
            background: ThixDS.danger,
            icon: Icons.error_outline_rounded,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _pendingDeletes.remove(contact.id));
        }
      }
    }
  }

  void _showSnack(String message,
      {required Color background, required IconData icon}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: ThixDS.s10),
            Expanded(
              child: Text(message,
                  style: ThixDS.body.copyWith(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThixDS.rSm)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contactsAsync = ref.watch(sosContactsProvider);

    return Scaffold(
      backgroundColor: ThixDS.bg,
      appBar: AppBar(
        backgroundColor: ThixDS.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(
            bottom: BorderSide(color: ThixDS.border, width: 1)),
        leading: Semantics(
          button: true,
          label: l10n.t('common_back'),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 20, color: ThixDS.inkSoft),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          l10n.t('sos_my_rescuers'),
          style: ThixDS.title.copyWith(fontSize: 17),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
        actions: [
          Semantics(
            button: true,
            label: l10n.t('common_refresh'),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: ThixDS.inkMuted),
              onPressed: _refresh,
            ),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        button: true,
        label: l10n.t('sos_add_rescuer'),
        child: FloatingActionButton.extended(
          backgroundColor: ThixDS.primary,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ThixDS.rMd)),
          onPressed: () => _navigateToAdd(context),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: Text(
            l10n.t('common_add'),
            style: ThixDS.label.copyWith(
                color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      body: contactsAsync.when(
        loading: () => const _SkeletonLoader(),
        error: (e, stack) {
          debugPrint('[MesSecours] ❌ Load error: $e');
          debugPrint('[MesSecours] Stack: $stack');
          return _ErrorState(
            message: l10n.t('sos_load_error'),
            onRetry: _refresh,
          );
        },
        data: (contacts) {
          return RefreshIndicator(
            color: ThixDS.primary,
            backgroundColor: ThixDS.surface,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                  ThixDS.s16, ThixDS.s16, ThixDS.s16, 100),
              children: [
                _InfoBanner(l10n: l10n),
                const SizedBox(height: ThixDS.s24),
                for (final circle in [1, 2, 3]) ...[
                  _CircleSection(
                    circle: circle,
                    contacts:
                        contacts.where((c) => c.circle == circle).toList(),
                    onAdd: () => _navigateToAdd(context, circle: circle),
                    onDelete: (contact) => _confirmDelete(context, contact),
                    pendingDeletes: _pendingDeletes,
                  ),
                  const SizedBox(height: ThixDS.s24),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// INFO BANNER — callout information institutionnel
// ============================================================================
class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(ThixDS.s16),
      decoration: BoxDecoration(
        color: ThixDS.infoSoft,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.info.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: ThixDS.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.info_outline_rounded,
                color: ThixDS.info, size: 18),
          ),
          const SizedBox(width: ThixDS.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('sos_circle_priority_title'),
                  style: ThixDS.label.copyWith(
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.t('sos_circle_priority_info'),
                  style: ThixDS.caption.copyWith(
                    color: ThixDS.inkSoft,
                    height: 1.4,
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
// CIRCLE SECTION — header contraint, couleurs alignées sur la charte
// 1 = rouge prioritaire · 2 = bleu · 3 = neutre
// ============================================================================
class _CircleSection extends StatelessWidget {
  const _CircleSection({
    required this.circle,
    required this.contacts,
    required this.onAdd,
    required this.onDelete,
    required this.pendingDeletes,
  });

  final int circle;
  final List<SosContact> contacts;
  final VoidCallback onAdd;
  final Future<void> Function(SosContact contact) onDelete;
  final Set<String> pendingDeletes;

  Color get _color {
    switch (circle) {
      case 1:
        return ThixDS.danger;
      case 2:
        return ThixDS.primary;
      default:
        return ThixDS.inkSoft;
    }
  }

  Color get _soft {
    switch (circle) {
      case 1:
        return ThixDS.dangerSoft;
      case 2:
        return ThixDS.primarySoft;
      default:
        return ThixDS.surfaceMuted;
    }
  }

  String _title(AppLocalizations l10n) {
    switch (circle) {
      case 1:
        return l10n.t('sos_circle_1');
      case 2:
        return l10n.t('sos_circle_2');
      default:
        return l10n.t('sos_circle_3');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _soft,
                borderRadius: BorderRadius.circular(ThixDS.rSm),
                border: Border.all(color: _color.withOpacity(0.4)),
              ),
              child: Center(
                child: Text(
                  '$circle',
                  style: ThixDS.title.copyWith(
                    fontWeight: FontWeight.w900,
                    color: _color,
                  ),
                ),
              ),
            ),
            const SizedBox(width: ThixDS.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(l10n),
                    style: ThixDS.label.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${contacts.length} ${l10n.t('sos_rescuers')}',
                    style: ThixDS.caption
                        .copyWith(color: ThixDS.inkMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // ✅ Bouton "Ajouter" contraint — ne déborde jamais
            Flexible(
              flex: 0,
              child: Semantics(
                button: true,
                label: '${l10n.t('common_add')} ${_title(l10n)}',
                child: TextButton.icon(
                  onPressed: onAdd,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(Icons.add_circle_outline_rounded,
                      size: 18, color: _color),
                  label: Text(
                    l10n.t('common_add'),
                    style: ThixDS.label.copyWith(color: _color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: ThixDS.s12),
        if (contacts.isEmpty)
          _EmptyCircle(color: _color, l10n: l10n)
        else
          ...contacts.map(
            (c) => _ContactTile(
              contact: c,
              accent: _color,
              onDelete: () => onDelete(c),
              isDeleting: pendingDeletes.contains(c.id),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// CONTACT TILE — carte blanche, texte encre, contraste garanti
// ============================================================================
class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.contact,
    required this.accent,
    required this.onDelete,
    required this.isDeleting,
  });

  final SosContact contact;
  final Color accent;
  final VoidCallback onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validPhoto = _SecoursValidators.isValidUrl(contact.photoUrl);
    final safeName =
        contact.name.isNotEmpty ? contact.name : l10n.t('sos_unknown');

    return AnimatedOpacity(
      opacity: isDeleting ? 0.5 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: ThixDS.s10),
        child: Semantics(
          button: true,
          label: '${l10n.t('sos_rescuer')} $safeName',
          child: Material(
            color: ThixDS.surface,
            borderRadius: BorderRadius.circular(ThixDS.rMd),
            child: InkWell(
              onTap: onDelete,
              borderRadius: BorderRadius.circular(ThixDS.rMd),
              child: Container(
                padding: const EdgeInsets.all(ThixDS.s16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ThixDS.rMd),
                  border: Border.all(color: ThixDS.border),
                  boxShadow: ThixDS.shadowSm,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: accent.withOpacity(0.12),
                      backgroundImage: validPhoto
                          ? NetworkImage(contact.photoUrl!)
                          : null,
                      child: !validPhoto
                          ? Text(
                              _SecoursValidators.safeInitial(safeName),
                              style: ThixDS.h2.copyWith(
                                fontSize: 18,
                                color: accent,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: ThixDS.s16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  safeName,
                                  style: ThixDS.label.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (contact.verified) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: ThixDS.successSoft,
                                    borderRadius: BorderRadius.circular(
                                        ThixDS.rXs),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.verified_rounded,
                                          size: 14,
                                          color: ThixDS.success),
                                      const SizedBox(width: 4),
                                      Text(
                                        l10n.t('sos_verified'),
                                        style: ThixDS.micro.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.2,
                                          color: ThixDS.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (contact.relation != null &&
                              contact.relation!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              contact.relation!,
                              style: ThixDS.bodySmall
                                  .copyWith(color: ThixDS.inkSoft),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (contact.phone != null &&
                              contact.phone!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.phone_rounded,
                                    size: 12, color: ThixDS.inkMuted),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    contact.phone!,
                                    style: ThixDS.caption.copyWith(
                                      color: ThixDS.inkMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: '${l10n.t('common_delete')} $safeName',
                      child: IconButton(
                        icon: isDeleting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ThixDS.danger,
                                ),
                              )
                            : const Icon(Icons.delete_outline_rounded,
                                color: ThixDS.inkMuted, size: 22),
                        onPressed: isDeleting ? null : onDelete,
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
}

// ============================================================================
// EMPTY CIRCLE — carte blanche, texte encre
// ============================================================================
class _EmptyCircle extends StatelessWidget {
  const _EmptyCircle({required this.color, required this.l10n});
  final Color color;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          vertical: ThixDS.s24, horizontal: ThixDS.s16),
      decoration: BoxDecoration(
        color: ThixDS.surface,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.person_add_outlined, color: color, size: 32),
          ),
          const SizedBox(height: ThixDS.s12),
          Text(
            l10n.t('sos_no_rescuers_circle'),
            style: ThixDS.body.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.t('sos_add_first_rescuer'),
            style: ThixDS.caption.copyWith(color: ThixDS.inkSoft),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// SKELETON LOADER — teintes claires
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
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _box(double h, [double w = double.infinity]) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Opacity(
        opacity: 0.5 + 0.4 * _ctrl.value,
        child: Container(
          height: h,
          width: w,
          decoration: BoxDecoration(
            color: ThixDS.border,
            borderRadius: BorderRadius.circular(ThixDS.rSm),
          ),
        ),
      ),
    );
  }

  Widget _tile() {
    return Padding(
      padding: const EdgeInsets.only(bottom: ThixDS.s10),
      child: Container(
        padding: const EdgeInsets.all(ThixDS.s16),
        decoration: BoxDecoration(
          color: ThixDS.surface,
          borderRadius: BorderRadius.circular(ThixDS.rMd),
          border: Border.all(color: ThixDS.border),
        ),
        child: Row(
          children: [
            _box(48, 48),
            const SizedBox(width: ThixDS.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _box(16, 120),
                  const SizedBox(height: 8),
                  _box(12, 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ThixDS.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _box(64),
          const SizedBox(height: ThixDS.s24),
          _box(20, 140),
          const SizedBox(height: ThixDS.s12),
          _tile(),
          _tile(),
          const SizedBox(height: ThixDS.s24),
          _box(20, 140),
          const SizedBox(height: ThixDS.s12),
          _tile(),
        ],
      ),
    );
  }
}

// ============================================================================
// ERROR STATE
// ============================================================================
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ThixDS.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: ThixDS.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  color: ThixDS.danger, size: 48),
            ),
            const SizedBox(height: ThixDS.s16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: ThixDS.label.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: ThixDS.s20),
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
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThixDS.rSm),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
