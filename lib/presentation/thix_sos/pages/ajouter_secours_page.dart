/// ============================================================================
/// THIX SOS — AJOUTER UN SECOURS VIA THIX ID (charte institutionnelle claire)
/// ----------------------------------------------------------------------------
/// ✅ SÉCURISÉ : validation URL/téléphone, extraction safe, mounted checks,
///    double-tap protection, invalidation du profil si l'ID change,
///    protection contre les résultats de recherche obsolètes
/// ✅ DESIGN : surfaces blanches, focus bleu, rouge réservé urgence/erreurs,
///    cercles cohérents avec la homepage (1 rouge / 2 bleu / 3 neutre)
/// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/core/theme/thix_ds.dart';
import 'package:thix_id/l10n/app_localizations.dart';

import '../providers/sos_providers.dart';

// ============================================================================
// HELPERS DE VALIDATION
// ============================================================================
class _InputValidator {
  /// Valide qu'une URL est safe (http/https + hôte non vide)
  static bool isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// Valide un numéro de téléphone international (optionnel)
  static bool isValidPhone(String? phone) {
    if (phone == null || phone.trim().isEmpty) return true;
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return RegExp(r'^\+?[1-9]\d{6,14}$').hasMatch(cleaned);
  }

  /// Extrait une initiale de manière safe (pas de RangeError)
  static String safeInitial(String? name, {String fallback = '?'}) {
    if (name == null || name.trim().isEmpty) return fallback;
    final trimmed = name.trim();
    return trimmed[0].toUpperCase();
  }
}

// ============================================================================
// PAGE PRINCIPALE
// ============================================================================
class AjouterSecoursPage extends ConsumerStatefulWidget {
  const AjouterSecoursPage({super.key, this.initialCircle = 1});

  final int initialCircle;

  @override
  ConsumerState<AjouterSecoursPage> createState() => _AjouterSecoursPageState();
}

class _AjouterSecoursPageState extends ConsumerState<AjouterSecoursPage> {
  final _thixCtrl = TextEditingController();
  final _relationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  late int _circle;
  bool _searching = false;
  bool _saving = false;

