// lib/presentation/settings/settings_page.dart
// ============================================================================
// PARAMÈTRES — v2 « charte THIX HUB »
// • 🎨 Palette neutre _Ui, pilules noires, dialogs radius 20, toasts pill
// • Logique métier inchangée : statut compte, timer live, RPC, edge function,
//   préférences, langues, biométrie, 2FA, export RGPD, zone admin
// ============================================================================
import 'dart:ui';  
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:thix_id/auth/auth_controller.dart';
import 'package:thix_id/l10n/app_localizations.dart';
import 'package:thix_id/l10n/locale_controller.dart';
import 'package:thix_id/models/app_user.dart';
import 'package:thix_id/nav.dart';
import 'package:thix_id/presentation/common/notifications_sheet.dart';

// ════════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE NEUTRE (identique network_pro_home)
// ════════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static const Color ok = Color(0xFF22C55E);
  static const Color gold = Color(0xFFF59E0B);
  static const Color blue = Color(0xFF3B82F6);
  static const Color violet = Color(0xFF7C4DFF);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color text(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
}

// ════════════════════════════════════════════════════════════════════════════
// CONSTANTS
// ════════════════════════════════════════════════════════════════════════════
const Duration _kNetworkTimeout = Duration(seconds: 15);
const int _kMinPasswordLength = 8;

// ════════════════════════════════════════════════════════════════════════════
// STATUT DE COMPTE
// ════════════════════════════════════════════════════════════════════════════
enum AccountStatus { active, deactivated, pendingDeletion }

AccountStatus _statusFromString(String? s) => switch (s) {
      'deactivated' => AccountStatus.deactivated,
      'pending_deletion' => AccountStatus.pendingDeletion,
      _ => AccountStatus.active,
    };

// ════════════════════════════════════════════════════════════════════════════
// WIDGETS DE BASE — charte HUB
// ════════════════════════════════════════════════════════════════════════════
class _Group extends StatelessWidget {
  final String title;
  final Widget child;
  const _Group({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 4),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: _Ui.grey(context),
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: _Ui.bg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _Ui.line(context)),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final bool hasSublabel;
  final Widget trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final bool enabled;

