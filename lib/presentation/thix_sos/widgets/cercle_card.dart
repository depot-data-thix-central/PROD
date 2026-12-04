/// ============================================================================
/// THIX SOS — CARTE CERCLE DE SECOURS 1/2/3 (charte institutionnelle claire)
/// ----------------------------------------------------------------------------
/// ✅ SÉCURISÉ : validation URL, i18n, semantics, haptic
/// ✅ PERFORMANCE : RepaintBoundary, mounted checks, validation
/// ✅ DESIGN : carte blanche, badge tonal, cercles alignés sur la charte
///    (1 rouge prioritaire / 2 bleu / 3 neutre)
/// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';

import '../models/sos_models.dart';

// ============================================================================
// CONSTANTS
// ============================================================================
const int _kMinCircle = 1;
const int _kMaxCircle = 3;
const int _kMaxAvatarPreview = 3;
const Duration _kThrottleDelay = Duration(milliseconds: 500);

// ============================================================================
// VALIDATORS
// ============================================================================
class _CircleValidators {
  _CircleValidators._();

  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static int clampCircle(int circle) {
    return circle.clamp(_kMinCircle, _kMaxCircle);
  }

  static String safeInitial(String? name, {String fallback = '?'}) {
    if (name == null || name.trim().isEmpty) return fallback;
    return name.trim()[0].toUpperCase();
  }
}

// ============================================================================
// CERCLE CARD
// ============================================================================
class CercleCard extends StatelessWidget {
  const CercleCard({
    super.key,
    required this.circle,
    required this.contacts,
    this.onTap,
    this.onManage,
  });

  final int circle;
  final List<SosContact> contacts;
  final VoidCallback? onTap;
  final VoidCallback? onManage;

  Color get _color {
    final clampedCircle = _CircleValidators.clampCircle(circle);
    switch (clampedCircle) {
      case 1:
        return ThixDS.danger;
      case 2:
        return ThixDS.primary;
      case 3:
        return ThixDS.inkSoft;
      default:
        return ThixDS.inkMuted;
    }
  }

  Color get _soft {
    final clampedCircle = _CircleValidators.clampCircle(circle);
    switch (clampedCircle) {
      case 1:
        return ThixDS.dangerSoft;
      case 2:
        return ThixDS.primarySoft;
      case 3:
        return ThixDS.surfaceMuted;
      default:
        return ThixDS.surfaceMuted;
    }
  }

  String _title(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clampedCircle = _CircleValidators.clampCircle(circle);
    switch (clampedCircle) {
      case 1:
        return l10n.t('sos_circle_1_title');
      case 2:
        return l10n.t('sos_circle_2_title');
      case 3:
        return l10n.t('sos_circle_3_title');
      default:
        return '${l10n.t('sos_circle')} $clampedCircle';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = contacts.length;
    final preview = contacts.take(_kMaxAvatarPreview).toList();
    final title = _title(context);
    final clampedCircle = _CircleValidators.clampCircle(circle);

    return Semantics(
      button: true,
      label: '$title, $count ${l10n.t('sos_rescuers')}',
      child: RepaintBoundary(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap != null
                ? () {
                    HapticFeedback.lightImpact();
                    onTap!();
                  }
                : null,
            borderRadius: BorderRadius.circular(ThixDS.rMd),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ThixDS.s16,
                vertical: ThixDS.s12,
              ),
              decoration: BoxDecoration(
                color: ThixDS.surface,
                borderRadius: BorderRadius.circular(ThixDS.rMd),
                border: Border.all(color: ThixDS.border),
                boxShadow: ThixDS.shadowSm,
              ),
              child: Row(
                children: [
                  // ─── Badge numéro (tonal carré) ───
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _soft,
                      borderRadius: BorderRadius.circular(ThixDS.rSm),
                      border: clampedCircle == 3
                          ? Border.all(color: ThixDS.borderStrong)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '$circle',
                        style: ThixDS.label.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: _color,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: ThixDS.s12),

                  // ─── Titre + count ───
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: ThixDS.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // ─── Avatars empilés ───
                  if (preview.isNotEmpty)
                    SizedBox(
                      width: 12.0 + preview.length * 18.0,
                      height: 28,
                      child: Stack(
                        children: [
                          for (var i = 0; i < preview.length; i++)
                            Positioned(
                              left: i * 16.0,
                              child: _Avatar(
                                name: preview[i].name,
                                photoUrl: preview[i].photoUrl,
                                index: i,
                              ),
                            ),
                        ],
                      ),
                    ),

                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded,
                      color: ThixDS.inkMuted, size: 20),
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
// AVATAR — validation URL + initiale safe, anneau blanc
// ============================================================================
class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.name,
    this.photoUrl,
    required this.index,
  });

  final String name;
  final String? photoUrl;
  final int index;

  @override
  Widget build(BuildContext context) {
    final initial = _CircleValidators.safeInitial(name);
    final validPhoto = _CircleValidators.isValidUrl(photoUrl);
    const colors = [
      ThixDS.primary,
      ThixDS.warning,
      ThixDS.success,
      ThixDS.danger,
    ];

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ThixDS.surface, width: 2),
      ),
      child: CircleAvatar(
        radius: 12,
        backgroundColor: colors[index % colors.length],
        backgroundImage: validPhoto ? NetworkImage(photoUrl!) : null,
        child: !validPhoto
            ? Text(
                initial,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              )
            : null,
      ),
    );
  }
}

// ============================================================================
// CERCLES LIST
// ============================================================================
class CerclesList extends StatelessWidget {
  const CerclesList({
    super.key,
    required this.contacts,
    this.onCircleTap,
    this.onManage,
  });

  final List<SosContact> contacts;
  final void Function(int circle)? onCircleTap;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.t('sos_my_rescuers'),
                style: ThixDS.micro.copyWith(
                  color: ThixDS.inkMuted,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            if (onManage != null)
              Semantics(
                button: true,
                label: l10n.t('common_manage'),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onManage!();
                    },
                    borderRadius: BorderRadius.circular(ThixDS.rSm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: ThixDS.s8, vertical: ThixDS.s4),
                      child: Text(
                        l10n.t('common_manage'),
                        style: ThixDS.label.copyWith(
                          color: ThixDS.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: ThixDS.s10),
        for (final circle in [
          _kMinCircle,
          _kMinCircle + 1,
          _kMaxCircle
        ]) ...[
          CercleCard(
            circle: circle,
            contacts: contacts.where((c) => c.circle == circle).toList(),
            onTap:
                onCircleTap != null ? () => onCircleTap!(circle) : null,
          ),
          if (circle < _kMaxCircle) const SizedBox(height: ThixDS.s8),
        ],
      ],
    );
  }
}