  Map<String, dynamic>? _profile;
  String? _searchError;
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    _circle = widget.initialCircle.clamp(1, 3);
    // ✅ AUDIT : si l'utilisateur modifie l'ID après une recherche réussie,
    // le profil trouvé ne correspond plus → on l'invalide.
    _thixCtrl.addListener(_onThixIdChanged);
  }

  @override
  void dispose() {
    _thixCtrl.removeListener(_onThixIdChanged);
    _thixCtrl.dispose();
    _relationCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _onThixIdChanged() {
    final profile = _profile;
    if (profile == null) return;
    final current = _thixCtrl.text.trim().toUpperCase();
    final found = ((profile['thix_id'] as String?) ?? '').toUpperCase();
    if (current != found) {
      setState(() {
        _profile = null;
        _searchError = null;
      });
    }
  }

  String _displayName(Map<String, dynamic> p) {
    final full = (p['full_name'] as String?)?.trim();
    if (full != null && full.isNotEmpty) return full;
    final display = (p['display_name'] as String?)?.trim();
    if (display != null && display.isNotEmpty) return display;
    final first = (p['first_name'] as String?)?.trim() ?? '';
    final last = (p['last_name'] as String?)?.trim() ?? '';
    final combined = '$first $last'.trim();
    if (combined.isNotEmpty) return combined;
    return (p['thix_id'] as String?) ?? 'Utilisateur THIX';
  }

  String? _photoUrl(Map<String, dynamic> p) {
    final a = p['avatar_url'] as String?;
    if (a != null && a.isNotEmpty) return a;
    final b = p['photo_url'] as String?;
    if (b != null && b.isNotEmpty) return b;
    return null;
  }

  // ✅ Double-tap protection + mounted checks + garde anti-résultat obsolète
  Future<void> _search() async {
    if (_searching) return;

    final raw = _thixCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _searchError = 'Saisissez un THIX ID';
        _profile = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _profile = null;
    });

    HapticFeedback.lightImpact();

    try {
      final profile =
          await ref.read(sosServiceProvider).lookupProfileByThixId(raw);

      if (!mounted) return;

      // ✅ AUDIT : si le champ a changé pendant la requête, on ignore le résultat
      if (_thixCtrl.text.trim().toUpperCase() != raw.toUpperCase()) {
        setState(() => _searching = false);
        return;
      }

      if (profile == null) {
        setState(() {
          _searching = false;
          _searchError = 'Aucun compte THIX trouvé pour cet ID';
        });
        return;
      }

      setState(() {
        _searching = false;
        _profile = profile;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchError = e.toString();
      });
    }
  }

  // ✅ Double-tap protection + validation complète
  Future<void> _save() async {
    if (_saving) return;

    final profile = _profile;
    if (profile == null) {
      setState(() => _searchError = 'Recherchez d\'abord un THIX ID valide');
      return;
    }

    final phone = _phoneCtrl.text.trim();
    if (phone.isNotEmpty && !_InputValidator.isValidPhone(phone)) {
      setState(() => _phoneError = 'Format de téléphone invalide');
      return;
    }

    setState(() {
      _saving = true;
      _phoneError = null;
    });

    HapticFeedback.mediumImpact();

    try {
      final thixId = (profile['thix_id'] as String?) ?? _thixCtrl.text.trim();
      final userId = profile['id'] as String;

      await ref.read(sosContactActionsProvider).addFromThix(
            thixId: thixId,
            contactUserId: userId,
            name: _displayName(profile),
            circle: _circle,
            photoUrl: _photoUrl(profile),
            phone: phone.isEmpty ? null : phone,
            relation: _relationCtrl.text.trim().isEmpty
                ? null
                : _relationCtrl.text.trim(),
          );

      if (!mounted) return;

      HapticFeedback.heavyImpact();
      _showSnack(
        AppLocalizations.of(context).t('sos_rescuer_saved'),
        background: ThixDS.success,
        icon: Icons.check_circle_rounded,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(
        '${AppLocalizations.of(context).t('common_error')} : $e',
        background: ThixDS.danger,
        icon: Icons.error_outline_rounded,
      );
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
              child:
                  Text(message, style: ThixDS.body.copyWith(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ThixDS.rSm)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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
          label: l10n.t('common_close'),
          child: IconButton(
            icon: const Icon(Icons.close_rounded, color: ThixDS.inkSoft),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          l10n.t('sos_add_rescuer'),
          style: ThixDS.title.copyWith(fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            ThixDS.s16, ThixDS.s16, ThixDS.s16, ThixDS.s32),
        children: [
          // ─── Bandeau d'information (callout institutionnel) ───
          Container(
            padding: const EdgeInsets.all(ThixDS.s12),
            decoration: BoxDecoration(
              color: ThixDS.infoSoft,
              borderRadius: BorderRadius.circular(ThixDS.rSm),
              border: Border.all(color: ThixDS.info.withOpacity(0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 18, color: ThixDS.info),
                const SizedBox(width: ThixDS.s10),
                Expanded(
                  child: Text(
                    l10n.t('sos_add_rescuer_info'),
                    style: ThixDS.caption.copyWith(
                        color: ThixDS.inkSoft, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ThixDS.s24),

          // ─── Cercle de secours ───
          _formLabel(l10n.t('sos_circle')),
          const SizedBox(height: ThixDS.s10),
          Row(
            children: [
              for (final c in [1, 2, 3]) ...[
                Expanded(
                  child: _CircleChoice(
                    circle: c,
                    selected: _circle == c,
                    onTap: () {
                      if (_saving) return;
                      HapticFeedback.selectionClick();
                      setState(() => _circle = c);
                    },
                  ),
                ),
                if (c < 3) const SizedBox(width: ThixDS.s8),
              ],
            ],
          ),
          const SizedBox(height: ThixDS.s24),

          // ─── THIX ID + recherche ───
          Semantics(
            label: l10n.t('sos_thix_id_label'),
            child: _formLabel(l10n.t('sos_thix_id_label'), required: true),
          ),
          const SizedBox(height: ThixDS.s8),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  textField: true,
                  label: l10n.t('sos_thix_id_hint'),
                  child: TextField(
                    controller: _thixCtrl,
                    enabled: !_saving,
                    style: ThixDS.body,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    decoration: _decoration(l10n.t('sos_thix_id_hint')),
                    onSubmitted: (_) => _search(),
                  ),
                ),
              ),
              const SizedBox(width: ThixDS.s10),
              SizedBox(
                height: 48,
                child: Semantics(
                  button: true,
                  label: l10n.t('common_search'),
                  child: ElevatedButton(
                    onPressed: _searching ? null : _search,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThixDS.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: ThixDS.primarySoft,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ThixDS.rSm),
                      ),
                    ),
                    child: _searching
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ThixDS.primary,
                            ),
                          )
                        : const Icon(Icons.search_rounded),
                  ),
                ),
              ),
            ],
          ),

          if (_searchError != null) ...[
            const SizedBox(height: ThixDS.s8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 14, color: ThixDS.danger),
                const SizedBox(width: ThixDS.s6),
                Expanded(
                  child: Text(
                    _searchError!,
                    style: ThixDS.caption.copyWith(color: ThixDS.danger),
                  ),
                ),
              ],
            ),
          ],

          // ─── Carte profil trouvé ───
          if (_profile != null) ...[
            const SizedBox(height: ThixDS.s16),
            _buildProfileCard(_profile!),
          ],

          const SizedBox(height: ThixDS.s24),

          // ─── Relation (optionnel) ───
          _formLabel(l10n.t('sos_relation')),
          const SizedBox(height: ThixDS.s8),
          Semantics(
            textField: true,
            label: l10n.t('sos_relation_hint'),
            child: TextField(
              controller: _relationCtrl,
              enabled: !_saving,
              style: ThixDS.body,
              textInputAction: TextInputAction.next,
              decoration: _decoration(l10n.t('sos_relation_hint')),
            ),
          ),
          const SizedBox(height: ThixDS.s16),

          // ─── Téléphone (optionnel) ───
          _formLabel(l10n.t('sos_phone_optional')),
          const SizedBox(height: ThixDS.s8),
          Semantics(
            textField: true,
            label: l10n.t('sos_phone_hint'),
            child: TextField(
              controller: _phoneCtrl,
              enabled: !_saving,
              style: ThixDS.body,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              decoration: _decoration(
                l10n.t('sos_phone_hint'),
                hasError: _phoneError != null,
              ),
              onChanged: (_) {
                if (_phoneError != null) setState(() => _phoneError = null);
              },
            ),
          ),

          if (_phoneError != null) ...[
            const SizedBox(height: ThixDS.s6),
            Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 14, color: ThixDS.danger),
                const SizedBox(width: ThixDS.s6),
                Expanded(
                  child: Text(
                    _phoneError!,
                    style: ThixDS.caption.copyWith(color: ThixDS.danger),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: ThixDS.s32),

          // ─── Bouton Enregistrer (Bleu France : acte de configuration) ───
          SizedBox(
            width: double.infinity,
            height: 52,
            child: Semantics(
              button: true,
              label: l10n.t('sos_save_rescuer'),
              enabled: _profile != null && !_saving,
              child: ElevatedButton(
                onPressed: (_profile == null || _saving) ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThixDS.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: ThixDS.border,
                  disabledForegroundColor: ThixDS.inkMuted,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThixDS.rSm),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        l10n.t('sos_save_rescuer'),
                        // Pas de couleur forcée : hérite de foregroundColor
                        // (blanc actif / gris désactivé) → contraste correct
                        style: ThixDS.label.copyWith(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ),
          const SizedBox(height: ThixDS.s12),
          Text(
            l10n.t('sos_multiple_rescuers_info'),
            textAlign: TextAlign.center,
            style: ThixDS.caption.copyWith(color: ThixDS.inkMuted),
          ),
        ],
      ),
    );
  }

  // ─── Label de formulaire (astérisque rouge si requis) ───
  Widget _formLabel(String text, {bool required = false}) {
    return Row(
      children: [
        Text(text,
            style: ThixDS.label.copyWith(color: ThixDS.inkSoft)),
        if (required)
          Text(' *',
              style: ThixDS.label.copyWith(color: ThixDS.danger)),
      ],
    );
  }

  // ✅ Carte profil : validation URL + extraction safe, callout succès
  Widget _buildProfileCard(Map<String, dynamic> profile) {
    final l10n = AppLocalizations.of(context);
    final photoUrl = _photoUrl(profile);
    final isValidPhoto = _InputValidator.isValidUrl(photoUrl);
    final displayName = _displayName(profile);
    final thixId = (profile['thix_id'] as String?) ?? '';

    return Container(
      padding: const EdgeInsets.all(ThixDS.s16),
      decoration: BoxDecoration(
        color: ThixDS.successSoft,
        borderRadius: BorderRadius.circular(ThixDS.rMd),
        border: Border.all(color: ThixDS.success.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: ThixDS.primarySoft,
            backgroundImage: isValidPhoto ? NetworkImage(photoUrl!) : null,
            child: !isValidPhoto
                ? Text(
                    _InputValidator.safeInitial(displayName),
                    style: ThixDS.h2.copyWith(color: ThixDS.primary),
                  )
                : null,
          ),
          const SizedBox(width: ThixDS.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: ThixDS.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  thixId,
                  style: ThixDS.caption.copyWith(
                      color: ThixDS.success,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.t('sos_verified_account'),
                  style: ThixDS.caption.copyWith(color: ThixDS.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: ThixDS.s8),
          const Icon(Icons.verified_rounded,
              color: ThixDS.success, size: 22),
        ],
      ),
    );
  }

  // ─── Décoration de champ : blanc, focus bleu, erreur rouge ───
  InputDecoration _decoration(String hint, {bool hasError = false}) {
    final radius = BorderRadius.circular(ThixDS.rSm);
    return InputDecoration(
      hintText: hint,
      hintStyle: ThixDS.body.copyWith(color: ThixDS.inkMuted),
      filled: true,
      fillColor: ThixDS.surface,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: ThixDS.s16, vertical: ThixDS.s14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: ThixDS.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
            color: hasError ? ThixDS.danger : ThixDS.border,
            width: hasError ? 1.5 : 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
            color: hasError ? ThixDS.danger : ThixDS.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: ThixDS.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: ThixDS.danger, width: 1.5),
      ),
    );
  }
}

// ============================================================================
// COMPOSANT CERCLE — cohérent avec les badges de la homepage
// 1 = rouge prioritaire · 2 = bleu · 3 = neutre
// ============================================================================
class _CircleChoice extends StatelessWidget {
  const _CircleChoice({
    required this.circle,
    required this.selected,
    required this.onTap,
  });

  final int circle;
  final bool selected;
  final VoidCallback onTap;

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

  String _label(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    switch (circle) {
      case 1:
        return l10n.t('sos_circle_priority');
      case 2:
        return l10n.t('sos_circle_secondary');
      default:
        return l10n.t('sos_circle_urgent');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(ThixDS.rMd);

    return Semantics(
      button: true,
      selected: selected,
      label: '${l10n.t('sos_circle')} $circle, ${_label(context)}',
      child: Material(
        color: selected ? _soft : ThixDS.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: ThixDS.s14),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected ? _color : ThixDS.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '$circle',
                      style: ThixDS.h2.copyWith(
                        fontWeight: FontWeight.w800,
                        color: selected ? _color : ThixDS.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _label(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: ThixDS.micro.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: selected ? _color : ThixDS.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(Icons.check_circle_rounded,
                      size: 16, color: _color),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
