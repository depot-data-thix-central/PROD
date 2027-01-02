// lib/presentation/network/live/create_audio_space_sheet.dart
// ============================================================================
// CRÉATEUR DE SALON AUDIO — v2 « charte THIX HUB »
// • 🎨 Palette neutre _Ui, pilules noires, dialogs radius 20, accent violet
// • Logique métier inchangée (sanitization, validation, Supabase, routing)
// ============================================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:thix_id/data/services/live/audio_space_service.dart';
import 'package:thix_id/features/auth/presentation/providers/auth_controller.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/presentation/network/live/audio_space_room_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE NEUTRE (identique au HUB)
// ═══════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

const Color _kAudioAccent = Color(0xFF7C4DFF);

class CreateAudioSpaceSheet extends ConsumerStatefulWidget {
  const CreateAudioSpaceSheet({super.key});

  @override
  ConsumerState<CreateAudioSpaceSheet> createState() => _CreateAudioSpaceSheetState();
}

class _CreateAudioSpaceSheetState extends ConsumerState<CreateAudioSpaceSheet> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  String _topic = 'entrepreneuriat';
  bool _verifiedOnly = false;
  bool _recording = false;
  bool _consent = false;
  bool _busy = false;
  String? _error;

  static const List<String> _topics = [
    'entrepreneuriat',
    'tech',
    'education',
    'sante',
    'culture',
  ];

  String _tx(AppLocalizations l10n, String key, String fallback) {
    final v = l10n.t(key);
    return (v.isEmpty || v == key) ? fallback : v;
  }

  String _humanError(Object e) {
    final msg = e.toString();
    if (msg.contains('23505') || msg.contains('audio_spaces_channel_name_key')) {
      return 'Un salon utilise déjà ce canal. Réessaie — un nouveau canal va être généré.';
    }
    if (msg.contains('JWT') || msg.contains('auth') || msg.contains('Session')) {
      return 'Session expirée. Reconnecte-toi.';
    }
    return msg.replaceFirst('Exception: ', '').replaceFirst('PostgrestException', 'Erreur serveur');
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final err = AudioSpaceSanitizer.validateTitle(_title.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (_recording && !_consent) {
      setState(() => _error = _tx(l10n, 'audio_space_consent_required', 'Le consentement d\'enregistrement est obligatoire.'));
      return;
    }
    final user = ref.read(authControllerProvider).value;
    if (user == null) {
      setState(() => _error = _tx(l10n, 'audio_space_auth_required', 'Connecte-toi avec ton THIX ID.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final space = await ref.read(audioSpaceServiceProvider).createSpace(
            title: _title.text,
            description: _desc.text,
            topic: _topic,
            hostName: user.displayName,
            hostAvatarUrl: user.photoUrl,
            requireVerifiedSpeakers: _verifiedOnly,
            recordingEnabled: _recording,
            recordingConsent: _consent,
          );
      if (!mounted) return;
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AudioSpaceRoomScreen(space: space)),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _humanError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── POIGNÉE ───
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _Ui.line(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // ─── TITRE ───
            Text(
              _tx(l10n, 'audio_space_create_title', 'Nouveau salon audio THIX'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _Ui.text(context),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 16),

            // ─── INPUT TITRE ───
            TextField(
              controller: _title,
              maxLength: 100,
              cursorColor: _Ui.text(context),
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[<>]'))],
              style: TextStyle(fontSize: 14, color: _Ui.text(context)),
              decoration: InputDecoration(
                labelText: _tx(l10n, 'audio_space_title_label', 'Titre du salon'),
                labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(context), fontWeight: FontWeight.w600),
                filled: true,
                fillColor: _Ui.soft(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _Ui.text(context), width: 1.2),
                ),
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),

            // ─── INPUT DESCRIPTION ───
            TextField(
              controller: _desc,
              maxLength: 500,
              maxLines: 3,
              cursorColor: _Ui.text(context),
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[<>]'))],
              style: TextStyle(fontSize: 13.5, color: _Ui.text(context)),
              decoration: InputDecoration(
                labelText: _tx(l10n, 'audio_space_desc_label', 'Description'),
                labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(context), fontWeight: FontWeight.w600),
                filled: true,
                fillColor: _Ui.soft(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _Ui.text(context), width: 1.2),
                ),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),

            // ─── LABEL TOPICS ───
            Text(
              'Thématique',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _Ui.grey(context)),
            ),
            const SizedBox(height: 8),

            // ─── CHIPS THÉMATIQUES (pill style) ───
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _topics.map((t) {
                final sel = _topic == t;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _topic = t);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? _Ui.text(context) : _Ui.soft(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: sel ? _Ui.text(context) : _Ui.line(context)),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                        color: sel ? _Ui.bg(context) : _Ui.text(context),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // ─── SWITCH VÉRIFIÉS ───
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _tx(l10n, 'audio_space_verified_only', 'Intervenants vérifiés uniquement'),
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _Ui.text(context)),
              ),
              value: _verifiedOnly,
              activeColor: _Ui.text(context),
              activeTrackColor: _Ui.text(context),
              inactiveTrackColor: _Ui.line(context),
              inactiveThumbColor: _Ui.grey(context),
              onChanged: (v) => setState(() => _verifiedOnly = v),
            ),

            // ─── SWITCH ENREGISTREMENT ───
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _tx(l10n, 'audio_space_recording', 'Enregistrer le salon'),
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _Ui.text(context)),
              ),
              value: _recording,
              activeColor: _Ui.text(context),
              activeTrackColor: _Ui.text(context),
              inactiveTrackColor: _Ui.line(context),
              inactiveThumbColor: _Ui.grey(context),
              onChanged: (v) => setState(() {
                _recording = v;
                if (!v) _consent = false;
              }),
            ),

            // ─── CHECKBOX CONSENTEMENT ───
            if (_recording)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _consent,
                activeColor: _kAudioAccent,
                checkColor: Colors.white,
                side: BorderSide(color: _Ui.grey(context)),
                onChanged: (v) => setState(() => _consent = v ?? false),
                title: Text(
                  _tx(l10n, 'audio_space_consent', 'Je confirme le consentement d\'enregistrement'),
                  style: TextStyle(fontSize: 12.5, color: _Ui.text(context)),
                ),
              ),

            // ─── ERREUR (pill rouge HUB) ───
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _Ui.live.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _Ui.live.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 16, color: _Ui.live),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(fontSize: 12.5, color: _Ui.live, fontWeight: FontWeight.w600, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ─── BOUTON PRINCIPAL — pilule noire (style HUB) ───
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _Ui.text(context),
                  foregroundColor: _Ui.bg(context),
                  disabledBackgroundColor: _Ui.soft(context),
                  disabledForegroundColor: _Ui.grey(context),
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: _busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: _Ui.bg(context)),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.graphic_eq_rounded, size: 18, color: _Ui.bg(context)),
                          const SizedBox(width: 8),
                          Text(
                            _tx(l10n, 'audio_space_start', 'Démarrer'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: _Ui.bg(context),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
