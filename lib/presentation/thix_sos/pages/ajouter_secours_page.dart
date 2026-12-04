/// THIX SOS — Ajouter un secours via THIX ID
/// ✅ Charte Blanc Dépoli : fond clair, verre dépoli, composition centrée
/// ✅ Logique inchangée : lookup, validation E.164, addFromThix, haptique, pop(true)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/core/theme/thix_design_policy.dart';
import 'package:thix_id/l10n/app_localizations.dart';

import '../providers/sos_providers.dart';
import '../widgets/glass_box.dart';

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
  }

  @override
  void dispose() {
    _thixCtrl.dispose();
    _relationCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // ─── LOGIQUE MÉTIER (inchangée) ───
  bool _isValidPhone(String phone) {
    if (phone.trim().isEmpty) return true;
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return RegExp(r'^\+?[1-9]\d{6,14}$').hasMatch(cleaned);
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

  static bool _isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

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

  Future<void> _save() async {
    if (_saving) return;
    final profile = _profile;
    if (profile == null) {
      setState(() => _searchError = 'Recherchez d\'abord un THIX ID valide');
      return;
    }
    final phone = _phoneCtrl.text.trim();
    if (phone.isNotEmpty && !_isValidPhone(phone)) {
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
      _snack(context, AppLocalizations.of(context).t('sos_rescuer_saved'),
          accent: ThixPolicy.success, icon: Icons.check_circle_rounded);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(context,
          '${AppLocalizations.of(context).t('common_error')} : $e',
          accent: ThixPolicy.danger, icon: Icons.error_outline_rounded);
    }
  }

  // ─── HELPERS UI (Blanc Dépoli) ───
  static void _snack(BuildContext context, String message,
      {required Color accent, required IconData icon}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: accent, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message,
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

  InputDecoration _input(String hint, {String? error}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(ThixPolicy.rMd),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: ThixPolicy.bodyStyle.copyWith(color: ThixPolicy.inkMuted),
      filled: true,
      fillColor: ThixPolicy.paper,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: ThixPolicy.s16, vertical: ThixPolicy.s14),
      enabledBorder: border(ThixPolicy.hairline),
      focusedBorder: border(ThixPolicy.primary, 1.5),
      errorText: error,
      errorStyle:
          ThixPolicy.captionStyle.copyWith(color: ThixPolicy.danger),
      errorBorder: border(ThixPolicy.danger.withOpacity(0.6)),
      focusedErrorBorder: border(ThixPolicy.danger, 1.5),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: ThixPolicy.s8),
        child: Text(text,
            textAlign: TextAlign.center,
            style: ThixPolicy.labelStyle.copyWith(
                color: ThixPolicy.inkSoft, fontWeight: ThixPolicy.bold)),
      );

  Widget _sectionHeader(String title, IconData icon, Color accent) => Column(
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
          Text(title,
              textAlign: TextAlign.center,
              style: ThixPolicy.h2Style.copyWith(color: ThixPolicy.ink)),
        ],
      );

  Widget _errorLine(String message) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 15, color: ThixPolicy.danger),
          const SizedBox(width: ThixPolicy.s6),
          Flexible(
            child: Text(message,
                textAlign: TextAlign.center,
                style: ThixPolicy.captionStyle.copyWith(
                    color: ThixPolicy.danger, fontWeight: ThixPolicy.semiBold)),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: ThixPolicy.canvas,
      body: Stack(
        children: [
          // ─── HALOS PASTEL (identité SOS, très diffus) ───
          Positioned(
            top: -160,
            left: 0,
            right: 0,
            child: Center(
              child: RepaintBoundary(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ThixPolicy.danger.withOpacity(0.06),
                    boxShadow: [
                      BoxShadow(
                          color: ThixPolicy.danger.withOpacity(0.08),
                          blurRadius: 130,
                          spreadRadius: 60),
                    ],
                  ),
                ),
              ),
            ),
          ),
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
                    color: ThixPolicy.primary.withOpacity(0.05),
                    boxShadow: [
                      BoxShadow(
                          color: ThixPolicy.primary.withOpacity(0.06),
                          blurRadius: 110,
                          spreadRadius: 50),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildTopBar(l10n),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(16, 20, 16,
                        24 + MediaQuery.of(context).padding.bottom),
                    children: [
                      // ─── BANDEAU INFO (verre teinté vert, centré) ───
                      GlassBox(
                        color: ThixPolicy.tint(ThixPolicy.success, 0.06),
                        border: Border.all(
                            color: ThixPolicy.success.withOpacity(0.25)),
                        child: Column(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: ThixPolicy.tint(ThixPolicy.success),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.info_outline_rounded,
                                  color: ThixPolicy.success, size: 18),
                            ),
                            const SizedBox(height: ThixPolicy.s10),
                            Text(l10n.t('sos_add_rescuer_info'),
                                textAlign: TextAlign.center,
                                style: ThixPolicy.bodySmallStyle
                                    .copyWith(color: ThixPolicy.inkSoft)),
                          ],
                        ),
                      ),
                      const SizedBox(height: ThixPolicy.s24),

                      // ─── CERCLE (3 tuiles centrées, carte unifiée) ───
                      _sectionHeader(l10n.t('sos_circle'),
                          Icons.blur_circular_rounded, ThixPolicy.primary),
                      const SizedBox(height: ThixPolicy.s12),
                      GlassBox(
                        padding: const EdgeInsets.symmetric(
                            vertical: ThixPolicy.s12),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              for (final c in [1, 2, 3]) ...[
                                Expanded(
                                  child: _CircleChoice(
                                    circle: c,
                                    selected: _circle == c,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _circle = c);
                                    },
                                  ),
                                ),
                                if (c < 3)
                                  const VerticalDivider(
                                      width: 1,
                                      thickness: 1,
                                      indent: 8,
                                      endIndent: 8,
                                      color: ThixPolicy.hairline),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: ThixPolicy.s24),

                      // ─── RECHERCHE THIX ID ───
                      _sectionHeader('${l10n.t('sos_thix_id_label')} *',
                          Icons.badge_rounded, ThixPolicy.primary),
                      const SizedBox(height: ThixPolicy.s12),
                      GlassBox(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Semantics(
                                    textField: true,
                                    label: l10n.t('sos_thix_id_hint'),
                                    child: TextField(
                                      controller: _thixCtrl,
                                      style: ThixPolicy.bodyStyle.copyWith(
                                          fontWeight: ThixPolicy.bold),
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      autocorrect: false,
                                      enableSuggestions: false,
                                      textInputAction: TextInputAction.search,
                                      decoration:
                                          _input(l10n.t('sos_thix_id_hint')),
                                      onSubmitted: (_) => _search(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: ThixPolicy.s10),
                                Semantics(
                                  button: true,
                                  label: 'Rechercher',
                                  child: Material(
                                    color: ThixPolicy.paper,
                                    borderRadius:
                                        BorderRadius.circular(ThixPolicy.rMd),
                                    child: InkWell(
                                      onTap: _searching ? null : _search,
                                      borderRadius:
                                          BorderRadius.circular(ThixPolicy.rMd),
                                      child: Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                              ThixPolicy.rMd),
                                          border: Border.all(
                                              color: ThixPolicy.hairline),
                                        ),
                                        child: Center(
                                          child: _searching
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: ThixPolicy
                                                              .danger),
                                                )
                                              : const Icon(
                                                  Icons.search_rounded,
                                                  color: ThixPolicy.danger,
                                                  size: 22),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_searchError != null) ...[
                              const SizedBox(height: ThixPolicy.s10),
                              _errorLine(_searchError!),
                            ],
                          ],
                        ),
                      ),
                      if (_profile != null) ...[
                        const SizedBox(height: ThixPolicy.s12),
                        _buildProfileCard(_profile!, l10n),
                      ],
                      const SizedBox(height: ThixPolicy.s24),

                      // ─── DÉTAILS (labels centrés) ───
                      _label(l10n.t('sos_relation')),
                      TextField(
                        controller: _relationCtrl,
                        style: ThixPolicy.bodyStyle
                            .copyWith(fontWeight: ThixPolicy.semiBold),
                        textInputAction: TextInputAction.next,
                        decoration: _input(l10n.t('sos_relation_hint')),
                      ),
                      const SizedBox(height: ThixPolicy.s16),
                      _label(l10n.t('sos_phone_optional')),
                      TextField(
                        controller: _phoneCtrl,
                        style: ThixPolicy.bodyStyle
                            .copyWith(fontWeight: ThixPolicy.semiBold),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: _input(l10n.t('sos_phone_hint'),
                            error: _phoneError),
                      ),
                      const SizedBox(height: ThixPolicy.s28),

                      // ─── ENREGISTRER (pilule rouge pleine largeur) ───
                      _buildSaveButton(l10n),
                      const SizedBox(height: ThixPolicy.s12),
                      Text(l10n.t('sos_multiple_rescuers_info'),
                          textAlign: TextAlign.center,
                          style: ThixPolicy.microStyle
                              .copyWith(color: ThixPolicy.inkMuted)),
                    ],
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
  Widget _buildTopBar(AppLocalizations l10n) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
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
          child: Row(
            children: [
              Material(
                color: ThixPolicy.paper,
                shape: const CircleBorder(
                    side: BorderSide(color: ThixPolicy.hairline)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(Icons.close_rounded,
                        size: 20, color: ThixPolicy.ink),
                  ),
                ),
              ),
              Expanded(
                child: Text(l10n.t('sos_add_rescuer'),
                    textAlign: TextAlign.center,
                    style: ThixPolicy.h3Style.copyWith(
                        color: ThixPolicy.ink, fontWeight: ThixPolicy.bold)),
              ),
              const SizedBox(width: 40), // symétrie du titre centré
            ],
          ),
        ),
      ),
    );
  }

  // ─── CARTE PROFIL VÉRIFIÉ (colonne centrée) ───
  Widget _buildProfileCard(Map<String, dynamic> profile, AppLocalizations l10n) {
    final name = _displayName(profile);
    final thixId = (profile['thix_id'] as String?) ?? '';
    final url = _photoUrl(profile);
    final validUrl = _isValidUrl(url);
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '';

    return GlassBox(
      border: Border.all(color: ThixPolicy.success.withOpacity(0.35)),
      padding: ThixPolicy.cardPaddingLarge,
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: ThixPolicy.shadowSoft,
            ),
            child: CircleAvatar(
              radius: 32,
              backgroundColor: ThixPolicy.hairline,
              backgroundImage: validUrl ? NetworkImage(url!) : null,
              child: validUrl
                  ? null
                  : (initial.isNotEmpty
                      ? Text(initial,
                          style: ThixPolicy.h2Style
                              .copyWith(color: ThixPolicy.inkSoft))
                      : const Icon(Icons.person_rounded,
                          size: 28, color: ThixPolicy.inkSoft)),
            ),
          ),
          const SizedBox(height: ThixPolicy.s12),
          Text(name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ThixPolicy.titleStyle.copyWith(
                  color: ThixPolicy.ink, fontWeight: ThixPolicy.bold)),
          const SizedBox(height: ThixPolicy.s4),
          Text(thixId,
              textAlign: TextAlign.center,
              style: ThixPolicy.labelStyle.copyWith(
                  color: ThixPolicy.success, fontWeight: ThixPolicy.bold)),
          const SizedBox(height: ThixPolicy.s10),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: ThixPolicy.s10, vertical: ThixPolicy.s6),
            decoration: BoxDecoration(
              color: ThixPolicy.tint(ThixPolicy.success, 0.10),
              borderRadius: BorderRadius.circular(ThixPolicy.rFull),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_rounded,
                    color: ThixPolicy.success, size: 14),
                const SizedBox(width: ThixPolicy.s6),
                Text(l10n.t('sos_verified_account'),
                    style: ThixPolicy.microStyle.copyWith(
                        color: ThixPolicy.success,
                        fontWeight: ThixPolicy.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── BOUTON ENREGISTRER ───
  Widget _buildSaveButton(AppLocalizations l10n) {
    final enabled = _profile != null && !_saving;
    final active = _profile != null; // rouge conservé pendant le busy

    return Semantics(
      button: true,
      label: l10n.t('sos_save_rescuer'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? _save : null,
          borderRadius: BorderRadius.circular(ThixPolicy.rFull),
          child: Container(
            height: 52,
            width: double.infinity,
            decoration: BoxDecoration(
              color: active
                  ? ThixPolicy.danger
                  : ThixPolicy.ink.withOpacity(0.08),
              borderRadius: BorderRadius.circular(ThixPolicy.rFull),
              boxShadow: active
                  ? [
                      BoxShadow(
                          color: ThixPolicy.danger.withOpacity(0.25),
                          blurRadius: 14,
                          offset: const Offset(0, 6)),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_saving)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                else
                  Icon(Icons.person_add_alt_1_rounded,
                      size: 20,
                      color: active ? Colors.white : ThixPolicy.inkMuted),
                const SizedBox(width: ThixPolicy.s10),
                Text(l10n.t('sos_save_rescuer'),
                    style: ThixPolicy.labelStyle.copyWith(
                        color: active ? Colors.white : ThixPolicy.inkMuted,
                        fontWeight: ThixPolicy.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══ Choix du cercle (tuile centrée, badge animé) ═══
class _CircleChoice extends StatelessWidget {
  const _CircleChoice(
      {required this.circle, required this.selected, required this.onTap});
  final int circle;
  final bool selected;
  final VoidCallback onTap;

  // Mapping métier conservé : 1 = priorité (vert), 2 = secondaire (ambre),
  // 3 = urgence (rouge).
  Color get _color => switch (circle) {
        1 => ThixPolicy.success,
        2 => ThixPolicy.warning,
        _ => ThixPolicy.danger,
      };

  String _label(AppLocalizations l10n) => switch (circle) {
        1 => l10n.t('sos_circle_priority'),
        2 => l10n.t('sos_circle_secondary'),
        _ => l10n.t('sos_circle_urgent'),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${l10n.t('sos_circle')} $circle, ${_label(l10n)}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ThixPolicy.rLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: ThixPolicy.s8, vertical: ThixPolicy.s10),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected ? _color : ThixPolicy.paper,
                    shape: BoxShape.circle,
                    border: selected
                        ? null
                        : Border.all(color: ThixPolicy.hairline),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                                color: _color.withOpacity(0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 3)),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text('$circle',
                        style: ThixPolicy.titleStyle.copyWith(
                            fontWeight: ThixPolicy.bold,
                            color:
                                selected ? Colors.white : ThixPolicy.inkMuted)),
                  ),
                ),
                const SizedBox(height: ThixPolicy.s8),
                Text(_label(l10n),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ThixPolicy.microStyle.copyWith(
                        fontWeight: ThixPolicy.bold,
                        color: selected ? _color : ThixPolicy.inkSoft)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