  const _Item({
    required this.icon,
    required this.label,
    this.sublabel = "",
    this.hasSublabel = false,
    required this.trailing,
    this.onTap,
    this.iconColor,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.4,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _Ui.soft(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: iconColor ?? _Ui.text(context), size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _Ui.text(context),
                        ),
                      ),
                      if (hasSublabel) ...[
                        const SizedBox(height: 3),
                        Text(
                          sublabel,
                          style: TextStyle(fontSize: 11.5, color: _Ui.grey(context)),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocaleChip extends StatelessWidget {
  final String flag;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  const _LocaleChip({
    required this.flag,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? _Ui.text(context) : _Ui.bg(context),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _Ui.text(context) : _Ui.line(context),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(flag, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(
                name,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? _Ui.bg(context) : _Ui.text(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _flagForLanguageCode(String c) => switch (c) {
      'fr' => '🇫🇷',
      'en' => '🇬🇧',
      'es' => '🇪🇸',
      'pt' => '🇵🇹',
      'ln' => '🇨🇩',
      'sw' => '🇰🇪',
      'kg' => '🇨🇩',
      'lu' => '🇨🇩',
      'zh' => '🇨🇳',
      'ar' => '🇸🇦',
      _ => '🌐',
    };

String _nameForLanguageCode(String c) => switch (c) {
      'fr' => 'Français',
      'en' => 'English',
      'es' => 'Español',
      'pt' => 'Português',
      'ln' => 'Lingála',
      'sw' => 'Kiswahili',
      'kg' => 'Kikongo',
      'lu' => 'Tshiluba',
      'zh' => '中文',
      'ar' => 'العربية',
      _ => c.toUpperCase(),
    };

// ════════════════════════════════════════════════════════════════════════════
// BANNIÈRE DE STATUT DE COMPTE (avec timer live)
// ════════════════════════════════════════════════════════════════════════════
class _AccountStatusBanner extends StatefulWidget {
  final AccountStatus status;
  final DateTime? scheduledDeletionAt;
  final VoidCallback onReactivate;
  final VoidCallback onCancelDeletion;
  final VoidCallback onViewFullPage;

  const _AccountStatusBanner({
    required this.status,
    required this.scheduledDeletionAt,
    required this.onReactivate,
    required this.onCancelDeletion,
    required this.onViewFullPage,
  });

  @override
  State<_AccountStatusBanner> createState() => _AccountStatusBannerState();
}

class _AccountStatusBannerState extends State<_AccountStatusBanner> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.status == AccountStatus.pendingDeletion &&
        widget.scheduledDeletionAt != null) {
      _tick();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    final target = widget.scheduledDeletionAt;
    if (target == null) return;
    final remaining = target.difference(DateTime.now());
    if (remaining.isNegative) {
      _timer?.cancel();
      return;
    }
    if (mounted && remaining != _remaining) {
      setState(() => _remaining = remaining);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.status == AccountStatus.active) return const SizedBox.shrink();

    final isPending = widget.status == AccountStatus.pendingDeletion;
    final h = _remaining.inHours.toString().padLeft(2, '0');
    final m = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    final accent = isPending ? _Ui.live : _Ui.gold;

    return GestureDetector(
      onTap: widget.onViewFullPage,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPending ? Icons.timer_outlined : Icons.pause_circle_outline_rounded,
                  color: accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isPending
                        ? l10n.t('settings_banner_pending_deletion_title')
                        : l10n.t('settings_banner_deactivated_title'),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: accent),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isPending
                  ? '${l10n.t('settings_banner_pending_deletion_sub')} ($h:$m:$s)'
                  : l10n.t('settings_banner_deactivated_sub'),
              style: TextStyle(fontSize: 12, color: _Ui.grey(context), height: 1.4),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: isPending ? widget.onCancelDeletion : widget.onReactivate,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  isPending
                      ? l10n.t('settings_cancel_deletion')
                      : l10n.t('settings_reactivate'),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE
// ════════════════════════════════════════════════════════════════════════════
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _sb = Supabase.instance.client;

  bool _isAdmin = false;
  bool _busy = false;

  AccountStatus _accountStatus = AccountStatus.active;
  DateTime? _scheduledDeletionAt;

  bool _darkMode = true;
  bool _highContrast = false;
  bool _notifPush = true;
  bool _notifEmail = true;
  bool _notifSos = true;
  bool _biometrics = true;
  bool _faceId = false;
  bool _twoFA = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<T> _withTimeout<T>(Future<T> future, {String? context}) {
    return future.timeout(
      _kNetworkTimeout,
      onTimeout: () {
        debugPrint('[Settings] ⏱️ Timeout: ${context ?? 'unknown'}');
        throw TimeoutException(context ?? 'network_timeout');
      },
    );
  }

  Future<void> _loadProfile() async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final row = await _sb
          .from('profiles')
          .select('role, preferences, status, scheduled_deletion_at')
          .eq('id', uid)
          .maybeSingle();

      if (!mounted) return;

      final role = row?['role'] as String?;
      final prefs = (row?['preferences'] as Map?)?.cast<String, dynamic>() ?? {};

      final rawStatus = row?['status'] as String?;
      final rawDeletion = row?['scheduled_deletion_at'] as String?;

      setState(() {
        _isAdmin = role == 'admin' || role == 'superadmin';
        _darkMode = prefs['darkMode'] ?? true;
        _highContrast = prefs['highContrast'] ?? false;
        _notifPush = prefs['notifPush'] ?? true;
        _notifEmail = prefs['notifEmail'] ?? true;
        _notifSos = prefs['notifSos'] ?? true;
        _biometrics = prefs['biometrics'] ?? true;
        _faceId = prefs['faceId'] ?? false;
        _twoFA = prefs['twoFA'] ?? false;
        _accountStatus = _statusFromString(rawStatus);
        _scheduledDeletionAt =
            rawDeletion != null ? DateTime.tryParse(rawDeletion) : null;
      });
    } catch (e) {
      debugPrint('[Settings] loadProfile: $e');
    }
  }

  Future<void> _savePrefs() async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await _sb.from('profiles').update({
        'preferences': {
          'darkMode': _darkMode,
          'highContrast': _highContrast,
          'notifPush': _notifPush,
          'notifEmail': _notifEmail,
          'notifSos': _notifSos,
          'biometrics': _biometrics,
          'faceId': _faceId,
          'twoFA': _twoFA,
        },
      }).eq('id', uid);
    } catch (e) {
      debugPrint('[Settings] savePrefs: $e');
    }
  }

  void _setPref(void Function() mutate) {
    setState(mutate);
    _savePrefs();
  }

  void _toast(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
        ]),
        backgroundColor: error ? _Ui.live : _Ui.text(context),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
      ),
    );
  }

  String _friendlyError(Object e, AppLocalizations l10n) {
    if (e is TimeoutException) {
      return l10n.t('settings_network_timeout');
    }
    if (e is AuthException) {
      return l10n.t('settings_reauth_failed');
    }
    debugPrint('[Settings] error (not shown to user): $e');
    return l10n.t('reg_error_generic');
  }

  Future<String?> _askPassword({
    required String title,
    required String message,
    String? keyword,
  }) async {
    final l10n = AppLocalizations.of(context);
    final pwCtrl = TextEditingController();
    final kwCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Ui.bg(ctx),
        surfaceTintColor: _Ui.bg(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _Ui.line(ctx)),
        ),
        title: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(ctx))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: TextStyle(fontSize: 12.5, color: _Ui.grey(ctx), height: 1.4)),
            const SizedBox(height: 14),
            TextField(
              controller: pwCtrl,
              obscureText: true,
              cursorColor: _Ui.text(ctx),
              style: TextStyle(fontSize: 14, color: _Ui.text(ctx)),
              decoration: InputDecoration(
                labelText: l10n.t('settings_password_current'),
                labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(ctx)),
                filled: true,
                fillColor: _Ui.soft(ctx),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.line(ctx))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.text(ctx), width: 1.5)),
              ),
            ),
            if (keyword != null) ...[
              const SizedBox(height: 14),
              Text(l10n.t('settings_delete_type_hint'), style: TextStyle(fontSize: 11.5, color: _Ui.grey(ctx))),
              const SizedBox(height: 8),
              TextField(
                controller: kwCtrl,
                cursorColor: _Ui.text(ctx),
                style: TextStyle(fontSize: 14, color: _Ui.text(ctx)),
                decoration: InputDecoration(
                  labelText: keyword,
                  labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(ctx)),
                  filled: true,
                  fillColor: _Ui.soft(ctx),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.line(ctx))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.text(ctx), width: 1.5)),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.t('common_cancel'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(ctx))),
          ),
          ElevatedButton(
            onPressed: () {
              if (pwCtrl.text.isEmpty) {
                Navigator.pop(ctx, false);
                _toast(l10n.t('settings_password_current'), error: true);
                return;
              }
              if (keyword != null && kwCtrl.text.trim() != keyword) {
                Navigator.pop(ctx, false);
                _toast(l10n.t('settings_delete_keyword_mismatch'), error: true);
                return;
              }
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _Ui.text(ctx),
              foregroundColor: _Ui.bg(ctx),
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(l10n.t('common_confirm'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    pwCtrl.dispose();
    kwCtrl.dispose();
    if (ok != true) return null;
    return pwCtrl.text;
  }

  Future<void> _changePassword() async {
    final l10n = AppLocalizations.of(context);
    final current = await _askPassword(
      title: l10n.t('settings_change_password'),
      message: l10n.t('settings_password_current'),
    );
    if (current == null) return;

    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Ui.bg(ctx),
        surfaceTintColor: _Ui.bg(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _Ui.line(ctx)),
        ),
        title: Text(l10n.t('settings_password_new'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _Ui.text(ctx))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newCtrl,
              obscureText: true,
              cursorColor: _Ui.text(ctx),
              style: TextStyle(fontSize: 14, color: _Ui.text(ctx)),
              decoration: InputDecoration(
                labelText: l10n.t('settings_password_new'),
                labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(ctx)),
                filled: true,
                fillColor: _Ui.soft(ctx),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.line(ctx))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.text(ctx), width: 1.5)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              cursorColor: _Ui.text(ctx),
              style: TextStyle(fontSize: 14, color: _Ui.text(ctx)),
              decoration: InputDecoration(
                labelText: l10n.t('settings_password_confirm'),
                labelStyle: TextStyle(fontSize: 12, color: _Ui.grey(ctx)),
                filled: true,
                fillColor: _Ui.soft(ctx),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.line(ctx))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _Ui.text(ctx), width: 1.5)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.t('common_cancel'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _Ui.grey(ctx))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _Ui.text(ctx),
              foregroundColor: _Ui.bg(ctx),
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(l10n.t('common_confirm'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    newCtrl.dispose();
    confirmCtrl.dispose();
    if (ok != true) return;

    if (newCtrl.text.length < _kMinPasswordLength || newCtrl.text != confirmCtrl.text) {
      _toast(l10n.t('auth_passwords_mismatch'), error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final email = _sb.auth.currentUser?.email;
      if (email == null) throw Exception('no session');
      await _withTimeout(
        _sb.auth.signInWithPassword(email: email, password: current),
        context: 'changePassword.reauth',
      );
      await _withTimeout(
        _sb.auth.updateUser(UserAttributes(password: newCtrl.text)),
        context: 'changePassword.update',
      );
      _toast(l10n.t('settings_password_changed'));
    } catch (e) {
      _toast(l10n.t('settings_reauth_failed'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deactivateAccount() async {
    final l10n = AppLocalizations.of(context);
    final pw = await _askPassword(
      title: 'Désactiver le compte',
      message: 'Le profil passera en privé. Confirmez avec votre mot de passe.',
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      debugPrint('[Deactivate] Début du processus pour désactiver le compte.');

      final email = _sb.auth.currentUser?.email;
      if (email == null) {
        throw Exception('Impossible de trouver l\'email de la session.');
      }

      debugPrint('[Deactivate] Vérification du mot de passe pour $email...');
      try {
        await _withTimeout(
          _sb.auth.signInWithPassword(email: email, password: pw),
          context: 'deactivate.reauth',
        );
        debugPrint('[Deactivate] Mot de passe correct.');
      } on AuthException catch (authErr) {
        debugPrint('[Deactivate] AuthException: ${authErr.message}');
        rethrow;
      }

      debugPrint('[Deactivate] Appel de la fonction RPC deactivate_my_account...');
      await _withTimeout(
        _sb.rpc('deactivate_my_account'),
        context: 'deactivate.rpc',
      );
      debugPrint('[Deactivate] RPC exécuté avec succès.');

      await context.read<AuthController>().refreshCurrentUser();
      if (!mounted) return;
      context.go('/settings/account-status');
    } catch (e, stackTrace) {
      debugPrint('====================================');
      debugPrint('[ERREUR CRITIQUE] _deactivateAccount');
      debugPrint('Erreur : $e');
      debugPrint('StackTrace : $stackTrace');
      debugPrint('====================================');
      if (mounted) _toast(_friendlyError(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final pw = await _askPassword(
      title: 'Supprimer le compte',
      message: 'Action définitive. Tapez SUPPRIMER.',
      keyword: 'SUPPRIMER',
    );
    if (pw == null) return;

    setState(() => _busy = true);
    try {
      final email = _sb.auth.currentUser?.email;
      if (email == null) {
        throw Exception('Impossible de trouver l\'email de la session.');
      }
      await _withTimeout(
        _sb.auth.signInWithPassword(email: email, password: pw),
        context: 'delete.reauth',
      );

      final response = await _withTimeout(
        _sb.functions.invoke(
          'delete-user',
          body: {
            'confirm_text': 'SUPPRIMER',
            'password': pw,
          },
        ),
        context: 'delete.function',
      );

      if (response.status != 200) {
        throw Exception(response.data?['error'] ?? 'HTTP ${response.status}');
      }

      try {
        await context.read<AuthController>().signOut();
      } catch (_) {}
      if (mounted) context.go(AppRoutes.login);
    } catch (e) {
      if (mounted) _toast(_friendlyError(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reactivateAccount() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await _withTimeout(
        _sb.rpc('reactivate_my_account'),
        context: 'reactivate',
      );
      await context.read<AuthController>().refreshCurrentUser();
      await _loadProfile();
      if (mounted) _toast(l10n.t('settings_reactivate_done'));
    } catch (e) {
      if (mounted) _toast(_friendlyError(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelDeletion() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await _withTimeout(
        _sb.rpc('cancel_account_deletion'),
        context: 'cancelDeletion',
      );
      await context.read<AuthController>().refreshCurrentUser();
      await _loadProfile();
      if (mounted) _toast(l10n.t('settings_cancel_deletion_done'));
    } catch (e) {
      if (mounted) _toast(_friendlyError(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOutAll() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await _withTimeout(
        _sb.auth.signOut(scope: SignOutScope.global),
        context: 'signOutAll',
      );
      if (mounted) _toast(l10n.t('settings_sign_out_all_done'));
      if (mounted) context.go(AppRoutes.login);
    } catch (e) {
      if (mounted) _toast(_friendlyError(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _switch(bool value, ValueChanged<bool> onChanged) => Switch(
        value: value,
        onChanged: (v) => _setPref(() => onChanged(v)),
        activeColor: _Ui.text(context),
        activeTrackColor: _Ui.text(context),
        inactiveTrackColor: _Ui.line(context),
        inactiveThumbColor: _Ui.grey(context),
      );

  @override
  Widget build(BuildContext context) {
    final localeCtrl = context.watch<LocaleController>();
    final selected = localeCtrl.locale;
    final l10n = AppLocalizations.of(context);
    final isActive = _accountStatus == AccountStatus.active;

    return Scaffold(
      backgroundColor: _Ui.bg(context),
      body: SafeArea(
        child: _busy
            ? Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: _Ui.text(context)))
            : CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── Header verre dépoli ──
                  SliverToBoxAdapter(
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                        child: Container(
                          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                          decoration: BoxDecoration(
                            color: _Ui.bg(context).withValues(alpha: 0.82),
                            border: Border(bottom: BorderSide(color: _Ui.line(context))),
                          ),
                          child: SizedBox(
                            height: 56,
                            child: Row(
                              children: [
                                IconButton(
                                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: _Ui.text(context), size: 20),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    final auth = context.read<AuthController>();
                                    if (auth.isAuthenticated) {
                                      final t = auth.currentUser?.accountType;
                                      context.go(t == null
                                          ? AppRoutes.home
                                          : t == AccountType.enterprise
                                              ? AppRoutes.enterpriseDashboard
                                              : AppRoutes.userDashboard);
                                      return;
                                    }
                                    context.go(AppRoutes.home);
                                  },
                                ),
                                Expanded(
                                  child: Text(
                                    l10n.t('settings_title'),
                                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _Ui.text(context)),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.help_outline_rounded, color: _Ui.text(context), size: 22),
                                  onPressed: () => NotificationsSheet.show(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── BANNIÈRE STATUT ──
                        _AccountStatusBanner(
                          status: _accountStatus,
                          scheduledDeletionAt: _scheduledDeletionAt,
                          onReactivate: _reactivateAccount,
                          onCancelDeletion: _cancelDeletion,
                          onViewFullPage: () => context.push('/settings/account-status'),
                        ),

                        // ── COMPTE ──
                        _Group(
                          title: l10n.t('settings_account_group'),
                          child: Column(
                            children: [
                              _Item(
                                icon: Icons.person_rounded,
                                label: l10n.t('settings_edit_profile'),
                                enabled: isActive,
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: isActive ? () => context.push('/profile/edit') : null,
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.devices_rounded,
                                label: l10n.t('settings_active_sessions'),
                                enabled: isActive,
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: isActive ? _signOutAll : null,
                              ),
                              if (isActive) ...[
                                Divider(color: _Ui.line(context), indent: 56, height: 1),
                                _Item(
                                  icon: Icons.pause_circle_outline_rounded,
                                  label: l10n.t('settings_deactivate'),
                                  sublabel: l10n.t('settings_deactivate_sub'),
                                  hasSublabel: true,
                                  iconColor: _Ui.gold,
                                  trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                  onTap: _deactivateAccount,
                                ),
                                Divider(color: _Ui.line(context), indent: 56, height: 1),
                                _Item(
                                  icon: Icons.delete_forever_rounded,
                                  label: l10n.t('settings_delete_account'),
                                  sublabel: l10n.t('settings_delete_sub_24h'),
                                  hasSublabel: true,
                                  iconColor: _Ui.live,
                                  trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                  onTap: _deleteAccount,
                                ),
                              ],
                            ],
                          ),
                        ),

                        // ── LANGUE ──
                        _Group(
                          title: l10n.t('settings_language_group'),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.t('settings_choose_ui_language'),
                                  style: TextStyle(fontSize: 11.5, color: _Ui.grey(context)),
                                ),
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _LocaleChip(
                                        flag: '🌐',
                                        name: l10n.t('system_default'),
                                        selected: selected == null,
                                        onTap: () => localeCtrl.setSystem(),
                                      ),
                                      const SizedBox(width: 8),
                                      ...LocaleController.supportedLocales.expand((l) => [
                                            _LocaleChip(
                                              flag: _flagForLanguageCode(l.languageCode),
                                              name: _nameForLanguageCode(l.languageCode),
                                              selected: selected?.languageCode == l.languageCode,
                                              onTap: () => localeCtrl.setLocale(l),
                                            ),
                                            const SizedBox(width: 8),
                                          ]),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // ── APPARENCE ──
                        _Group(
                          title: l10n.t('settings_appearance_group'),
                          child: Column(
                            children: [
                              _Item(
                                icon: Icons.dark_mode_rounded,
                                label: l10n.t('settings_dark_mode'),
                                sublabel: l10n.t('settings_dark_mode_sub'),
                                hasSublabel: true,
                                trailing: _switch(_darkMode, (v) => _darkMode = v),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.contrast_rounded,
                                label: l10n.t('settings_high_contrast'),
                                sublabel: l10n.t('settings_high_contrast_sub'),
                                hasSublabel: true,
                                trailing: _switch(_highContrast, (v) => _highContrast = v),
                              ),
                            ],
                          ),
                        ),

                        // ── NOTIFICATIONS ──
                        _Group(
                          title: l10n.t('settings_notifications'),
                          child: Column(
                            children: [
                              _Item(
                                icon: Icons.notifications_active_rounded,
                                label: l10n.t('settings_notif_push'),
                                enabled: isActive,
                                trailing: _switch(_notifPush, (v) => _notifPush = v),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.mail_outline_rounded,
                                label: l10n.t('settings_notif_email'),
                                enabled: isActive,
                                trailing: _switch(_notifEmail, (v) => _notifEmail = v),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.sos_rounded,
                                label: l10n.t('settings_notif_sos'),
                                enabled: isActive,
                                iconColor: _Ui.live,
                                trailing: _switch(_notifSos, (v) => _notifSos = v),
                              ),
                            ],
                          ),
                        ),

                        // ── SÉCURITÉ ──
                        _Group(
                          title: l10n.t('settings_security_group'),
                          child: Column(
                            children: [
                              _Item(
                                icon: Icons.vpn_key_rounded,
                                label: l10n.t('settings_change_password'),
                                enabled: isActive,
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: isActive ? _changePassword : null,
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.security_rounded,
                                label: l10n.t('settings_2fa'),
                                sublabel: l10n.t('settings_2fa_sub'),
                                hasSublabel: true,
                                enabled: isActive,
                                trailing: _switch(_twoFA, (v) => _twoFA = v),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.fingerprint_rounded,
                                label: l10n.t('settings_biometrics'),
                                sublabel: l10n.t('settings_biometrics_sub'),
                                hasSublabel: true,
                                enabled: isActive,
                                trailing: _switch(_biometrics, (v) => _biometrics = v),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.face_rounded,
                                label: l10n.t('settings_face_id'),
                                sublabel: l10n.t('settings_face_id_sub'),
                                hasSublabel: true,
                                enabled: isActive,
                                trailing: _switch(_faceId, (v) => _faceId = v),
                              ),
                            ],
                          ),
                        ),

                        // ── CONFIDENTIALITÉ ──
                        _Group(
                          title: l10n.t('settings_privacy'),
                          child: Column(
                            children: [
                              _Item(
                                icon: Icons.description_rounded,
                                label: l10n.t('settings_terms'),
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: () => context.push('/settings/policy/terms'),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.privacy_tip_rounded,
                                label: l10n.t('settings_privacy_policy'),
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: () => context.push('/settings/policy/privacy'),
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.download_rounded,
                                label: l10n.t('settings_data_export'),
                                enabled: isActive,
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: isActive ? () => context.push('/settings/export') : null,
                              ),
                              Divider(color: _Ui.line(context), indent: 56, height: 1),
                              _Item(
                                icon: Icons.history_rounded,
                                label: l10n.t('settings_activity_log'),
                                enabled: isActive,
                                trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                onTap: isActive ? () => context.push('/settings/activity') : null,
                              ),
                            ],
                          ),
                        ),

                        // ── ZONE ADMIN ──
                        if (_isAdmin && isActive)
                          _Group(
                            title: l10n.t('settings_section_admin'),
                            child: Column(
                              children: [
                                _Item(
                                  icon: Icons.admin_panel_settings_rounded,
                                  label: l10n.t('settings_admin_policies'),
                                  sublabel: l10n.t('settings_admin_only'),
                                  hasSublabel: true,
                                  iconColor: _Ui.violet,
                                  trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                  onTap: () => context.push('/settings/admin/policies'),
                                ),
                                Divider(color: _Ui.line(context), indent: 56, height: 1),
                                _Item(
                                  icon: Icons.dashboard_customize_rounded,
                                  label: l10n.t('settings_admin_dashboard'),
                                  iconColor: _Ui.violet,
                                  trailing: Icon(Icons.chevron_right_rounded, color: _Ui.grey(context)),
                                  onTap: () => context.push('/admin'),
                                ),
                              ],
                            ),
                          ),

                        // ── DÉCONNEXION ──
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await context.read<AuthController>().signOut();
                                if (!context.mounted) return;
                                context.go(AppRoutes.login);
                              },
                              icon: Icon(Icons.logout_rounded, size: 18, color: _Ui.live),
                              label: Text(
                                l10n.t('settings_sign_out'),
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _Ui.live),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: _Ui.bg(context),
                                side: BorderSide(color: _Ui.live.withValues(alpha: 0.4)),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ),

                        // ── Footer ──
                        Center(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                "THIX ID v2.4.0-PRO",
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _Ui.grey(context), letterSpacing: 0.6),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.t('settings_tagline'),
                                style: TextStyle(fontSize: 10, color: _Ui.grey(context), fontStyle: FontStyle.italic),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

extension ThemeHelper on BuildContext {
  ThemeData get theme => Theme.of(this);
}
