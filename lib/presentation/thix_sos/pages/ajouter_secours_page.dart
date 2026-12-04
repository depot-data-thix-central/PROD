/// THIX SOS — Ajouter un secours via THIX ID
/// ✅ Charte CAF claire · angles droits · logique inchangée
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/l10n/app_localizations.dart';

import '../providers/sos_providers.dart';
import '../sos_ui.dart';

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
      final profile = await ref.read(sosServiceProvider).lookupProfileByThixId(raw);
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
            relation: _relationCtrl.text.trim().isEmpty ? null : _relationCtrl.text.trim(),
          );
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      sosSnack(context, AppLocalizations.of(context).t('sos_rescuer_saved'), color: SC.green);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      sosSnack(context, '${AppLocalizations.of(context).t('common_error')} : $e', color: SC.red);
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: sosT(12.5, w: FontWeight.w800, c: SC.muted)),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SosScaffold(
      body: Column(children: [
        SosTopBar(title: l10n.t('sos_add_rescuer'), leadingIcon: Icons.close_rounded, onLeading: () => Navigator.pop(context)),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(context).padding.bottom),
            children: [
              SosCard(
                accent: SC.green,
                fill: SC.greenSoft,
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.info_outline_rounded, color: SC.green, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.t('sos_add_rescuer_info'), style: sosT(12, w: FontWeight.w500, c: SC.muted, h: 1.4))),
                ]),
              ),
              const SizedBox(height: 20),

              const SosSection('Cercle'),
              const SizedBox(height: 10),
              Row(children: [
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
                  if (c < 3) const SizedBox(width: 8),
                ],
              ]),
              const SizedBox(height: 24),

              _label('${l10n.t('sos_thix_id_label')} *'),
              Row(children: [
                Expanded(
                  child: Semantics(
                    textField: true,
                    label: l10n.t('sos_thix_id_hint'),
                    child: TextField(
                      controller: _thixCtrl,
                      style: sosT(14, w: FontWeight.w700),
                      textCapitalization: TextCapitalization.characters,
                      decoration: sosInput(l10n.t('sos_thix_id_hint')),
                      onSubmitted: (_) => _search(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SosBtn(label: '', icon: Icons.search_rounded, expand: false, busy: _searching, onPressed: _searching ? null : _search),
              ]),
              if (_searchError != null) ...[
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.error_outline_rounded, size: 15, color: SC.red),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_searchError!, style: sosT(12, w: FontWeight.w600, c: SC.red))),
                ]),
              ],
              if (_profile != null) ...[const SizedBox(height: 16), _buildProfileCard(_profile!, l10n)],
              const SizedBox(height: 20),

              _label(l10n.t('sos_relation')),
              TextField(controller: _relationCtrl, style: sosT(14, w: FontWeight.w600), decoration: sosInput(l10n.t('sos_relation_hint'))),
              const SizedBox(height: 16),

              _label(l10n.t('sos_phone_optional')),
              TextField(
                controller: _phoneCtrl,
                style: sosT(14, w: FontWeight.w600),
                keyboardType: TextInputType.phone,
                decoration: sosInput(l10n.t('sos_phone_hint'), error: _phoneError),
              ),
              const SizedBox(height: 28),

              SosBtn(
                label: l10n.t('sos_save_rescuer'),
                icon: Icons.person_add_alt_1_rounded,
                kind: SosBtnKind.danger,
                height: 52,
                busy: _saving,
                onPressed: (_profile == null || _saving) ? null : _save,
              ),
              const SizedBox(height: 12),
              Text(l10n.t('sos_multiple_rescuers_info'), textAlign: TextAlign.center, style: sosT(11.5, w: FontWeight.w500, c: SC.faint)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildProfileCard(Map<String, dynamic> profile, AppLocalizations l10n) {
    final name = _displayName(profile);
    final thixId = (profile['thix_id'] as String?) ?? '';
    return SosCard(
      accent: SC.green,
      child: Row(children: [
        SosAvatar(url: _photoUrl(profile), name: name, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(15, w: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(thixId, style: sosT(12.5, w: FontWeight.w700, c: SC.green)),
            Text(l10n.t('sos_verified_account'), style: sosT(11, w: FontWeight.w500, c: SC.faint)),
          ]),
        ),
        const Icon(Icons.verified_rounded, color: SC.green),
      ]),
    );
  }
}

// ═══ Choix du cercle ═══
class _CircleChoice extends StatelessWidget {
  const _CircleChoice({required this.circle, required this.selected, required this.onTap});
  final int circle;
  final bool selected;
  final VoidCallback onTap;

  Color get _color => switch (circle) {
        1 => SC.green,
        2 => SC.amber,
        _ => SC.red,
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
        color: selected ? _color.withValues(alpha: 0.10) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kSR), side: BorderSide(color: selected ? _color : SC.line, width: selected ? 2 : 1)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Text('$circle', style: sosT(22, w: FontWeight.w900, c: selected ? _color : SC.faint)),
              const SizedBox(height: 2),
              Text(_label(l10n), maxLines: 1, overflow: TextOverflow.ellipsis, style: sosT(10.5, w: FontWeight.w700, c: selected ? _color : SC.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
